# safety_server/models.py
from database import Base
from sqlalchemy import (
    Column, Integer, String, Float, Boolean, DateTime, ForeignKey, Text, Date, UniqueConstraint, func
)
from sqlalchemy.ext.declarative import declarative_base
from datetime import datetime

# ------------------------------------------------------------------
# USERS
# ------------------------------------------------------------------
class User(Base):
    __tablename__ = "users"
    id            = Column(Integer, primary_key=True, index=True)
    username      = Column(String(50),  unique=True, nullable=False, index=True)
    email         = Column(String(120), unique=True, nullable=False, index=True)
    password_hash = Column(String(128), nullable=False)
    full_name     = Column(String(120))
    employee_id   = Column(String(40), unique=True, nullable=False)
    department    = Column(String(80))
    role          = Column(String(20), default="worker")
    is_active     = Column(Boolean, default=True)
    created_at    = Column(DateTime, server_default=func.now())
    updated_at    = Column(DateTime, onupdate=func.now())
    fcm_token     = Column(String(512), nullable=True)
    fcm_platform = Column(String(20), nullable=True)
    fcm_token_updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

# ------------------------------------------------------------------
# SAFETY SCORE (single row per user)
# ------------------------------------------------------------------
class SafetyScore(Base):
    __tablename__ = "safety_scores"
    id               = Column(Integer, primary_key=True, index=True)
    user_id          = Column(Integer, ForeignKey("users.id"), unique=True, nullable=False, index=True)
    current_score    = Column(Float, nullable=False, default=100.0)
    total_violations = Column(Integer, default=0)
    ppe_violations   = Column(Integer, default=0)
    posture_violations = Column(Integer, default=0)
    last_updated     = Column(DateTime, server_default=func.now(), onupdate=func.now())

# ------------------------------------------------------------------
# VIO HISTORY – 14-day chart
# ------------------------------------------------------------------
class ViolationHistory(Base):
    __tablename__ = "violation_history"
    id                 = Column(Integer, primary_key=True, index=True)
    user_id            = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    date               = Column(Date, nullable=False, index=True)
    ppe_violations     = Column(Integer, default=0)
    posture_violations = Column(Integer, default=0)
    total_violations   = Column(Integer, default=0)
    __table_args__ = (
        UniqueConstraint("user_id", "date"),   # one row per user/day
        {"sqlite_autoincrement": True},
    )

# ------------------------------------------------------------------
# INDIVIDUAL VIOLATIONS
# ------------------------------------------------------------------
class Violation(Base):
    __tablename__ = "violations"
    id             = Column(Integer, primary_key=True, index=True)
    user_id        = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    violation_type = Column(String(20), nullable=False)  # "ppe" | "posture"
    severity       = Column(String(20), nullable=False)
    points_deducted = Column(Integer, default=0)
    evidence_url   = Column(String(512))
    description    = Column(Text)
    timestamp      = Column(DateTime, server_default=func.now(), index=True)
    acknowledged   = Column(Boolean, default=False)
    acknowledged_at = Column(DateTime)
    confidence     = Column(Float)
    camera_id      = Column(String(40))
    location       = Column(String(120))

# ------------------------------------------------------------------
# ALERTS – real-time push + local list
# ------------------------------------------------------------------
class Alert(Base):
    __tablename__ = "alerts"
    id           = Column(Integer, primary_key=True, index=True)
    user_id      = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    violation_id = Column(Integer, ForeignKey("violations.id"), nullable=True)
    title        = Column(String(200), nullable=False)
    message      = Column(Text, nullable=False)
    alert_type   = Column(String(20), nullable=False)
    severity     = Column(String(20), nullable=False)
    is_read      = Column(Boolean, default=False)
    created_at   = Column(DateTime, server_default=func.now(), index=True)
    read_at      = Column(DateTime)

# ------------------------------------------------------------------
# DOCUMENTS – safety guidelines
# ------------------------------------------------------------------
class Document(Base):
    __tablename__ = "documents"
    id            = Column(Integer, primary_key=True, index=True)
    title         = Column(String(255), nullable=False)
    description   = Column(Text)
    category      = Column(String(80), nullable=False, index=True)
    file_url      = Column(String(512))
    thumbnail_url = Column(String(512))
    content       = Column(Text)
    created_at    = Column(DateTime, server_default=func.now())
    updated_at    = Column(DateTime, onupdate=func.now())

# ------------------------------------------------------------------
# FCM TOKENS – push notifications
# ------------------------------------------------------------------
class DeviceToken(Base):
    __tablename__ = "device_tokens"
    id         = Column(Integer, primary_key=True, index=True)
    user_id    = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    employee_id  = Column(String(40), unique=True, nullable=False, index=True)
    token      = Column(String(256), nullable=False, unique=True)
    platform   = Column(String(20), nullable=False)  # android / ios
    created_at = Column(DateTime, server_default=func.now())
# ---------- Edge-device tables ----------
class EdgeDevice(Base):
    __tablename__ = "edge_devices"
    id             = Column(Integer, primary_key=True, index=True)
    device_id      = Column(String(80), unique=True, nullable=False, index=True)
    device_name    = Column(String(120))
    location       = Column(String(120))
    camera_type    = Column(String(40))
    api_key        = Column(String(64), unique=True, nullable=False)
    is_active      = Column(Boolean, default=True)
    last_heartbeat = Column(DateTime)

class DetectionLog(Base):
    __tablename__ = "detection_logs"
    id                = Column(Integer, primary_key=True, index=True)
    device_id         = Column(String(80), nullable=False, index=True)
    detection_type    = Column(String(40), nullable=False)
    confidence        = Column(Float)
    timestamp         = Column(DateTime, nullable=False, index=True)
    extra_data        = Column(Text)
    processed         = Column(Boolean, default=False)
    violation_created = Column(Boolean, default=False)