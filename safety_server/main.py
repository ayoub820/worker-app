# safety_server/main.py
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from fastapi.openapi.utils import get_openapi
import uvicorn
from api.routes import users

from api.routes import auth, alerts, scores, violations, sync, detection, documents
from core.websocket_manager import manager
from database import engine, Base
from core.config import settings
from pathlib import Path
import asyncio


# ------------------------------------------------------------------
# Lifespan: create tables async
# ------------------------------------------------------------------
async def lifespan(app: FastAPI):
    print("🚀 Starting IAS Challenge Backend...")
    print(f"📊 Database: {settings.DATABASE_URL}")
    print(f"📂 DB file absolute path: {Path(settings.DATABASE_URL.replace('sqlite+aiosqlite:///', '')).resolve()}")
    # ⚡ NON-BLOCKING table creation
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    yield
    print("👋 Shutting down...")


# ------------------------------------------------------------------
# Custom OpenAPI – Bearer token
# ------------------------------------------------------------------
def custom_openapi():
    if app.openapi_schema:
        return app.openapi_schema
    openapi_schema = get_openapi(
        title=app.title,
        version=app.version,
        description=app.description,
        routes=app.routes,
    )
    openapi_schema["components"]["securitySchemes"] = {
        "Bearer": {"type": "http", "scheme": "bearer", "bearerFormat": "JWT"}
    }
    for route in openapi_schema["paths"].values():
        for method in route.values():
            if "security" in method:
                method["security"] = [{"Bearer": []}]
    app.openapi_schema = openapi_schema
    return app.openapi_schema


# ------------------------------------------------------------------
# FastAPI instance
# ------------------------------------------------------------------
app = FastAPI(
    title="IAS Challenge API",
    description="Industrial Safety System – The Brain",
    version="1.0.0",
    lifespan=lifespan
)
app.openapi = custom_openapi


# ------------------------------------------------------------------
# CORS
# ------------------------------------------------------------------
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ------------------------------------------------------------------
# REST routers
# ------------------------------------------------------------------
app.include_router(auth.router, prefix="/api/auth", tags=["Authentication"])
app.include_router(auth.router, prefix="/api", tags=["Auth"])
app.include_router(scores.router, prefix="/api/scores", tags=["Safety Scores"])
app.include_router(violations.router, prefix="/api/violations", tags=["Violations"])
app.include_router(alerts.router, prefix="/api/alerts", tags=["Alerts"])
app.include_router(sync.router, prefix="/api/sync", tags=["Synchronization"])
app.include_router(detection.router, prefix="/api/detection", tags=["Detection"])
app.include_router(documents.router, prefix="/api/documents", tags=["Documents"])
app.include_router(users.router)


# ------------------------------------------------------------------
# WebSocket – real-time alert pipe
# ------------------------------------------------------------------
@app.websocket("/ws/{user_id}")
async def websocket_endpoint(websocket: WebSocket, user_id: str):
    await manager.connect(websocket, user_id)
    try:
        while True:
            # Keep-alive ping (or log)
            _ = await websocket.receive_text()
    except WebSocketDisconnect:
        manager.disconnect(user_id)


# ------------------------------------------------------------------
# Health & root probes
# ------------------------------------------------------------------
@app.get("/")
async def root():
    return {"message": "IAS Challenge API – The Brain", "status": "operational", "version": "1.0.0"}


@app.get("/health")
async def health_check():
    return {"status": "healthy"}


# ------------------------------------------------------------------
# Dev entry-point
# ------------------------------------------------------------------
if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True, log_level="info")
