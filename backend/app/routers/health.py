from fastapi import APIRouter, Request

router = APIRouter(prefix="/api", tags=["health"])


@router.get("/health")
def health(request: Request) -> dict:
    # `chat` dice si hay un modelo de lenguaje conectado: la pagina lo usa para no ofrecer un chat muerto.
    return {"ok": True, "chat": bool(request.app.state.llm.configured)}
