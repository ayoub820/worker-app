import asyncio
from sqlalchemy import text
from database import engine

async def migrate():
    async with engine.begin() as conn:
        await conn.execute(text("""
            -- 1. add column without unique
            ALTER TABLE device_tokens ADD COLUMN employee_id TEXT;
            -- 2. fill it
            UPDATE device_tokens
            SET employee_id = (
                SELECT employee_id
                FROM users
                WHERE users.id = device_tokens.user_id
            );
            -- 3. add unique after fill
            CREATE UNIQUE INDEX ix_device_tokens_employee_id ON device_tokens(employee_id);
        """))
    print("✅ employee_id column added and filled (unique index)")

if __name__ == "__main__":
    asyncio.run(migrate())