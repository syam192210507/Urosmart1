#!/usr/bin/env python3
"""
Train YOLOv8 model for backend integration
"""

import os
from pathlib import Path

def train_yolo_model():
    """Train YOLOv8 model for urine microscopy detection"""
    
    try:
        from ultralytics import YOLO
    except ImportError:
        print("❌ Error: ultralytics not installed")
        print("\nInstall with:")
        print("  pip install ultralytics torch torchvision")
        return False
    
    print("🚀 Training YOLOv8 Model for Backend")
    print("=" * 60)
    
    # Configuration
    DATA_YAML = "/Users/sail/Desktop/UroSmart/dataset_yolo/data.yaml"
    MODEL_SIZE = "yolov8s"  # Options: yolov8n (nano), yolov8s (small), yolov8m (medium)
    EPOCHS = 300
    IMG_SIZE = 640
    BATCH_SIZE = 16
    PROJECT = "/Users/sail/Desktop/UroSmart/runs"
    NAME = "urine_detection"
    
    # Check if dataset exists
    if not os.path.exists(DATA_YAML):
        print(f"❌ Error: Dataset not found at {DATA_YAML}")
        print("\nFirst convert your dataset:")
        print("  python scripts/training/convert_createml_to_yolo.py")
        return False
    
    print(f"📊 Training Configuration:")
    print(f"  Model: {MODEL_SIZE}")
    print(f"  Epochs: {EPOCHS}")
    print(f"  Image Size: {IMG_SIZE}")
    print(f"  Batch Size: {BATCH_SIZE}")
    print(f"  Dataset: {DATA_YAML}")
    print("=" * 60)
    
    # Initialize model
    print("\n📦 Loading pre-trained model...")
    model = YOLO(f"{MODEL_SIZE}.pt")
    
    # Train
    print("\n🏋️ Starting training...")
    print("⏱️  This will take 1-3 hours with GPU, 6-12 hours without GPU")
    print("💡 You can stop training with Ctrl+C and use the last checkpoint")
    print()
    
    try:
        results = model.train(
            data=DATA_YAML,
            epochs=EPOCHS,
            imgsz=IMG_SIZE,
            batch=BATCH_SIZE,
            project=PROJECT,
            name=NAME,
            patience=50,  # Early stopping patience
            save=True,
            save_period=10,  # Save checkpoint every 10 epochs
            cache=True,  # Cache images for faster training
            device='mps',  # Use Apple Silicon GPU if available
            workers=4,
            verbose=True,
            plots=True,  # Generate training plots
        )
        
        print("\n✅ Training complete!")
        print(f"📁 Results saved to: {PROJECT}/{NAME}")
        print(f"🎯 Best model: {PROJECT}/{NAME}/weights/best.pt")
        print(f"📊 Last model: {PROJECT}/{NAME}/weights/last.pt")
        
        # Validate the model
        print("\n🔍 Validating model...")
        metrics = model.val()
        
        print(f"\n📊 Validation Results:")
        print(f"  mAP50: {metrics.box.map50:.3f}")
        print(f"  mAP50-95: {metrics.box.map:.3f}")
        print(f"  Precision: {metrics.box.mp:.3f}")
        print(f"  Recall: {metrics.box.mr:.3f}")
        
        # Deploy to backend
        print("\n🚀 Deploying model to backend...")
        best_model = Path(PROJECT) / NAME / "weights" / "best.pt"
        backend_models = Path("/Users/sail/Desktop/UroSmart/backend/models")
        backend_models.mkdir(exist_ok=True)
        
        import shutil
        shutil.copy2(best_model, backend_models / "best.pt")
        
        print(f"✅ Model deployed to: {backend_models / 'best.pt'}")
        print("\n🎉 Ready to use! Start backend with:")
        print("  cd backend && python app.py")
        
        return True
        
    except KeyboardInterrupt:
        print("\n\n⚠️  Training interrupted!")
        print("💡 You can still use the last checkpoint:")
        print(f"   {PROJECT}/{NAME}/weights/last.pt")
        return False
    except Exception as e:
        print(f"\n❌ Training error: {e}")
        return False


if __name__ == '__main__':
    import sys
    
    print("=" * 60)
    print("🔬 UroSmart YOLOv8 Training")
    print("=" * 60)
    
    # Check for GPU
    try:
        import torch
        if torch.backends.mps.is_available():
            print("✅ Apple Silicon GPU detected (MPS)")
        elif torch.cuda.is_available():
            print(f"✅ CUDA GPU detected: {torch.cuda.get_device_name(0)}")
        else:
            print("⚠️  No GPU detected - training will be slow")
            print("   Consider using Google Colab for faster training")
    except ImportError:
        print("⚠️  PyTorch not installed")
    
    print()
    
    # Confirm before starting
    if len(sys.argv) > 1 and sys.argv[1] == '--yes':
        proceed = True
    else:
        response = input("Start training? This will take several hours. (yes/no): ")
        proceed = response.lower() in ['yes', 'y']
    
    if proceed:
        success = train_yolo_model()
        sys.exit(0 if success else 1)
    else:
        print("❌ Training cancelled")
        sys.exit(1)
