# safety_server/api/routes/detection.py
"""
Edge-device interface – "The Eye"
Receives YOLO PPE detection results, creates violations, updates scores, pushes alerts
"""
import os
import secrets
from datetime import datetime, date
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Header
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
import base64

from database import get_db
from models import User, Violation, SafetyScore, ViolationHistory, Alert, EdgeDevice, DetectionLog
from schemas import DetectionEvent, DetectionResponse
from core.config import settings
from core.websocket_manager import manager
from services.score_calculator import calculate_penalty, update_safety_score
from services.notification_service import send_push_notification

router = APIRouter()

# ------------------------------------------------------------------
# YOLO PPE CLASS MAPPING – exact strings your .pt outputs
# ------------------------------------------------------------------
PPE_CLASSES = {
    "vest", "no-vest",
    "helmet", "no-helmet",
    "boots", "no-boots",
    "goggles", "no-goggles",
    "gloves", "no-gloves",
}

def _map_detection_to_violation(detection_type: str) -> Optional[str]:
    """
    PC-camera YOLO PPE .pt only.
    Returns 'ppe' for any 'no-X' class, else None (ignored).
    Posture model will be added later.
    """
    dt = detection_type.lower()
    if dt not in PPE_CLASSES:
        return None
    return "ppe" if dt.startswith("no-") else None   # ignore good PPE

# ------------------------------------------------------------------
# Auth helper – async
# ------------------------------------------------------------------
async def _verify_edge_device(api_key: str, db: AsyncSession) -> EdgeDevice:
    print(f"🔑 Comparing '{api_key}' == '{settings.EDGE_DEVICE_API_KEY}'")
    device = await db.scalar(
        select(EdgeDevice).filter(
            EdgeDevice.api_key == api_key,
            EdgeDevice.is_active.is_(True)
        )
    )
    if not device:
        raise HTTPException(401, "Invalid API key")
    device.last_heartbeat = datetime.utcnow()
    await db.commit()
    return device

# ------------------------------------------------------------------
# MAIN ENDPOINT – consume detection
# ------------------------------------------------------------------
@router.post("/event", response_model=DetectionResponse)
async def receive_detection_event(
    event: DetectionEvent,
    x_api_key: str = Header(...),
    db: AsyncSession = Depends(get_db),
):
    print(f"🎥 Detection from device={event.device_id} employee={event.employee_id} type={event.detection_type}")
    device = await _verify_edge_device(x_api_key, db)

    # 1. log raw detection
    log = DetectionLog(
        device_id=event.device_id,
        detection_type=event.detection_type,
        confidence=event.confidence,
        timestamp=event.timestamp,
    )
    db.add(log)

    if not event.employee_id:
        log.processed = True
        await db.commit()
        return DetectionResponse(
            success=False,
            message="No employee identified",
            alert_sent=False,
        )

    user = await db.scalar(select(User).filter(User.employee_id == event.employee_id))
    if not user:
        log.processed = True
        await db.commit()
        return DetectionResponse(
            success=False,
            message=f"Employee {event.employee_id} not found",
            alert_sent=False,
        )

    # 2. map to violation type (PPE only)
    violation_type = _map_detection_to_violation(event.detection_type)
    if violation_type is None:
        log.processed = True
        await db.commit()
        return DetectionResponse(
            success=False,
            message="Detection class not relevant for PPE violations",
            alert_sent=False,
        )

    # 3. save evidence image
    evidence_url: Optional[str] = None
    if event.image_base64:
        os.makedirs(settings.UPLOAD_DIR, exist_ok=True)
        filename = f"{event.device_id}_{event.timestamp.strftime('%Y%m%d_%H%M%S')}.jpg"
        filepath = os.path.join(settings.UPLOAD_DIR, filename)
        with open(filepath, "wb") as f:
            f.write(base64.b64decode(event.image_base64))
        evidence_url = f"/uploads/evidence/{filename}"

    # 4. severity & penalty
    severity = _determine_severity(event.confidence)
    points = calculate_penalty(violation_type, severity)
    new_score = await update_safety_score(user.id, violation_type, points, db)

    # 5. create violation
    violation = Violation(
        user_id=user.id,
        violation_type=violation_type,
        severity=severity,
        points_deducted=points,
        evidence_url=evidence_url,
        description=f"YOLO detected: {event.detection_type}",
        confidence=event.confidence,
        camera_id=event.device_id,
        location=event.location or device.location,
        timestamp=event.timestamp,
    )
    db.add(violation)
    await db.flush()  # get violation.id

    # 6. daily history
    await _update_daily_history(user.id, violation_type, db)

    # 7. dynamic missing/done alert
    if event.detection_type.lower().startswith("no-"):
        item = event.detection_type[3:].replace("-", " ").title()
        title = f"⚠️ {item} missing"
        message = f"{item} is missing at {event.location or device.location}. Points deducted: -{points}"
    else:
        item = event.detection_type.replace("-", " ").title()
        title = f"✅ {item} done"
        message = f"{item} is correctly worn at {event.location or device.location}."

    alert = Alert(
        user_id=user.id,
        violation_id=violation.id,
        title=title,
        message=message,
        alert_type="violation",
        severity=severity,
    )
    db.add(alert)
    await db.commit()

    print(f"✅ Violation {violation.id} created for user={user.username}")

    # 8. ✅ REAL-TIME: Send score update via WebSocket
    print(f"📊 Sending real-time score update: {new_score}")
    await manager.send_score_update(
        employee_id=event.employee_id,
        new_score=new_score
    )

    # 9. ✅ REAL-TIME: Send alert via WebSocket
    await manager.send_alert_to_user(
        employee_id=event.employee_id,
        payload={
            "id": alert.id,
            "user_id": user.id,
            "violation_id": violation.id,
            "title": alert.title,
            "message": alert.message,
            "alert_type": alert.alert_type,
            "severity": alert.severity,
            "is_read": alert.is_read,
            "created_at": alert.created_at.isoformat(),
            "read_at": None,
        }
    )

    # 10. FCM push
    alert_sent = await send_push_notification(
        employee_id=event.employee_id,
        title=alert.title,
        body=alert.message,
        data={"violation_id": str(violation.id)},
        db=db, 
    )

    # 11. mark processed
    log.processed = True
    log.violation_created = True
    await db.commit()

    return DetectionResponse(
        success=True,
        message="Violation processed",
        violation_id=violation.id,
        alert_sent=alert_sent,
    )

