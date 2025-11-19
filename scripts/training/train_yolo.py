"""
YOLOv8 Training Script for Urine Microscopy Object Detection
Run this script after preparing your dataset in YOLO format
"""

from ultralytics import YOLO
import os

# Configuration
DATASET_PATH = "dataset"  # Path to your dataset folder
MODEL_SIZE = "yolov8n"    # Options: yolov8n (nano), yolov8s (small), yolov8m (medium)
EPOCHS = 100              # Training epochs (increase for better accuracy)
IMG_SIZE = 640            # Image size for training
BATCH_SIZE = 16           # Adjust based on your GPU memory

def train_model():
    """Train YOLOv8 model on urine microscopy dataset"""
    
    print("🚀 Starting YOLOv8 training for urine microscopy detection...")
    print(f"Model: {MODEL_SIZE}")
    print(f"Epochs: {EPOCHS}")
    print(f"Image size: {IMG_SIZE}")
    
    # Load pretrained model
    model = YOLO(f"{MODEL_SIZE}.pt")
    
    # Train the model
    results = model.train(
        data=f"{DATASET_PATH}/data.yaml",  # Dataset configuration
        epochs=EPOCHS,
        imgsz=IMG_SIZE,
        batch=BATCH_SIZE,
        name="urine_microscopy",
        patience=20,  # Early stopping patience
        save=True,
        device=0,  # Use GPU 0 (change to 'cpu' if no GPU)
        workers=8,
        project="runs/detect",
        
        # Augmentation settings
        hsv_h=0.015,
        hsv_s=0.7,
        hsv_v=0.4,
        degrees=10.0,
        translate=0.1,
        scale=0.5,
        flipud=0.5,
        fliplr=0.5,
        mosaic=1.0,
    )
    
    print("✅ Training completed!")
    print(f"Best model saved at: runs/detect/urine_microscopy/weights/best.pt")
    
    return model

def export_to_coreml(model_path="runs/detect/urine_microscopy/weights/best.pt"):
    """Export trained model to Core ML format"""
    
    print("\n📦 Exporting to Core ML format...")
    
    # Load trained model
    model = YOLO(model_path)
    
    # Export to Core ML
    model.export(
        format="coreml",
        imgsz=IMG_SIZE,
        nms=True,  # Include NMS in the model
        half=False,  # Use full precision
    )
    
    print("✅ Core ML export completed!")
    print(f"Model saved at: {model_path.replace('.pt', '.mlpackage')}")
    print("\n📋 Next steps:")
    print("1. Rename the .mlpackage to 'UrineMicroscopyDetector.mlmodel'")
    print("2. Drag it into your Xcode project")
    print("3. Ensure Target Membership is checked")
    print("4. Build and run the app!")

def validate_dataset():
    """Validate dataset structure"""
    
    required_files = [
        f"{DATASET_PATH}/data.yaml",
        f"{DATASET_PATH}/train/images",
        f"{DATASET_PATH}/train/labels",
        f"{DATASET_PATH}/valid/images",
        f"{DATASET_PATH}/valid/labels",
    ]
    
    print("🔍 Validating dataset structure...")
    
    for path in required_files:
        if not os.path.exists(path):
            print(f"❌ Missing: {path}")
            return False
    
    print("✅ Dataset structure is valid!")
    return True

if __name__ == "__main__":
    # Step 1: Validate dataset
    if not validate_dataset():
        print("\n❌ Dataset validation failed!")
        print("Expected structure:")
        print("dataset/")
        print("  ├── data.yaml")
        print("  ├── train/")
        print("  │   ├── images/")
        print("  │   └── labels/")
        print("  └── valid/")
        print("      ├── images/")
        print("      └── labels/")
        exit(1)
    
    # Step 2: Train model
    model = train_model()
    
    # Step 3: Export to Core ML
    export_to_coreml()
    
    print("\n🎉 All done! Your model is ready for iOS integration.")
