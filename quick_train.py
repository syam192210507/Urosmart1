#!/usr/bin/env python3
"""
Quick Training Script for UroSmart
Simplified training with minimal configuration
"""

import os
import sys
from pathlib import Path
import subprocess

def check_dataset():
    """Check if dataset exists and has images"""
    dataset_path = Path("dataset_yolo")
    train_images = list((dataset_path / "train" / "images").glob("*.jpg")) + \
                   list((dataset_path / "train" / "images").glob("*.png"))
    valid_images = list((dataset_path / "valid" / "images").glob("*.jpg")) + \
                   list((dataset_path / "valid" / "images").glob("*.png"))
    
    return len(train_images) > 0 and len(valid_images) > 0, len(train_images), len(valid_images)

def download_dataset_instructions():
    """Show instructions for downloading dataset"""
    print("\n" + "="*70)
    print("📥 DATASET DOWNLOAD REQUIRED")
    print("="*70)
    print("\nYour dataset is empty. Please download it from Roboflow:")
    print("\n1. Go to: https://universe.roboflow.com/doctor-app/app-iaxyc/dataset/9")
    print("\n2. Click 'Download' and select 'YOLOv8' format")
    print("\n3. Extract the downloaded file to:")
    print("   /Users/sail/Desktop/UroSmart/dataset_yolo/")
    print("\n4. After extraction, run this script again")
    print("\n" + "="*70 + "\n")

def main():
    print("\n" + "="*70)
    print("🚀 UroSmart Quick Training")
    print("="*70)
    
    # Check dataset
    print("\n📁 Checking dataset...")
    has_dataset, train_count, valid_count = check_dataset()
    
    if not has_dataset:
        print("❌ Dataset not found or empty!")
        download_dataset_instructions()
        sys.exit(1)
    
    print(f"✅ Dataset found!")
    print(f"   Training images: {train_count}")
    print(f"   Validation images: {valid_count}")
    
    # Check dependencies
    print("\n📦 Checking dependencies...")
    try:
        import ultralytics
        print(f"✅ ultralytics {ultralytics.__version__}")
    except ImportError:
        print("❌ ultralytics not installed")
        print("   Run: pip install ultralytics")
        sys.exit(1)
    
    # Start training
    print("\n" + "="*70)
    print("🎯 Starting Training")
    print("="*70)
    print("\nConfiguration:")
    print("  Model: YOLOv8 Nano (fastest, good for mobile)")
    print("  Epochs: 150")
    print("  Image Size: 640")
    print("  Batch Size: 16")
    print("  Device: MPS (Apple Silicon)")
    print("  Classes: 5 (Yeast, Triple Phosphate, Calcium Oxalate, Squamous Cells, Uric Acid)")
    print("\n" + "="*70 + "\n")
    
    # Import and run training
    from ultralytics import YOLO
    
    try:
        # Load model
        print("📥 Loading YOLOv8 Nano model...")
        model = YOLO("yolov8n.pt")
        
        # Train
        print("\n🔄 Training started...")
        print("   This may take 30-60 minutes depending on your hardware\n")
        
        results = model.train(
            data="dataset_yolo/data.yaml",
            epochs=150,
            imgsz=640,
            batch=16,
            name="urosmart_model",
            patience=30,
            save=True,
            device="mps",
            workers=4,
            project="runs/detect",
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
            optimizer='AdamW',
            lr0=0.001,
            lrf=0.01,
            momentum=0.937,
            weight_decay=0.0005,
            warmup_epochs=3.0,
            amp=True,
            verbose=True,
        )
        
        print("\n" + "="*70)
        print("✅ TRAINING COMPLETED!")
        print("="*70)
        
        # Export to Core ML
        print("\n📦 Exporting to Core ML format...")
        try:
            model_path = "runs/detect/urosmart_model/weights/best.pt"
            model = YOLO(model_path)
            model.export(format="coreml", imgsz=640, nms=True, half=False)
            print("✅ Core ML export successful!")
        except Exception as e:
            print(f"⚠️  Core ML export failed: {e}")
        
        # Show results
        print("\n" + "="*70)
        print("📊 TRAINING RESULTS")
        print("="*70)
        print("\n📁 Model saved to:")
        print("   runs/detect/urosmart_model/weights/best.pt")
        print("\n📊 Metrics:")
        print("   • Results: runs/detect/urosmart_model/results.csv")
        print("   • Plot: runs/detect/urosmart_model/results.png")
        print("   • Confusion Matrix: runs/detect/urosmart_model/confusion_matrix.png")
        print("\n📱 iOS Integration:")
        print("   1. Find Core ML model: runs/detect/urosmart_model/weights/best_saved_model/")
        print("   2. Rename to: UrineMicroscopyDetector.mlmodel")
        print("   3. Drag into Xcode project")
        print("   4. Build and run the app")
        print("\n" + "="*70 + "\n")
        
        return 0
        
    except Exception as e:
        print(f"\n❌ Training failed: {e}")
        import traceback
        traceback.print_exc()
        return 1

if __name__ == "__main__":
    sys.exit(main())
