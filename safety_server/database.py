# safety_server/database.py
"""
Async SQLAlchemy setup – SQLite (dev) / PostgreSQL (prod)
"""
from sqlalchemy.ext.asyncio import (
    create_async_engine,
    AsyncSession,
    async_sessionmaker,
)
from sqlalchemy.orm import declarative_base
from core.config import settings

# ------------------------------------------------------------------
# Async engine
# ------------------------------------------------------------------
engine = create_async_engine(
    settings.DATABASE_URL,
    # SQLite async driver requires aiosqlite
    connect_args={"check_same_thread": False} if "sqlite" in settings.DATABASE_URL else {},
    pool_pre_ping=True,
    echo=False,  # set True to see SQL
)

# ------------------------------------------------------------------
# Async session factory
# ------------------------------------------------------------------
AsyncSessionLocal = async_sessionmaker(
    engine,
    class_=AsyncSession,
    expire_on_commit=False,
)

# ------------------------------------------------------------------
# Base for all ORM models
# ------------------------------------------------------------------
Base = declarative_base()

# ------------------------------------------------------------------
# FastAPI dependency – async
# ------------------------------------------------------------------
async def get_db() -> AsyncSession:
    """Route dependency: db: AsyncSession = Depends(get_db)"""
    async with AsyncSessionLocal() as session:
        yield session