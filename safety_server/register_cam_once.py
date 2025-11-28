import asyncio
from sqlalchemy.ext.asyncio import AsyncSession
from database import engine
from models import EdgeDevice
from sqlalchemy import select

async def insert():
    async with AsyncSession(engine) as db:
        exists = await db.scalar(
            select(EdgeDevice).filter(EdgeDevice.device_id == "CAM-001")
        )
        if exists:
            print("Device already inserted")
            return

        device = EdgeDevice(
            device_id="CAM-001",
            device_name="Webcam A",
            location="Assembly-Line-A",
            camera_type="usb",
            api_key="123456",
            is_active=True,
        )
        db.add(device)
        await db.commit()
        print("✅ Device CAM-001 inserted with api_key=123456")

if __name__ == "__main__":
    asyncio.run(insert())