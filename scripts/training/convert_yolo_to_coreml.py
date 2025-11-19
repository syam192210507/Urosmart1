#!/usr/bin/env python3
"""
Convert YOLOv8 model to Core ML format for iOS integration
"""

import os
import sys
from pathlib import Path

def convert_to_coreml(model_path=None, output_dir=None):
    """Convert YOLOv8 model to Core ML format"""
    
    try:
        from ultralytics import YOLO
    except ImportError:
        print("❌ Error: ultralytics not installed")
        print("\nInstall with:")
        print("  pip install ultralytics torch torchvision")
        return False
    
    print("🔄 Converting YOLOv8 to Core ML")
    print("=" * 60)
    
    # Default paths
    if model_path is None:
        model_path = "/Users/sail/Desktop/UroSmart/runs/urine_detection/weights/best.pt"
    
    if output_dir is None:
        output_dir = "/Users/sail/Desktop/UroSmart/UroSmart"
    
    # Check if model exists
    if not os.path.exists(model_path):
        print(f"❌ Error: Model not found at {model_path}")
        print("\nFirst train the model:")
        print("  python scripts/training/train_yolo_backend.py --yes")
        return False
    
    print(f"📦 Loading model from: {model_path}")
    model = YOLO(model_path)
    
    # Export to Core ML
    print("\n🔄 Exporting to Core ML format...")
    print("⏱️  This may take a few minutes...")
    
    try:
        # Export with NMS included
        export_path = model.export(
            format='coreml',
            imgsz=640,
            nms=True,  # Include Non-Maximum Suppression
            half=False,  # Use full precision (FP32)
        )
        
        print(f"\n✅ Export successful!")
        print(f"📁 Model saved at: {export_path}")
        
        # Get the exported model path
        model_dir = Path(model_path).parent.parent
        coreml_model = model_dir / f"{Path(model_path).stem}.mlpackage"
        
        if coreml_model.exists():
            print(f"\n📦 Core ML package: {coreml_model}")
            
            # Copy to iOS project
            ios_model_name = "UrineMicroscopyDetector.mlpackage"
            ios_model_path = Path(output_dir) / ios_model_name
            
            print(f"\n📲 Copying to iOS project...")
            
            # Backup old model if exists
            if ios_model_path.exists():
                backup_path = Path(output_dir) / "UrineMicroscopyDetector.mlpackage.backup"
                print(f"💾 Backing up old model to: {backup_path}")
                import shutil
                if backup_path.exists():
                    shutil.rmtree(backup_path)
                shutil.copytree(ios_model_path, backup_path)
                shutil.rmtree(ios_model_path)
            
            # Copy new model
            import shutil
            shutil.copytree(coreml_model, ios_model_path)
            
            print(f"✅ Model copied to: {ios_model_path}")
            
            # Instructions
            print("\n" + "=" * 60)
            print("🎉 Conversion Complete!")
            print("=" * 60)
            print("\n📋 Next Steps:")
            print("1. Open Xcode project")
            print("2. The model should be automatically updated")
            print("3. Clean build folder (Cmd+Shift+K)")
            print("4. Build project (Cmd+B)")
            print("5. Run on device/simulator (Cmd+R)")
            print("\n💡 If model doesn't appear in Xcode:")
            print("   - Delete old model from project navigator")
            print("   - Drag new model from Finder into project")
            print("   - Ensure 'Target Membership' is checked")
            print("\n🔍 Model Details:")
            print(f"   Location: {ios_model_path}")
            print(f"   Classes: 5 (calcium_oxalate, squamous_cells, triple_phosphate, uric_acid, yeast)")
            print(f"   Input Size: 640x640")
            print(f"   Format: Core ML (.mlpackage)")
            
            return True
        else:
            print(f"⚠️  Warning: Could not find exported model at {coreml_model}")
            return False
            
    except Exception as e:
        print(f"\n❌ Export error: {e}")
        print("\nTroubleshooting:")
        print("1. Ensure you have the latest ultralytics:")
        print("   pip install --upgrade ultralytics")
        print("2. Check if coremltools is installed:")
        print("   pip install coremltools")
        return False


if __name__ == '__main__':
    import argparse
    
    parser = argparse.ArgumentParser(description='Convert YOLOv8 to Core ML')
    parser.add_argument('--model', type=str, help='Path to YOLOv8 model (.pt file)')
    parser.add_argument('--output', type=str, help='Output directory for Core ML model')
    
    args = parser.parse_args()
    
    print("=" * 60)
    print("🔬 YOLOv8 to Core ML Converter")
    print("=" * 60)
    print()
    
    success = convert_to_coreml(args.model, args.output)
    sys.exit(0 if success else 1)
