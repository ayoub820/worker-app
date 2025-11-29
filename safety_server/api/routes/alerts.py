# safety_server/api/routes/alerts.py
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_, update
from datetime import datetime

from database import get_db
from core.security import get_current_user
from core.websocket_manager import manager
from schemas import AlertOut, AlertMarkRead
from models import User, Alert

router = APIRouter()

# ------------------------------------------------------------------
# LIST – paginated, newest first  (JOIN User on employee_id)
# ------------------------------------------------------------------
@router.get("/", response_model=list[AlertOut])
async def list_alerts(
    skip: int = 0,
    limit: int = 50,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if limit > 200:
        raise HTTPException(400, "max limit 200")
    rows = await db.scalars(
        select(Alert)
        .join(User, User.id == Alert.user_id)
        .filter(User.employee_id == current_user.employee_id)   # ✅ EMPLOYEE_ID
        .order_by(Alert.created_at.desc())
        .offset(skip)
        .limit(limit)
    )
    return [AlertOut.model_validate(a) for a in rows]

# ------------------------------------------------------------------
# UNREAD BADGE COUNT  (JOIN User on employee_id)
# ------------------------------------------------------------------
@router.get("/unread/count")
async def unread_count(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    count = await db.scalar(
        select(func.count(Alert.id))
        .join(User, User.id == Alert.user_id)
        .filter(
            and_(
                User.employee_id == current_user.employee_id,   # ✅ EMPLOYEE_ID
                Alert.is_read.is_(False),
            )
        )
    )
    return {"unread_count": count}

# ------------------------------------------------------------------
# MARK READ – bulk  (JOIN User on employee_id)
# ------------------------------------------------------------------
@router.post("/mark-read", response_model=dict)
async def mark_read(
    body: AlertMarkRead,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    sub = (
        select(Alert.id)
        .join(User, User.id == Alert.user_id)
        .filter(
            and_(
                Alert.id.in_(body.alert_ids),
                User.employee_id == current_user.employee_id,   # ✅ EMPLOYEE_ID
            )
    ))
    await db.execute(
        update(Alert)
        .filter(Alert.id.in_(sub))
        .values(is_read=True, read_at=datetime.utcnow())
    )
    await db.commit()
    return {"success": True, "marked_count": len(body.alert_ids)}

# ------------------------------------------------------------------
# MARK ALL READ  (JOIN User on employee_id)
# ------------------------------------------------------------------
@router.post("/mark-all-read", response_model=dict)
async def mark_all_read(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    sub = (
        select(Alert.id)
        .join(User, User.id == Alert.user_id)
        .filter(
            and_(
                User.employee_id == current_user.employee_id,   # ✅ EMPLOYEE_ID
                Alert.is_read.is_(False),
            )
        )
    )
    result = await db.execute(
        update(Alert)
        .filter(Alert.id.in_(sub))
        .values(is_read=True, read_at=datetime.utcnow())
    )
    await db.commit()
    return {"success": True, "marked_count": result.rowcount}

# ------------------------------------------------------------------
# DELETE – hard delete  (JOIN User on employee_id)
# ------------------------------------------------------------------
@router.delete("/{alert_id}", response_model=dict)
async def delete_alert(
    alert_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    alert = await db.scalar(
        select(Alert)
        .join(User, User.id == Alert.user_id)
        .filter(
            and_(
                Alert.id == alert_id,
                User.employee_id == current_user.employee_id,   # ✅ EMPLOYEE_ID
            )
        )
    )
    if not alert:
        raise HTTPException(404, "Alert not found")
    await db.delete(alert)
    await db.commit()
    return {"success": True, "message": "Alert deleted"}

# ------------------------------------------------------------------
# UTIL – broadcast new-alert via WebSocket (called by violation-service)
# ------------------------------------------------------------------
async def broadcast_new_alert(employee_id: str, alert: AlertOut):
    """
    Send alert to a connected user via WebSocket.
    """
    ws_payload = {
        "type": "alert",
        "payload": alert.model_dump()
    }
    await manager.send_alert_to_user(employee_id, ws_payload)