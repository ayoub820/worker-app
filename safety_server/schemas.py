# safety_server/schemas.py
from pydantic import BaseModel, Field, field_validator
from typing import List, Optional
from datetime import datetime, date
from typing import Literal

ScoreLevel = Literal["EXCELLENT", "WARNING", "CRITICAL"]
# ------------------------------------------------------------------
# AUTH
# ------------------------------------------------------------------
class TokenPair(BaseModel):
    access_token:  str
    refresh_token: str
    employee_id:   str

class UserLogin(BaseModel):
    username: str = Field(..., min_length=3, max_length=50)
    password: str = Field(..., min_length=6)

class UserCreate(BaseModel):
    username:    str = Field(..., min_length=3, max_length=50)
    email:       str = Field(..., pattern=r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
    password:    str = Field(..., min_length=6)
    full_name:   Optional[str] = Field(None, max_length=120)
    employee_id: str = Field(..., min_length=2, max_length=40)
    department:  Optional[str] = Field(None, max_length=80)

class UserOut(BaseModel):
    id:          int
    username:    str
    email:       str
    full_name:   Optional[str]
    employee_id: str
    department:  Optional[str]
    role:        str
    is_active:   bool
    created_at:  datetime
    fcm_token: Optional[str]
    fcm_platform: Optional[str]
    fcm_token_updated_at: Optional[datetime]
    created_at: datetime

    model_config = {"from_attributes": True}

# ------------------------------------------------------------------
# SAFETY SCORE
# ------------------------------------------------------------------
class ViolationHistoryPoint(BaseModel):
    date: date
    ppe_violations: int
    posture_violations: int

class SafetyScoreOut(BaseModel):
    current_score:      float = Field(..., ge=0, le=100)
    total_violations:   int
    ppe_violations:     int
    posture_violations: int
    last_updated:       datetime
    history:            List[ViolationHistoryPoint]
    score_level:        ScoreLevel

# ------------------------------------------------------------------
# VIOLATION
# ------------------------------------------------------------------
class ViolationCreate(BaseModel):
    user_id:          int
    violation_type:   str = Field(..., pattern=r'^(ppe|posture)$')
    severity:         str = Field(..., pattern=r'^(low|medium|high|critical)$')
    points_deducted:  int = Field(0, ge=0)
    evidence_url:     Optional[str] = None
    description:      Optional[str] = None
    confidence:       Optional[float] = Field(None, ge=0.0, le=1.0)
    camera_id:        Optional[str] = None
    location:         Optional[str] = None

class ViolationAcknowledge(BaseModel):
    violation_id: int

class ViolationOut(BaseModel):
    id:              int
    user_id:         int
    violation_type:  str
    severity:        str
    points_deducted: int
    evidence_url:    Optional[str]
    description:     Optional[str]
    timestamp:       datetime
    acknowledged:    bool
    acknowledged_at: Optional[datetime]
    confidence:      Optional[float]
    camera_id:       Optional[str]
    location:        Optional[str]

    model_config = {"from_attributes": True}

# ------------------------------------------------------------------
# ALERT
# ------------------------------------------------------------------
class AlertCreate(BaseModel):
    user_id:      int
    violation_id: Optional[int] = None
    title:        str = Field(..., max_length=200)
    message:      str
    alert_type:   str = Field(..., pattern=r'^(violation|info|warning)$')
    severity:     str = Field(..., pattern=r'^(low|medium|high|critical)$')

class AlertOut(BaseModel):
    id:           int
    user_id:      int
    violation_id: Optional[int]
    title:        str
    message:      str
    alert_type:   str
    severity:     str
    is_read:      bool
    created_at:   datetime
    read_at:      Optional[datetime]

    model_config = {"from_attributes": True}

class AlertMarkRead(BaseModel):
    alert_ids: List[int]

# ------------------------------------------------------------------
# DOCUMENT
# ------------------------------------------------------------------
class DocumentCreate(BaseModel):
    title:         str
    description:   Optional[str]
    category:      str
    file_url:      Optional[str]
    thumbnail_url: Optional[str]
    content:       Optional[str]

class DocumentOut(BaseModel):
    id:            int
    title:         str
    description:   Optional[str]
    category:      str
    file_url:      Optional[str]
    thumbnail_url: Optional[str]
    content:       Optional[str]
    created_at:    datetime
    updated_at:    Optional[datetime]

    model_config = {"from_attributes": True}

# ------------------------------------------------------------------
# SYNC
# ------------------------------------------------------------------
class InitialSyncResponse(BaseModel):
    user:        UserOut
    current_score: SafetyScoreOut
    violations:  List[ViolationOut]
    alerts:      List[AlertOut]
    documents:   List[DocumentOut]

class DeltaSyncResponse(BaseModel):
    new_violations:        List[ViolationOut]
    new_alerts:            List[AlertOut]
    updated_documents:     List[DocumentOut]
    deleted_violation_ids: List[int]
    deleted_alert_ids:     List[int]
    server_time:           datetime

# ------------------------------------------------------------------
# EDGE DETECTION
# ------------------------------------------------------------------
class DetectionEvent(BaseModel):
    device_id:      str
    employee_id:    Optional[str] = None
    detection_type: str
    confidence:     float
    timestamp:      datetime
    image_base64:   Optional[str] = None
    location:       Optional[str] = None
    metadata:       Optional[dict] = None

class DetectionResponse(BaseModel):
    success:      bool
    message:      str
    violation_id: Optional[int] = None
    alert_sent:   Optional[bool] = None