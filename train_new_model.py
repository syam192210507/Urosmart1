#!/usr/bin/env python3
"""
UroSmart Model Training Script
Trains YOLOv8 model on urine microscopy dataset with 5 classes
"""

import os
import sys
from pathlib import Path

# Configuration
DATASET_PATH = "dataset_yolo"
MODEL_SIZE = "yolov8n"  # nano - fastest, good for mobile
EPOCHS = 150  # More epochs for better accuracy
IMG_SIZE = 640
BATCH_SIZE = 16  # Adjust if you get memory errors
DEVICE = "mps"  # Use Apple Silicon GPU (change to "cpu" if needed)

# Classes in your dataset
CLASSES = ['calcium_oxalate', 'squamous_cells', 'triple_phosphate', 'uric_acid', 'yeast']

def check_dependencies():
    """Check if required packages are installed"""
    try:
        import ultralytics
        print(f"✅ ultralytics version: {ultralytics.__version__}")
        return True
    except ImportError:
        print("❌ ultralytics not installed")
        print("\nInstall with:")
        print("  pip install ultralytics")
        return False

def validate_dataset():
    """Validate dataset structure and count images"""
    print("\n🔍 Validating dataset...")
    
    dataset_dir = Path(DATASET_PATH)
    
    # Check required directories
    required_dirs = [
        dataset_dir / "train" / "images",
        dataset_dir / "train" / "labels",
        dataset_dir / "valid" / "images",
        dataset_dir / "valid" / "labels",
    ]
    
    for dir_path in required_dirs:
        if not dir_path.exists():
            print(f"❌ Missing: {dir_path}")
            return False
    
    # Count images
    train_images = list((dataset_dir / "train" / "images").glob("*.jpg")) + \
                   list((dataset_dir / "train" / "images").glob("*.png"))
    valid_images = list((dataset_dir / "valid" / "images").glob("*.jpg")) + \
                   list((dataset_dir / "valid" / "images").glob("*.png"))
    
    print(f"✅ Training images: {len(train_images)}")
    print(f"✅ Validation images: {len(valid_images)}")
    print(f"✅ Total images: {len(train_images) + len(valid_images)}")
    print(f"✅ Classes: {', '.join(CLASSES)}")
    
    if len(train_images) == 0:
        print("❌ No training images found!")
        return False
    
    return True

def train_model():
    """Train YOLOv8 model"""
    from ultralytics import YOLO
    
    print("\n🚀 Starting model training...")
    print(f"📊 Model: {MODEL_SIZE}")
    print(f"📊 Epochs: {EPOCHS}")
    print(f"📊 Image size: {IMG_SIZE}")
    print(f"📊 Batch size: {BATCH_SIZE}")
    print(f"📊 Device: {DEVICE}")
    print(f"📊 Classes: {len(CLASSES)}")
    
    # Load pretrained YOLOv8 model
    model = YOLO(f"{MODEL_SIZE}.pt")
    
    # Train the model
    results = model.train(
        data=f"{DATASET_PATH}/data.yaml",
        epochs=EPOCHS,
        imgsz=IMG_SIZE,
        batch=BATCH_SIZE,
        name="urosmart_model",
        patience=30,  # Early stopping
        save=True,
        device=DEVICE,
        workers=4,
        project="runs/detect",
        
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
        amp=True,  # Automatic Mixed Precision
        verbose=True,
    )
    
    print("\n✅ Training completed!")
    print(f"📁 Best model: runs/detect/urosmart_model/weights/best.pt")
    print(f"📁 Last model: runs/detect/urosmart_model/weights/last.pt")
    
    return model

def export_to_coreml():
    """Export trained model to Core ML format for iOS"""
    from ultralytics import YOLO
    
    model_path = "runs/detect/urosmart_model/weights/best.pt"
    
    if not os.path.exists(model_path):
        print(f"❌ Model not found: {model_path}")
        return False
    
    print("\n📦 Exporting to Core ML format...")
    
    # Load trained model
    model = YOLO(model_path)
    
    # Export to Core ML
    try:
        model.export(
            format="coreml",
            imgsz=IMG_SIZE,
            nms=True,  # Include NMS in the model
            half=False,  # Use full precision for better accuracy
        )
        
        print("✅ Core ML export completed!")
        print(f"📁 Model location: runs/detect/urosmart_model/weights/best_saved_model/")
        
        return True
    except Exception as e:
        print(f"❌ Export failed: {e}")
        return False

def show_next_steps():
    """Display next steps for iOS integration"""
    print("\n" + "="*60)
    print("🎉 MODEL TRAINING COMPLETE!")
    print("="*60)
    
    print("\n📋 NEXT STEPS:")
    print("\n1️⃣  Locate the Core ML model:")
    print("   📁 runs/detect/urosmart_model/weights/best_saved_model/")
    
    print("\n2️⃣  Rename the model:")
    print("   Old: best_saved_model")
    print("   New: UrineMicroscopyDetector.mlmodel")
    
    print("\n3️⃣  Add to Xcode:")
    print("   • Drag the .mlmodel file into Xcode project")
    print("   • Check 'Copy items if needed'")
    print("   • Ensure UroSmart target is selected")
    
    print("\n4️⃣  Update iOS code for new class 'uric_acid':")
    print("   • ImageAnalyzer.swift - Add uric_acid detection")
    print("   • AnalysisResult struct - Add uricAcid property")
    print("   • ResultsView.swift - Display uric acid results")
    
    print("\n5️⃣  Build and test:")
    print("   • Cmd+B to build")
    print("   • Cmd+R to run")
    print("   • Test with real microscopy images")
    
    print("\n📊 Training Metrics:")
    print("   Check: runs/detect/urosmart_model/results.png")
    print("   Check: runs/detect/urosmart_model/confusion_matrix.png")
    
    print("\n" + "="*60)

def main():
    """Main training pipeline"""
    print("="*60)
    print("🔬 UroSmart Model Training")
    print("="*60)
    
    # Step 1: Check dependencies
    if not check_dependencies():
        print("\n💡 Install ultralytics:")
        print("   source venv/bin/activate")
        print("   pip install ultralytics")
        sys.exit(1)
    
    # Step 2: Validate dataset
    if not validate_dataset():
        print("\n❌ Dataset validation failed!")
        sys.exit(1)
    
    # Step 3: Train model
    try:
        model = train_model()
    except Exception as e:
        print(f"\n❌ Training failed: {e}")
        sys.exit(1)
    
    # Step 4: Export to Core ML
    if not export_to_coreml():
        print("\n⚠️  Training succeeded but Core ML export failed")
        print("You can export manually later with:")
        print("  python -c \"from ultralytics import YOLO; YOLO('runs/detect/urosmart_model/weights/best.pt').export(format='coreml', nms=True)\"")
    
    # Step 5: Show next steps
    show_next_steps()

if __name__ == "__main__":
    main()
