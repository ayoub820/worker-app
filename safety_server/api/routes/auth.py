# safety_server/api/routes/auth.py
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, insert
from pydantic import BaseModel

from database import get_db
from core.security import hash_password, verify_password, create_access_token, create_refresh_token, get_current_user
from schemas import UserLogin, UserCreate, UserOut, TokenPair
from models import User, DeviceToken

router = APIRouter()

# -------------------- SIGN-UP --------------------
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

# -------------------- LOGIN --------------------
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

# -------------------- PROFILE --------------------
@router.get("/me", response_model=UserOut)
async def me(current_user: User = Depends(get_current_user)) -> UserOut:
    return UserOut.model_validate(current_user)

# -------------------- LOGOUT --------------------
@router.post("/logout")
async def logout():
    return {"detail": "Logout successful – discard tokens client-side"}

# -------------------- REGISTER DEVICE TOKEN --------------------
class DeviceTokenRegister(BaseModel):
    device_token: str
    platform: str  # android / ios

@router.post("/employees/{employee_id}/push-token")
async def register_fcm_token(
    employee_id: str,
    body: DeviceTokenRegister,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    # security check – only self
    if current_user.employee_id != employee_id:
        raise HTTPException(403, "Can only register your own token")

    # upsert token automatically
    await db.execute(
        insert(DeviceToken).values(
            user_id=current_user.id,
            employee_id=employee_id,
            token=body.device_token,
            platform=body.platform,
        ).on_conflict_do_update(
            index_elements=["employee_id"],
            set_={"token": body.device_token, "platform": body.platform}
        )
    )
    await db.commit()
    return {"success": True, "message": "Token registered"}
