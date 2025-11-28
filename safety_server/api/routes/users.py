from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from pydantic import BaseModel

from database import get_db
from models import User
from core.security import get_current_user

router = APIRouter(prefix="/api/users", tags=["Users"])

class PushTokenBody(BaseModel):
    fcm_token: str

@router.put("/{user_id}/push-token")
async def save_push_token(
    user_id: int,
    body: PushTokenBody,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    # users can only update their own token
    if current_user.id != user_id:
        raise HTTPException(403, "Not allowed")
    current_user.fcm_token = body.fcm_token
    await db.commit()
    return {"ok": True}