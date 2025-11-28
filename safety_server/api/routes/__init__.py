# safety_server/api/routes/__init__.py
"""
Route Exports
Centralizes all API route imports
"""
from . import auth
from . import sync
from . import scores
from . import violations
from . import alerts
from . import detection
from . import documents

__all__ = [
    "auth",
    "sync",
    "scores",
    "violations",
    "alerts",
    "detection",
    "documents"
]