# ------------------------------------------------------------------
# HEARTBEAT – keep device alive
# ------------------------------------------------------------------
@router.post("/heartbeat", response_model=dict)
async def device_heartbeat(
    device_id: str,
    x_api_key: str = Header(...),
    db: AsyncSession = Depends(get_db),
):
    device = await _verify_edge_device(x_api_key, db)
    return {
        "status": "ok",
        "device_id": device.device_id,
        "timestamp": datetime.utcnow(),
    }

# ------------------------------------------------------------------
# REGISTER NEW DEVICE (admin only)
# ------------------------------------------------------------------
@router.post("/register-device", response_model=dict)
async def register_edge_device(
    device_id: str,
    device_name: str,
    location: str,
    camera_type: str,
    master_api_key: str = Header(...),
    db: AsyncSession = Depends(get_db),
):
    if master_api_key != settings.EDGE_DEVICE_API_KEY:
        raise HTTPException(401, "Invalid master API key")

    exists = await db.scalar(select(EdgeDevice).filter(EdgeDevice.device_id == device_id))
    if exists:
        raise HTTPException(400, "Device already registered")

    api_key = secrets.token_urlsafe(32)
    device = EdgeDevice(
        device_id=device_id,
        device_name=device_name,
        location=location,
        camera_type=camera_type,
        api_key=api_key,
        is_active=True,
    )
    db.add(device)
    await db.commit()
    return {
        "success": True,
        "device_id": device_id,
        "api_key": api_key,
        "message": "Device registered",
    }

# ------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------
def _determine_severity(confidence: float) -> str:
    if confidence >= 0.9:
        return "critical"
    if confidence >= 0.7:
        return "high"
    if confidence >= 0.5:
        return "medium"
    return "low"

async def _update_daily_history(user_id: int, violation_type: str, db: AsyncSession) -> None:
    today = date.today()
    hist = await db.scalar(
        select(ViolationHistory).filter(
            ViolationHistory.user_id == user_id,
            ViolationHistory.date == today,
        )
    )
    if not hist:
        hist = ViolationHistory(
            user_id=user_id,
            date=today,
            ppe_violations=0,
            posture_violations=0,
            total_violations=0,
        )
        db.add(hist)

    if violation_type == "ppe":
        hist.ppe_violations += 1
    else:
        hist.posture_violations += 1
    hist.total_violations += 1
    await db.commit()