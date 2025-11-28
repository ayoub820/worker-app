# safety_server/core/websocket_manager.py
"""
WebSocket manager – real-time alerts & score updates to mobile clients
"""
import json
from datetime import datetime, timezone
from typing import Dict, Any, Optional
from fastapi import WebSocket

class ConnectionManager:
    """
    Keeps employee_id -> WebSocket map and provides typed helpers
    """

    def __init__(self) -> None:
        self._connections: Dict[str, WebSocket] = {}

    # ------------------------------------------------------------------
    # Lifecycle
    # ------------------------------------------------------------------
    async def connect(self, websocket: WebSocket, employee_id: str) -> None:
        await websocket.accept()
        # overwrite old socket if exists (user re-connected)
        self._connections[employee_id] = websocket
        print(f"✅ WS connected  user={employee_id}  total={len(self._connections)}")

    def disconnect(self, employee_id: str) -> None:
        self._connections.pop(employee_id, None)    
        print(f"❌ WS disconnected employee={employee_id}  total={len(self._connections)}")

    # ------------------------------------------------------------------
    # Targeted messages
    # ------------------------------------------------------------------
    async def send_alert_to_user(self, employee_id: str, payload: Dict[str, Any]) -> bool:
        """
        Send new-alert event to one user (Screen 3).
        payload == AlertOut.dict()
        """
        ws = self._connections.get(employee_id)
        if ws is None:
            return False
        try:
            await ws.send_json({"event": "new_alert", "data": payload})
            return True
        except Exception as exc:
            print(f"⚠️  send_alert_to_user failed: {exc}")
            self.disconnect(employee_id)
            return False

    async def send_score_update(self, employee_id: str, new_score: float) -> bool:
        """
        Send score-update event to one user (Screen 2 badge/chart).
        """
        ws = self._connections.get(employee_id)
        if ws is None:
            return False
        try:
            await ws.send_json(
                {
                    "event": "score_update",
                    "data": {
                        "new_score": new_score,
                        "timestamp": datetime.now(timezone.utc).isoformat(),
                    },
                }
            )
            return True
        except Exception as exc:
            print(f"⚠️  send_score_update failed: {exc}")
            self.disconnect(employee_id)
            return False

    # ------------------------------------------------------------------
    # Broadcast (unused today, but kept for future)
    # ------------------------------------------------------------------
    async def broadcast(self, payload: Dict[str, Any]) -> None:
        """
        Fire-and-forget to every connected client.
        Cleans up dead sockets automatically.
        """
        dead: set[str] = set()
        for uid, ws in self._connections.items():
            try:
                await ws.send_json(payload)
            except Exception:
                dead.add(uid)
        for uid in dead:
            self.disconnect(uid)


# ------------------------------------------------------------------
# Global singleton – imported by main.py & services
# ------------------------------------------------------------------
manager = ConnectionManager()