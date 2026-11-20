"""/api/health: la pagina lo usa para saber si el backend vive y si el chat esta disponible."""


def test_health_responde_ok_sin_modelo(client):
    r = client.get("/api/health")
    assert r.status_code == 200
    assert r.json() == {"ok": True, "chat": False}


def test_health_no_expone_configuracion(client):
    cuerpo = client.get("/api/health").json()
    assert set(cuerpo) == {"ok", "chat"}


def test_health_chat_activo_con_clave(make_client):
    c = make_client(anthropic_api_key="sk-ant-de-pruebas")
    assert c.get("/api/health").json() == {"ok": True, "chat": True}


def test_health_no_crea_sesiones_ni_eventos(client):
    from sqlalchemy import text

    client.get("/api/health")
    with client.app.state.engine.connect() as conn:
        assert conn.execute(text("SELECT COUNT(*) FROM events")).scalar() == 0
        assert conn.execute(text("SELECT COUNT(*) FROM sessions")).scalar() == 0
