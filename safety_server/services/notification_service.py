# safety_server/services/notification_service.py
"""
Firebase Cloud Messaging – full async wrapper
- looks up tokens in DB
- single & batch sends
- graceful when FCM not configured
- awaits every network call
"""
import asyncio
from typing import Optional, Dict, List

from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from core.config import settings
from models import DeviceToken

# ------------------------------------------------------------------
# SINGLE NOTIFICATION – full async with real token lookup
# ------------------------------------------------------------------
async def send_push_notification(
    employee_id: str,          # ← public key
    title: str,
    body: str,
    data: Optional[Dict[str, str]] = None,
    db: Optional[AsyncSession] = None,
) -> bool:
    """
    Send FCM to one employee.
    Returns True if message reached FCM (or dummy), False if no token / error.
    """
    if not settings.FCM_ENABLED or not settings.FCM_SERVER_KEY:
        print(f"📱 FCM disabled → dummy send to employee={employee_id}: {title}")
        return True

    if db is None:
        print(f"📱 No DB session → dummy send to employee={employee_id}: {title}")
        return True

    try:
        token = await db.scalar(
            select(DeviceToken.token)
            .filter(DeviceToken.employee_id == employee_id)   # ← lookup by employee_id
            .limit(1)
        )
        if not token:
            print(f"⚠️  No FCM token for employee={employee_id}")
            return False

        from firebase_admin import messaging
        message = messaging.Message(
            notification=messaging.Notification(title=title, body=body),
            data=data or {},
            token=token,
        )
        # send in a thread to avoid blocking the async event loop
        await asyncio.to_thread(messaging.send, message)
        # -----------------------------------------------------
        print(f"📱 Real FCM push sent to employee={employee_id}: {title}")
        return True
    except Exception as exc:
        print(f"❌ Push failed for employee={employee_id}: {exc}")
        return False


# ------------------------------------------------------------------
# BATCH SEND – concurrent, awaits all
# ------------------------------------------------------------------
async def send_batch_notifications(
    notifications: List[Dict[str, any]],
    db: AsyncSession,
) -> Dict[str, int]:
    tasks = [
        send_push_notification(
            n["employee_id"],
            n["title"],
            n["body"],
            n.get("data"),
            db,
        )
        for n in notifications
    ]
    results = await asyncio.gather(*tasks)
    return {
        "total": len(results),
        "success": sum(results),
        "failed": len(results) - sum(results),
    }


# ------------------------------------------------------------------
# TEMPLATES – reusable copy
# ------------------------------------------------------------------
class NotificationTemplates:
    @staticmethod
    def violation_detected(
        violation_type: str, location: Optional[str], points: int
    ) -> Dict[str, str]:
        return {
            "title": f"⚠️ {violation_type.upper()} violation detected",
            "body": f"{violation_type} violation at {location or 'your workstation'}. "
                    f"Points deducted: -{points}",
        }

    @staticmethod
    def score_threshold_crossed(score: float, threshold: str) -> Dict[str, str]:
        msgs = {
            "warning": f"⚠️ Your safety score is {score:.1f}%. Please review guidelines.",
            "critical": f"🚨 CRITICAL: Your safety score is {score:.1f}%. Act now!",
        }
        return {"title": "Safety score alert", "body": msgs.get(threshold, "Score updated")}

    @staticmethod
    def daily_summary(violations: int, score: float) -> Dict[str, str]:
        return {
            "title": "📊 Daily safety summary",
            "body": f"Today: {violations} violation(s). Current score: {score:.1f}%",
        }

    @staticmethod
    def achievement_unlocked(achievement: str) -> Dict[str, str]:
        return {"title": "🏆 Achievement unlocked!", "body": achievement}