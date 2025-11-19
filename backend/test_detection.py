#!/usr/bin/env python3
"""
Quick test to check ML detection status
"""

import sys
import os

print("🔍 Checking ML Detection Setup")
print("=" * 50)
print()

# Check if ML libraries are available
print("📚 Checking ML Libraries:")
print()

ml_available = {}

# Check PyTorch
try:
    import torch
    print(f"  ✅ PyTorch: {torch.__version__}")
    ml_available['torch'] = True
except ImportError:
    print("  ❌ PyTorch: Not installed")
    ml_available['torch'] = False

# Check Pillow
try:
    import PIL
    print(f"  ✅ Pillow: {PIL.__version__}")
    ml_available['pillow'] = True
except ImportError:
    print("  ❌ Pillow: Not installed")
    ml_available['pillow'] = False

# Check NumPy
try:
    import numpy
    print(f"  ✅ NumPy: {numpy.__version__}")
    ml_available['numpy'] = True
except ImportError:
    print("  ❌ NumPy: Not installed")
    ml_available['numpy'] = False

# Check Ultralytics
try:
    from ultralytics import YOLO
    print(f"  ✅ Ultralytics (YOLOv8): Available")
    ml_available['ultralytics'] = True
except ImportError:
    print("  ❌ Ultralytics: Not installed")
    ml_available['ultralytics'] = False

print()
print("-" * 50)
print()

# Check ml_detector.py
if os.path.exists('ml_detector.py'):
    print("✅ ml_detector.py: Found")
    
    # Try to import it
    try:
        from ml_detector import detect_objects, check_ml_libraries
        print("✅ ml_detector.py: Can be imported")
        
        # Check status
        print()
        print("🔧 ML Detector Status:")
        check_ml_libraries()
        
    except Exception as e:
        print(f"⚠️  ml_detector.py: Import error - {e}")
else:
    print("❌ ml_detector.py: Not found")

print()
print("-" * 50)
print()

# Summary
if all(ml_available.values()):
    print("🎉 All ML libraries installed! Detection will use YOLOv8.")
elif ml_available.get('pillow') and ml_available.get('numpy'):
    print("⚠️  Basic libraries installed. Detection will use heuristic mode.")
    print("   Install full ML: pip install ultralytics torch")
else:
    print("❌ ML libraries not installed. Detection will use basic heuristic.")
    print()
    print("📦 To install ML libraries:")
    print("   ./setup_ml.sh")
    print()
    print("   Or manually:")
    print("   pip install pillow numpy ultralytics torch")

print()
print("🧪 To test detection:")
print("   1. Start backend: ./run.sh")
print("   2. Check status: curl http://localhost:5000/api/detect/status")
print()
