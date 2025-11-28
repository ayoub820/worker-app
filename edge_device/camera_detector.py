#!/usr/bin/env python3
"""
FAST VERSION – Real-time webcam + threaded YOLO + sends missing-PPE events
Smooth camera, smooth UI, fast detections.
"""

import cv2
import threading
import time
import asyncio
import base64
import datetime
import os
import dotenv
import httpx
from ultralytics import YOLO

# ---------- config ----------
dotenv.load_dotenv()
BACKEND_URL = os.getenv("BACKEND_URL", "http://0.0.0.0:8000")
API_KEY     = os.getenv("EDGE_API_KEY", "123456")
DEVICE_ID   = os.getenv("DEVICE_ID", "CAM-001")
LOCATION    = os.getenv("LOCATION", "Assembly-Line-A")
EMPLOYEE_IDS = os.getenv("EMPLOYEE_IDS", "E123").split(",")
EMPLOYEE_IDS = [emp.strip() for emp in EMPLOYEE_IDS]
MODEL_PATH  = "ppe_detection.pt"
CONF_THRES  = 0.4
SEND_INTERVAL = 20       # seconds

# ---------- YOLO model ----------
model = YOLO(MODEL_PATH)
model.to("cpu")

# ---------- CLASS MAP ----------
# Map YOLO class indices to backend detection_type
MISSING_CLASSES = {
    4: "no-boots",
    5: "no-gloves",
    6: "no-goggles",
    7: "no-helmet",
    8: "no-vest",
}

# ---------- Global shared frame ----------
latest_frame = None
frame_lock = threading.Lock()


# ---------- Camera Thread ----------
def camera_thread():
    global latest_frame
    cap = cv2.VideoCapture(0, cv2.CAP_DSHOW)
    cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
    cap.set(cv2.CAP_PROP_FPS, 30)

    while True:
        ret, frame = cap.read()
        if not ret:
            continue
        with frame_lock:
            latest_frame = frame.copy()


# ---------- Backend Event Sender ----------
async def send_event(det_type, conf, image_b64, employee_id):
    payload = {
        "device_id": DEVICE_ID,
        "employee_id": employee_id,
        "detection_type": det_type,
        "confidence": conf,
        "timestamp": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "image_base64": image_b64,
        "location": LOCATION,
    }
    print(f"📡 Sending with X-API-Key: {API_KEY}")
    async with httpx.AsyncClient() as client:
        try:
            r = await client.post(
                f"{BACKEND_URL}/api/detection/event",
                json=payload,
                headers={"X-API-Key": API_KEY},
                timeout=10,
            )
            print(f"📤 SENT: {det_type} conf={conf:.2f} to {employee_id}")
        except Exception as e:
            print("❌ Error sending:", e)


# ---------- YOLO Thread ----------
def yolo_thread():
    last_sent = {cls: 0 for cls in MISSING_CLASSES}

    while True:
        time.sleep(0.5)
        with frame_lock:
            if latest_frame is None:
                continue
            frame = latest_frame.copy()

        results = model.predict(frame, imgsz=320, conf=CONF_THRES, verbose=False)
        boxes = results[0].boxes

        # show annotated
        annotated = results[0].plot()
        cv2.imshow("FAST PPE Detection", annotated)

        # exit key
        if cv2.waitKey(1) & 0xFF == ord('q'):
            os._exit(0)

        detected = {int(b.cls): float(b.conf) for b in boxes}

        # send missing PPE events ONLY
        for cls_id, det_type in MISSING_CLASSES.items():
            if cls_id in detected:
                conf = detected[cls_id]

                now = time.time()
                if now - last_sent[cls_id] >= SEND_INTERVAL:
                    _, buf = cv2.imencode(".jpg", frame)
                    img_b64 = base64.b64encode(buf).decode()
                    for emp_id in EMPLOYEE_IDS:
                        asyncio.run(send_event(det_type, conf, img_b64, emp_id))
                    last_sent[cls_id] = now


# ---------- Start Threads ----------
threading.Thread(target=camera_thread, daemon=True).start()
threading.Thread(target=yolo_thread, daemon=True).start()

print("[INFO] FAST PPE Detection started – press Q to quit")

while True:
    time.sleep(1)