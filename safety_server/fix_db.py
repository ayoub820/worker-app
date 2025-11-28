# fix_db.py
from sqlalchemy.orm import Session
from database import SessionLocal
from models import User, SafetyScore, Violation, Alert

# Allowed types
ALERT_TYPES = {"violation", "info", "warning"}
VIOLATION_TYPES = {"ppe", "posture"}

def fix_database():
    db: Session = SessionLocal()
    try:
        print("Fixing invalid alert_type values...")
        alerts = db.query(Alert).all()
        for a in alerts:
            if a.alert_type not in ALERT_TYPES:
                print(f" - Alert {a.id}: changing {a.alert_type} -> 'info'")
                a.alert_type = "info"
        db.commit()

        print("Fixing missing SafetyScore rows...")
        users = db.query(User).all()
        for u in users:
            score = db.query(SafetyScore).filter(SafetyScore.user_id == u.id).first()
            if not score:
                print(f" - Creating SafetyScore for user {u.id}")
                score = SafetyScore(
                    user_id=u.id,
                    current_score=100.0,
                    total_violations=0,
                    ppe_violations=0,
                    posture_violations=0,
                )
                db.add(score)
        db.commit()

        print("Fixing invalid violation types...")
        violations = db.query(Violation).all()
        for v in violations:
            if v.violation_type not in VIOLATION_TYPES:
                print(f" - Violation {v.id}: changing {v.violation_type} -> 'ppe'")
                v.violation_type = "ppe"
        db.commit()

        print("Database fixes applied successfully ✅")

    finally:
        db.close()


if __name__ == "__main__":
    fix_database()
