# safety_server/api/routes/sync.py
from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, case, Date
from datetime import datetime, timedelta, date
from typing import List

from database import get_db
from core.security import get_current_user
from schemas import (
    InitialSyncResponse,
    DeltaSyncResponse,
    ViolationOut,
    AlertOut,
    DocumentOut,
    SafetyScoreOut,
    UserOut,
    ViolationHistoryPoint,
)
from models import User, SafetyScore, Violation, Alert, Document

router = APIRouter()

# ------------------------------------------------------------------
# INITIAL SYNC – full dump after login
# ------------------------------------------------------------------
@router.get("/initial", response_model=InitialSyncResponse)
async def initial_sync(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    user_out = UserOut.model_validate(current_user)

    # 1 safety-score row (create if missing)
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

    # 2 14-day history
    history = await _build_14_day_history(current_user.id, db)

    score_out = SafetyScoreOut(
        current_score=score.current_score,
        total_violations=score.total_violations,
        ppe_violations=score.ppe_violations,
        posture_violations=score.posture_violations,
        last_updated=score.last_updated,
        history=history,
        score_level=_score_to_level(score.current_score),  # see helper below
    )

    # 3 violations / alerts / docs
    violations = await db.scalars(
        select(Violation)
        .filter(Violation.user_id == current_user.id)
        .order_by(Violation.timestamp.desc())
    )
    alerts = await db.scalars(
        select(Alert)
        .filter(Alert.user_id == current_user.id)
        .order_by(Alert.created_at.desc())
    )
    documents = await db.scalars(select(Document).order_by(Document.created_at))

    return InitialSyncResponse(
        user=user_out,
        current_score=score_out,
        violations=[ViolationOut.model_validate(v) for v in violations],
        alerts=[AlertOut.model_validate(a) for a in alerts],
        documents=[DocumentOut.model_validate(d) for d in documents],
    )

# ------------------------------------------------------------------
# DELTA SYNC – incremental updates
# ------------------------------------------------------------------
from pydantic import BaseModel

class DeltaRequest(BaseModel):
    last_sync: datetime

@router.post("/delta", response_model=DeltaSyncResponse)
async def delta_sync(
    body: DeltaRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    last_sync = body.last_sync

    new_violations = await db.scalars(
        select(Violation)
        .filter(
            Violation.user_id == current_user.id,
            Violation.timestamp > last_sync,
        )
        .order_by(Violation.timestamp.desc())
    )
    new_alerts = await db.scalars(
        select(Alert)
        .filter(
            Alert.user_id == current_user.id,
            Alert.created_at > last_sync,
        )
        .order_by(Alert.created_at.desc())
    )

    # TODO: real delta when Document has updated_at
    updated_documents = await db.scalars(select(Document).order_by(Document.created_at))

    return DeltaSyncResponse(
        new_violations=[ViolationOut.model_validate(v) for v in new_violations],
        new_alerts=[AlertOut.model_validate(a) for a in new_alerts],
        updated_documents=[DocumentOut.model_validate(d) for d in updated_documents],
        deleted_violation_ids=[],
        deleted_alert_ids=[],
        server_time=datetime.utcnow(),
    )

# ------------------------------------------------------------------
# 14-day history helper – ASYNC
# ------------------------------------------------------------------
async def _build_14_day_history(user_id: int, db: AsyncSession) -> List[ViolationHistoryPoint]:
    today = date.today()
    start = today - timedelta(days=13)

    rows = await db.execute(
        select(
            func.date(Violation.timestamp).label("d"),
            func.sum(case((Violation.violation_type == "ppe", 1), else_=0)).label("ppe"),
            func.sum(case((Violation.violation_type == "posture", 1), else_=0)).label("posture"),
        )
        .filter(Violation.user_id == user_id, Violation.timestamp >= start)
        .group_by(func.date(Violation.timestamp))
        .order_by(func.date(Violation.timestamp))
    )

    lookup = {row.d: (int(row.ppe or 0), int(row.posture or 0)) for row in rows}

    history = []
    for i in range(14):
        day = start + timedelta(days=i)
        ppe, posture = lookup.get(day, (0, 0))
        history.append(
            ViolationHistoryPoint(
                date=day,
                ppe_violations=ppe,
                posture_violations=posture,
            )
        )
    return history

# ------------------------------------------------------------------
# Helper – map score → enum
# ------------------------------------------------------------------
def _score_to_level(score: float) -> str:
    if score >= 80:
        return "EXCELLENT"
    if score >= 50:
        return "WARNING"
    return "CRITICAL"