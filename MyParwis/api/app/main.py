from __future__ import annotations

from fastapi import Depends, FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from sqlalchemy.orm import Session
from strawberry.fastapi import GraphQLRouter
from starlette.exceptions import HTTPException as StarletteHTTPException

from .config import settings
from .database import SessionLocal, get_db
from .errors import (
    ApiError,
    api_error_handler,
    http_error_handler,
    validation_error_handler,
)
from .graphql.schema import schema
from .routers import admin, auth, bookings, payments, public
from .security import parse_bearer_token, user_from_token
from .serializers import reset_request_base_url, set_request_base_url
from .services.storage import storage_root

app = FastAPI(
    title=settings.app_name,
    version="1.0.0",
    description=(
        "REST API dan GraphQL untuk aplikasi MyParwis. "
        "Token memakai format Sanctum sehingga kompatibel dengan Laravel."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"] if settings.cors_origins.strip() == "*" else [
        origin.strip()
        for origin in settings.cors_origins.split(",")
        if origin.strip()
    ],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.add_exception_handler(ApiError, api_error_handler)
app.add_exception_handler(RequestValidationError, validation_error_handler)
app.add_exception_handler(StarletteHTTPException, http_error_handler)

app.include_router(auth.router, prefix="/api")
app.include_router(public.router, prefix="/api")
app.include_router(bookings.router, prefix="/api")
app.include_router(payments.router, prefix="/api")
app.include_router(admin.router, prefix="/api")


async def graphql_context(request: Request) -> dict:
    """Build a per-request GraphQL context with its own database session."""
    db = SessionLocal()
    request.state.graphql_db = db
    raw_token = parse_bearer_token(request.headers.get("authorization"))
    user = user_from_token(db, raw_token)
    if user is not None:
        db.commit()
    return {"db": db, "user": user, "request": request}


@app.middleware("http")
async def attach_media_base_url(request: Request, call_next):
    """Derive media URLs from the request host unless a public URL is configured."""
    token = set_request_base_url(str(request.base_url).rstrip("/"))
    try:
        return await call_next(request)
    finally:
        reset_request_base_url(token)


@app.middleware("http")
async def close_graphql_session(request: Request, call_next):
    try:
        response = await call_next(request)
    finally:
        db = getattr(request.state, "graphql_db", None)
        if db is not None:
            db.close()
    return response


def build_graphql_router() -> GraphQLRouter:
    return GraphQLRouter(schema, context_getter=graphql_context, graphql_ide="graphiql")


# Primary endpoint plus an /api alias so clients that always prefix /api work.
app.include_router(build_graphql_router(), prefix="/graphql")
app.include_router(build_graphql_router(), prefix="/api/graphql")

app.mount("/storage", StaticFiles(directory=str(storage_root())), name="storage")


@app.get("/")
def root():
    return {
        "app": settings.app_name,
        "rest": "/api",
        "graphql": "/graphql",
        "docs": "/docs",
        "health": "/api/health",
    }


@app.get("/health", tags=["public"])
def health(db: Session = Depends(get_db)):
    """Alias tanpa prefix `/api`, dipakai modul Docker Compose & Flutter."""
    return public.health(db)


@app.get("/up")
def up():
    return {"status": "ok"}
