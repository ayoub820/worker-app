# tabletest.py
import asyncio
from database import engine, Base

async def create_tables():
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    # verify tables
    async with engine.connect() as conn:
        result = await conn.execute(
            "SELECT name FROM sqlite_master WHERE type='table';"
        )
        tables = [row[0] for row in result.fetchall()]
        print("Tables in DB:", tables)

asyncio.run(create_tables())