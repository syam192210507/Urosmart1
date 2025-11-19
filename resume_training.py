#!/usr/bin/env python3
"""
Resume UroSmart Model Training
Continues training from the last checkpoint
"""

import os
from pathlib import Path

# Check if ultralytics is installed
try:
    from ultralytics import YOLO
except ImportError:
    print("❌ ultralytics not installed")
    print("Run: pip install ultralytics")
    exit(1)

# Configuration
LAST_MODEL = "runs/detect/urosmart_model/weights/last.pt"
DATASET_PATH = "dataset_yolo/data.yaml"
REMAINING_EPOCHS = 150  # Will continue from where it stopped
IMG_SIZE = 640
BATCH_SIZE = 16
DEVICE = "mps"  # Apple Silicon GPU

def main():
    print("="*60)
    print("🔄 Resuming UroSmart Model Training")
    print("="*60)
    print()
    
    # Check if checkpoint exists
    if not os.path.exists(LAST_MODEL):
        print(f"❌ No checkpoint found at: {LAST_MODEL}")
        print("Starting fresh training instead...")
        model = YOLO("yolov8n.pt")
    else:
        print(f"✅ Found checkpoint: {LAST_MODEL}")
        model = YOLO(LAST_MODEL)
        print("📊 Resuming from last saved epoch")
    
    print()
    print("🚀 Continuing training...")
    print(f"📊 Epochs: {REMAINING_EPOCHS}")
    print(f"📊 Image size: {IMG_SIZE}")
    print(f"📊 Batch size: {BATCH_SIZE}")
    print(f"📊 Device: {DEVICE}")
    print()
    
    # Resume/Continue training
    results = model.train(
        data=DATASET_PATH,
        epochs=REMAINING_EPOCHS,
        imgsz=IMG_SIZE,
        batch=BATCH_SIZE,
        name="urosmart_model",
        patience=30,
        save=True,
        device=DEVICE,
        workers=4,
        project="runs/detect",
        resume=True,  # Resume from checkpoint
        
        # Data augmentation
        hsv_h=0.015,
        hsv_s=0.7,
        hsv_v=0.4,
        degrees=15.0,
        translate=0.1,
        scale=0.5,
        flipud=0.5,
        fliplr=0.5,
        mosaic=1.0,
        mixup=0.1,
        
        # Optimization
        optimizer='AdamW',
        lr0=0.001,
        lrf=0.01,
        momentum=0.937,
        weight_decay=0.0005,
        warmup_epochs=3.0,
        
        # Performance
        amp=True,
        verbose=True,
    )
    
    print()
    print("="*60)
    print("✅ Training Completed!")
    print("="*60)
    print()
    print("📁 Model saved at:")
    print(f"   Best: runs/detect/urosmart_model/weights/best.pt")
    print(f"   Last: runs/detect/urosmart_model/weights/last.pt")
    print()
    
    # Export to Core ML
    print("📦 Exporting to Core ML format...")
    try:
        best_model = YOLO("runs/detect/urosmart_model/weights/best.pt")
        best_model.export(
            format="coreml",
            imgsz=IMG_SIZE,
            nms=True,
            half=False,
        )
        print("✅ Core ML export completed!")
        print("📁 Location: runs/detect/urosmart_model/weights/best_saved_model/")
    except Exception as e:
        print(f"⚠️  Core ML export failed: {e}")
        print("You can export manually later")
    
    print()
    print("🎉 All done! Your model is ready for iOS integration.")

if __name__ == "__main__":
    main()
