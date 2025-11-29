# safety_server/api/routes/auth.py

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, update
from pydantic import BaseModel

from database import get_db
from core.security import hash_password, verify_password, create_access_token, create_refresh_token, get_current_user
from schemas import UserLogin, UserCreate, UserOut, TokenPair
from models import User

router = APIRouter()

# ==================== EXISTING ENDPOINTS ====================
# (keep signup, login, me, logout as-is)

@router.post("/signup", response_model=TokenPair)
async def signup(body: UserCreate, db: AsyncSession = Depends(get_db)):
    if await db.scalar(select(User).filter(User.username == body.username).limit(1)):
        raise HTTPException(400, "Username already taken")
    if body.email and await db.scalar(select(User).filter(User.email == body.email).limit(1)):
        raise HTTPException(400, "Email already registered")
    if await db.scalar(select(User).filter(User.employee_id == body.employee_id).limit(1)):
        raise HTTPException(400, "Employee ID already registered")

    hashed_pw = hash_password(body.password)

    user = User(
        username=body.username,
        email=body.email,
        password_hash=hashed_pw,
        full_name=body.full_name,
        employee_id=body.employee_id,
        department=body.department,
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)

    return TokenPair(
        access_token=create_access_token(str(user.id)),
        refresh_token=create_refresh_token(str(user.id)),
        employee_id=user.employee_id,
    )

@router.post("/login", response_model=TokenPair)
async def login(body: UserLogin, db: AsyncSession = Depends(get_db)):
    user = await db.scalar(select(User).filter(User.username == body.username).limit(1))
    if not user or not verify_password(body.password, user.password_hash):
        raise HTTPException(401, "Invalid credentials")

    return TokenPair(
        access_token=create_access_token(str(user.id)),
        refresh_token=create_refresh_token(str(user.id)),
        employee_id=user.employee_id,
    )

@router.get("/me", response_model=UserOut)
async def me(current_user: User = Depends(get_current_user)) -> UserOut:
    return UserOut.model_validate(current_user)

@router.post("/logout")
async def logout():
    return {"detail": "Logout successful – discard tokens client-side"}

# ==================== NEW: FCM TOKEN ENDPOINT ====================

class FCMTokenRegister(BaseModel):
    device_token: str
    platform: str  # 'android' or 'ios'

@router.put("/employees/{employee_id}/fcm-token")
async def register_fcm_token(
    employee_id: str,
    body: FCMTokenRegister,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    ✅ Register FCM token directly in User table
    - Only user can register their own token
    - Updates existing token if device re-registers
    """
    
    # Security check – only self
    if current_user.employee_id != employee_id:
        raise HTTPException(403, "Can only register your own token")
    
    # Validate platform
    if body.platform not in ["android", "ios"]:
        raise HTTPException(400, "Platform must be 'android' or 'ios'")
    
    # ✅ Update User directly with FCM token
    await db.execute(
        update(User)
        .where(User.id == current_user.id)
        .values(
            fcm_token=body.device_token,
            fcm_platform=body.platform,
        )
    )
    await db.commit()
    
    return {
        "success": True,
        "message": "FCM token registered",
        "employee_id": employee_id,
        "platform": body.platform,
    }

@router.get("/employees/{employee_id}/fcm-token")
async def get_fcm_token(
    employee_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    ✅ Retrieve FCM token for a user (admin only or self-service)
    Useful for debugging or sending notifications
    """
    
    # Option 1: Allow users to check their own
    if current_user.employee_id != employee_id:
        raise HTTPException(403, "Can only view your own token")
    
    return {
        "employee_id": current_user.employee_id,
        "fcm_token": current_user.fcm_token,
        "fcm_platform": current_user.fcm_platform,
        "fcm_token_updated_at": current_user.fcm_token_updated_at,
    }