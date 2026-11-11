"""GitHub sin token: API REST publica + pagina publica de contribuciones."""
import httpx
import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.services.github import GitHubError, parse_contribution_calendar


def _cell(ix, row, date, level):
    return (
        f'<td tabindex="0" data-ix="{ix}" aria-selected="false" style="width: 11px" data-date="{date}" '
        f'id="contribution-day-component-{row}-{ix}" data-level="{level}" role="gridcell" '
        f'class="ContributionCalendar-day"></td>'
    )


def _tip(ix, row, text):
    return (
        f'<tool-tip style="x" id="t{ix}{row}" for="contribution-day-component-{row}-{ix}" '
        f'popover="manual" class="sr-only">{text}</tool-tip>'
    )


def _calendar_html(weeks=5):
    """5 semanas completas desde un domingo (2026-10-04), con 3 contribuciones el 2026-10-06 (martes)."""
    import datetime as dt

    start = dt.date(2026, 10, 4)
    cells, tips = [], []
    for w in range(weeks):
        for r in range(7):
            d = start + dt.timedelta(days=w * 7 + r)
            busy = d == dt.date(2026, 10, 6)
            cells.append(_cell(w, r, d.isoformat(), 2 if busy else 0))
            tips.append(_tip(w, r, "3 contributions on October 6th." if busy else f"No contributions on {d}."))
    return (
        "<h2>\n 3,415\n contributions\n in the last year\n</h2><table><tbody><tr>"
        + "".join(cells) + "</tr></tbody></table>" + "".join(tips)
    )


REST_REPOS = [
    {"name": "RUIDO", "private": False, "fork": False, "description": "Portafolio", "stargazers_count": 2,
     "topics": [], "homepage": "https://r.example", "pushed_at": "2026-11-01T06:29:22Z"},
    {"name": "otro", "private": False, "fork": False, "description": None, "stargazers_count": 0,
     "topics": [], "homepage": "", "pushed_at": "2026-10-01T00:00:00Z"},
    {"name": "con-topic", "private": False, "fork": False, "description": "x", "stargazers_count": 0,
     "topics": ["portfolio"], "homepage": None, "pushed_at": "2026-09-01T00:00:00Z"},
    {"name": "forkeado", "private": False, "fork": True, "description": "x", "stargazers_count": 0,
     "topics": ["portfolio"], "homepage": None, "pushed_at": "2026-09-01T00:00:00Z"},
]


class PublicNet:
    def __init__(self):
        self.calls: list[str] = []
        self.down = False

    def handler(self, request: httpx.Request) -> httpx.Response:
        self.calls.append(str(request.url))
        assert "authorization" not in request.headers  # sin token no se manda ninguna credencial
        if self.down:
            return httpx.Response(502)
        url = request.url
        if url.host == "api.github.com" and url.path == "/users/nieldro/repos":
            return httpx.Response(200, json=REST_REPOS)
        if url.host == "api.github.com" and url.path.endswith("/languages"):
            return httpx.Response(200, json={"TypeScript": 7500, "CSS": 2500})
        if url.host == "github.com" and url.path == "/users/nieldro/contributions":
            return httpx.Response(200, text=_calendar_html())
        raise AssertionError(f"Llamada inesperada: {url}")


@pytest.fixture
def pnet():
    return PublicNet()


@pytest.fixture
def pclient(pnet):
    def make(**kw):
        values = dict(
            _env_file=None, database_url="sqlite://", enable_scheduler=False, rate_limit_salt="s",
            github_token="", github_public=True, github_featured="RUIDO, no-existe",
            github_webhook_secret="", anthropic_api_key="", n8n_quote_webhook="",
        )
        values.update(kw)
        app = create_app(Settings(**values), http_transport=httpx.MockTransport(pnet.handler))
        c = TestClient(app)
        c.__enter__()
        made.append(c)
        return c

    made: list[TestClient] = []
    yield make
    for c in made:
        c.__exit__(None, None, None)


def test_parse_calendar_groups_weeks_and_reads_counts():
    total, weeks = parse_contribution_calendar(_calendar_html(5))
    assert total == 3415
    assert len(weeks) == 5 and all(len(w) == 7 for w in weeks)
    assert weeks[0][0]["date"] == "2026-10-04"  # la semana empieza en domingo
    tuesday = weeks[0][2]
    assert tuesday == {"date": "2026-10-06", "count": 3, "level": 2}
    assert weeks[1][0]["count"] == 0


def test_parse_calendar_rejects_unexpected_html():
    with pytest.raises(GitHubError):
        parse_contribution_calendar("<html>login</html>")


def test_public_contributions_without_token(pclient, pnet):
    c = pclient()
    r = c.get("/api/contributions")
    assert r.status_code == 200
    data = r.json()
    assert data["total"] == 3415 and data["stale"] is False
    assert data["weeks"][0][2]["count"] == 3


def test_public_repos_use_topic_or_featured_and_skip_forks(pclient, pnet):
    c = pclient()
    import asyncio

    ok = asyncio.run(c.app.state.github.refresh_repos())
    assert ok is True
    names = [r["name"] for r in c.get("/api/repos").json()["repos"]]
    assert names == ["RUIDO", "con-topic"]  # por fecha de push, sin 'otro' ni el fork
    ruido = c.get("/api/repos").json()["repos"][0]
    assert ruido["languages"][0] == {"name": "TypeScript", "bytes": 7500, "percent": 75.0}
    assert ruido["homepage"] == "https://r.example"


def test_public_mode_keeps_cache_when_github_fails(pclient, pnet):
    c = pclient()
    import asyncio

    assert asyncio.run(c.app.state.github.refresh_repos()) is True
    first = c.get("/api/repos").json()
    pnet.down = True
    assert asyncio.run(c.app.state.github.refresh_repos()) is False
    assert c.get("/api/repos").json() == first


def test_without_token_and_without_public_flag_nothing_is_called(pclient, pnet):
    c = pclient(github_public=False)
    import asyncio

    assert asyncio.run(c.app.state.github.refresh_repos()) is False
    assert pnet.calls == []
