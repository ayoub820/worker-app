# safety_server/api/routes/violations.py
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_
from datetime import datetime, timedelta
from pydantic import BaseModel

from database import get_db
from core.security import get_current_user
from schemas import ViolationOut, ViolationAcknowledge, AlertOut
from models import User, Violation, Alert

router = APIRouter()
@router.post("/detected")
async def detector_violation(payload: dict, db: AsyncSession = Depends(get_db)):
    """
    Receive a violation from camera_detector.py
    payload example:
    {
        "user_id": "2",
        "title": "Missing PPE",
        "message": "Helmet not worn",
        "severity": "high",
        "alert_type": "violation",
        "violation_id": 123
    }
    """
    # 1️⃣ Create alert in DB
    alert = Alert(
        user_id=int(payload["user_id"]),
        violation_id=payload.get("violation_id"),
        title=payload["title"],
        message=payload["message"],
        alert_type=payload["alert_type"],
        severity=payload["severity"],
    )
    db.add(alert)
    await db.commit()
    await db.refresh(alert)

    # 2️⃣ Broadcast via WebSocket
    from api.routes.alerts import broadcast_new_alert
    from schemas import AlertOut
    await broadcast_new_alert(str(payload["user_id"]), AlertOut.model_validate(alert))

    return {"success": True, "alert": AlertOut.model_validate(alert)}

# ------------------------------------------------------------------
# LIST – paginated, newest first
# ------------------------------------------------------------------
@router.get("/", response_model=list[ViolationOut])
async def list_violations(
    skip: int = 0,
    limit: int = 50,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if limit > 200:
        raise HTTPException(400, "max limit 200")
    rows = await db.scalars(
        select(Violation)
        .filter(Violation.user_id == current_user.id)
        .order_by(Violation.timestamp.desc())
        .offset(skip)
        .limit(limit)
    )
    return [ViolationOut.model_validate(v) for v in rows]

# ------------------------------------------------------------------
# DETAIL – single violation
# ------------------------------------------------------------------
@router.get("/{violation_id}", response_model=ViolationOut)
async def get_violation(
    violation_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    v = await db.scalar(
        select(Violation).filter(
            and_(
                Violation.id == violation_id,
                Violation.user_id == current_user.id,
            )
        )
    )
    if not v:
        raise HTTPException(404, "Violation not found")
    return ViolationOut.model_validate(v)

# ------------------------------------------------------------------
# ACKNOWLEDGE – creates info alert & broadcasts it
# ------------------------------------------------------------------
class AckResponse(BaseModel):
    success: bool
    message: str
    violation_id: int
    acknowledged_at: datetime
    alert: AlertOut

@router.post("/acknowledge", response_model=AckResponse)
async def acknowledge_violation(
    body: ViolationAcknowledge,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    v = await db.scalar(
        select(Violation).filter(
            and_(
                Violation.id == body.violation_id,
                Violation.user_id == current_user.id,
            )
        )
    )
    if not v:
        raise HTTPException(404, "Violation not found")
    if v.acknowledged:
        raise HTTPException(400, "Already acknowledged")

    v.acknowledged = True
    v.acknowledged_at = datetime.utcnow()

    # info alert
    alert = Alert(
        user_id=current_user.id,
        violation_id=v.id,
        title="Violation acknowledged",
        message=f"You acknowledged the {v.violation_type} violation from "
        f"{v.timestamp.strftime('%Y-%m-%d %H:%M')}",
        alert_type="info",
        severity="low",
    )
    db.add(alert)
    await db.commit()
    from api.routes.alerts import broadcast_new_alert
    await broadcast_new_alert(current_user.id, alert)
    await db.refresh(alert)

    # TODO: broadcast WebSocket + FCM here
    # from core.websocket_manager import manager
    # await manager.send_personal(current_user.id, {"type":"alert", "payload": AlertOut.model_validate(alert).model_dump()})

    return AckResponse(
        success=True,
        message="Acknowledged",
        violation_id=v.id,
        acknowledged_at=v.acknowledged_at,
        alert=AlertOut.model_validate(alert),
    )

# ------------------------------------------------------------------
# COUNT – unacknowledged badge
# ------------------------------------------------------------------
@router.get("/unacknowledged/count")
async def unacknowledged_count(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    count = await db.scalar(
        select(func.count(Violation.id)).filter(
            and_(
                Violation.user_id == current_user.id,
                Violation.acknowledged.is_(False),
            )
        )
    )
    return {"unacknowledged_count": count}

# ------------------------------------------------------------------
# STATISTICS – simple summary
# ------------------------------------------------------------------
@router.get("/statistics/summary")
async def violation_statistics(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    total = await db.scalar(
        select(func.count(Violation.id)).filter(Violation.user_id == current_user.id)
    )
    ppe = await db.scalar(
        select(func.count(Violation.id)).filter(
            and_(
                Violation.user_id == current_user.id,
                Violation.violation_type == "ppe",
            )
        )
    )
    posture = await db.scalar(
        select(func.count(Violation.id)).filter(
            and_(
                Violation.user_id == current_user.id,
                Violation.violation_type == "posture",
            )
        )
    )

    now = datetime.utcnow()
    this_week_start = now - timedelta(days=now.weekday())
    last_week_start = this_week_start - timedelta(days=7)

    this_week = await db.scalar(
        select(func.count(Violation.id)).filter(
            and_(
                Violation.user_id == current_user.id,
                Violation.timestamp >= this_week_start,
            )
        )
    )
    last_week = await db.scalar(
        select(func.count(Violation.id)).filter(
            and_(
                Violation.user_id == current_user.id,
                Violation.timestamp >= last_week_start,
                Violation.timestamp < this_week_start,
            )
        )
    )

    trend = ((this_week - last_week) / max(last_week, 1)) * 100

    return {
        "total_violations": total,
        "ppe_violations": ppe,
        "posture_violations": posture,
        "this_week": this_week,
        "last_week": last_week,
        "trend_percentage": round(trend, 2),
        "trend_direction": "up" if trend > 0 else "down" if trend < 0 else "stable",
    }