# safety_server/api/routes/scores.py
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, cast, Date
from datetime import date, timedelta
from typing import List

from database import get_db
from core.security import get_current_user
from schemas import SafetyScoreOut, ViolationHistoryPoint
from models import User, SafetyScore, Violation, ViolationHistory
from .sync import _build_14_day_history, _score_to_level  # reuse helpers

router = APIRouter()

# ------------------------------------------------------------------
# CURRENT SCORE – dashboard header
# ------------------------------------------------------------------
@router.get("/current", response_model=SafetyScoreOut)
async def get_current_score(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    score = await db.scalar(
        select(SafetyScore).filter(SafetyScore.user_id == current_user.id)
    )
    if not score:
        score = SafetyScore(
            user_id=current_user.id,
            current_score=100.0,
            total_violations=0,
            ppe_violations=0,
            posture_violations=0,
        )
        db.add(score)
        await db.commit()
        await db.refresh(score)

    history = await _build_14_day_history(current_user.id, db)
    return SafetyScoreOut(
        current_score=score.current_score,
        total_violations=score.total_violations,
        ppe_violations=score.ppe_violations,
        posture_violations=score.posture_violations,
        last_updated=score.last_updated,
        history=history,
        score_level=_score_to_level(score.current_score),
    )

# ------------------------------------------------------------------
# CUSTOM HISTORY – up to 90 days for analytics
# ------------------------------------------------------------------
@router.get("/history/{days}")
async def get_score_history(
    days: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if not 1 <= days <= 90:
        raise HTTPException(400, "days must be 1-90")

    rows = await db.scalars(
        select(ViolationHistory)
        .filter(
            ViolationHistory.user_id == current_user.id,
            ViolationHistory.date >= date.today() - timedelta(days=days),
        )
        .order_by(ViolationHistory.date)
    )
    return {
        "days": days,
        "history": [ViolationHistoryPoint.model_validate(r) for r in rows],
    }

# ------------------------------------------------------------------
# LEADERBOARD – top N workers
# ------------------------------------------------------------------
@router.get("/leaderboard")
async def leaderboard(
    limit: int = 10,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if not 1 <= limit <= 100:
        raise HTTPException(400, "limit must be 1-100")

    rows = await db.execute(
        select(SafetyScore, User)
        .join(User)
        .filter(User.is_active.is_(True))
        .order_by(SafetyScore.current_score.desc())
        .limit(limit)
    )

    leaderboard = []
    for idx, (score, user) in enumerate(rows):
        leaderboard.append(
            {
                "rank": idx + 1,
                "username": user.username,
                "full_name": user.full_name,
                "department": user.department,
                "score": score.current_score,
                "total_violations": score.total_violations,
                "is_current_user": user.id == current_user.id,
            }
        )

    return {"leaderboard": leaderboard}