# safety_server/services/score_calculator.py
"""
Async safety-score logic – PPE only (posture model added later)
"""
from datetime import date
from typing import Optional

from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from models import SafetyScore
from core.websocket_manager import manager
from services.notification_service import send_push_notification

# ------------------------------------------------------------------
# PENALTY MATRIX – PPE only for now
# ------------------------------------------------------------------
PENALTY = {
    "ppe": {
        "low": 1,
        "medium": 3,
        "high": 5,
        "critical": 10,
    },
}

def calculate_penalty(violation_type: str, severity: str) -> int:
    """Return points to deduct (≥ 0)."""
    return PENALTY.get(violation_type, {}).get(severity, 0)

# ------------------------------------------------------------------
# UPDATE SAFETY SCORE – async, PPE only
# ------------------------------------------------------------------
async def update_safety_score(
    user_id: int,
    violation_type: str,
    points_deducted: int,
    db: AsyncSession,
) -> float:
    """
    Deduct points, update counters, return new score.
    Also pushes WebSocket message and optional FCM if threshold crossed.
    """
    score = await db.scalar(
        select(SafetyScore).filter(SafetyScore.user_id == user_id)
    )
    if not score:
        score = SafetyScore(
            user_id=user_id,
            current_score=100.0,
            total_violations=0,
            ppe_violations=0,
            posture_violations=0,
        )
        db.add(score)
        await db.commit()
        await db.refresh(score)

    new_score = max(score.current_score - points_deducted, 0.0)
    score.current_score = new_score
    score.total_violations += 1

    # PPE only for now
    if violation_type == "ppe":
        score.ppe_violations += 1
    # elif violation_type == "posture":   # uncomment when posture model added
    #     score.posture_violations += 1

    await db.commit()

    # WebSocket real-time update
    await manager.send_score_update(str(user_id), new_score)

    # FCM threshold notification
    if new_score <= 50:
        title = "Safety score critical!" if new_score <= 30 else "Safety score warning"
        body = f"Your score is now {new_score:.0f}/100. Stay safe!"
        await send_push_notification(user_id, title, body)

    return new_score

# ------------------------------------------------------------------
# ADMIN RESET – async
# ------------------------------------------------------------------
async def reset_user_score(user_id: int, db: AsyncSession) -> None:
    score = await db.scalar(select(SafetyScore).filter(SafetyScore.user_id == user_id))
    if score:
        score.current_score = 100.0
        score.total_violations = 0
        score.ppe_violations = 0
        score.posture_violations = 0
        await db.commit()