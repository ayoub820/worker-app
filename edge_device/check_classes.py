from ultralytics import YOLO

model = YOLO("ppe_detection.pt")
print(model.names)