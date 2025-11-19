#!/usr/bin/env python3
"""
Check UroSmart Training Setup Status
Verifies all components are ready for training
"""

import os
import sys
from pathlib import Path
from importlib.util import find_spec

def check_python():
    """Check Python version"""
    version = f"{sys.version_info.major}.{sys.version_info.minor}.{sys.version_info.micro}"
    print(f"\n📌 Python Version: {version}")
    if sys.version_info >= (3, 8):
        print("   ✅ Python 3.8+ detected")
        return True
    else:
        print("   ❌ Python 3.8+ required")
        return False

def check_venv():
    """Check if virtual environment is active"""
    in_venv = hasattr(sys, 'real_prefix') or (hasattr(sys, 'base_prefix') and sys.base_prefix != sys.prefix)
    print(f"\n📌 Virtual Environment")
    if in_venv:
        print(f"   ✅ Active: {sys.prefix}")
        return True
    else:
        print("   ⚠️  Not active")
        print("   Run: source venv/bin/activate")
        return False

def check_package(package_name, import_name=None):
    """Check if a package is installed"""
    import_name = import_name or package_name
    spec = find_spec(import_name)
    
    if spec is not None:
        try:
            module = __import__(import_name)
            version = getattr(module, '__version__', 'unknown')
            print(f"   ✅ {package_name}: {version}")
            return True
        except:
            print(f"   ✅ {package_name}: installed")
            return True
    else:
        print(f"   ❌ {package_name}: NOT installed")
        return False

def check_dependencies():
    """Check all required packages"""
    print(f"\n📌 Dependencies")
    packages = [
        ('ultralytics', 'ultralytics'),
        ('torch', 'torch'),
        ('torchvision', 'torchvision'),
        ('numpy', 'numpy'),
        ('PIL', 'PIL'),
        ('cv2', 'cv2'),
        ('matplotlib', 'matplotlib'),
        ('yaml', 'yaml'),
        ('requests', 'requests'),
        ('coremltools', 'coremltools'),
    ]
    
    all_ok = True
    for package, import_name in packages:
        if not check_package(package, import_name):
            all_ok = False
    
    return all_ok

def check_dataset():
    """Check dataset structure"""
    print(f"\n📌 Dataset")
    
    dataset_path = Path("dataset_yolo")
    
    # Check directories
    required_dirs = [
        dataset_path / "train" / "images",
        dataset_path / "train" / "labels",
        dataset_path / "valid" / "images",
        dataset_path / "valid" / "labels",
    ]
    
    all_exist = True
    for dir_path in required_dirs:
        if dir_path.exists():
            print(f"   ✅ {dir_path}")
        else:
            print(f"   ❌ {dir_path} (missing)")
            all_exist = False
    
    # Count images
    if all_exist:
        train_images = list((dataset_path / "train" / "images").glob("*.jpg")) + \
                       list((dataset_path / "train" / "images").glob("*.png"))
        valid_images = list((dataset_path / "valid" / "images").glob("*.jpg")) + \
                       list((dataset_path / "valid" / "images").glob("*.png"))
        
        print(f"\n   📊 Dataset Statistics:")
        print(f"      Training images: {len(train_images)}")
        print(f"      Validation images: {len(valid_images)}")
        
        if len(train_images) > 0 and len(valid_images) > 0:
            print(f"   ✅ Dataset ready for training")
            return True
        else:
            print(f"   ❌ Dataset is empty")
            return False
    else:
        print(f"   ⚠️  Dataset directories not found")
        print(f"      Download from: https://universe.roboflow.com/doctor-app/app-iaxyc/dataset/9")
        return False

def check_data_yaml():
    """Check data.yaml configuration"""
    print(f"\n📌 Configuration")
    
    data_yaml = Path("dataset_yolo/data.yaml")
    if data_yaml.exists():
        print(f"   ✅ data.yaml found")
        with open(data_yaml, 'r') as f:
            content = f.read()
            if 'nc: 5' in content and 'yeast' in content:
                print(f"   ✅ Configuration valid (5 classes)")
                return True
            else:
                print(f"   ⚠️  Configuration may be incomplete")
                return False
    else:
        print(f"   ❌ data.yaml not found")
        return False

def check_directories():
    """Check output directories"""
    print(f"\n📌 Output Directories")
    
    dirs = [
        "runs/detect",
        "backend/uploads/images",
        "backend/uploads/reports",
    ]
    
    all_ok = True
    for dir_path in dirs:
        path = Path(dir_path)
        if path.exists():
            print(f"   ✅ {dir_path}")
        else:
            print(f"   ⚠️  {dir_path} (will be created)")
            try:
                path.mkdir(parents=True, exist_ok=True)
                print(f"      ✅ Created")
            except:
                print(f"      ❌ Failed to create")
                all_ok = False
    
    return all_ok

def check_scripts():
    """Check training scripts"""
    print(f"\n📌 Training Scripts")
    
    scripts = [
        "quick_train.py",
        "train_new_model.py",
        "train_federated.py",
        "setup_training.sh",
    ]
    
    all_ok = True
    for script in scripts:
        if Path(script).exists():
            print(f"   ✅ {script}")
        else:
            print(f"   ❌ {script} (missing)")
            all_ok = False
    
    return all_ok

def print_summary(results):
    """Print summary and recommendations"""
    print(f"\n{'='*70}")
    print(f"📊 TRAINING SETUP STATUS")
    print(f"{'='*70}")
    
    total = len(results)
    passed = sum(results.values())
    
    print(f"\n✅ Passed: {passed}/{total}")
    
    if passed == total:
        print(f"\n🎉 All checks passed! You're ready to train!")
        print(f"\nNext steps:")
        print(f"1. Download dataset from:")
        print(f"   https://universe.roboflow.com/doctor-app/app-iaxyc/dataset/9")
        print(f"\n2. Extract to: dataset_yolo/")
        print(f"\n3. Run training:")
        print(f"   python quick_train.py")
        return 0
    else:
        print(f"\n⚠️  Some checks failed. Please fix the issues above.")
        print(f"\nCommon fixes:")
        print(f"• Activate venv: source venv/bin/activate")
        print(f"• Install deps: pip install ultralytics torch torchvision")
        print(f"• Download dataset: See check results above")
        return 1

def main():
    print(f"\n{'='*70}")
    print(f"🔍 UroSmart Training Setup Check")
    print(f"{'='*70}")
    
    results = {}
    
    # Run all checks
    results['Python'] = check_python()
    results['Virtual Env'] = check_venv()
    results['Dependencies'] = check_dependencies()
    results['Dataset'] = check_dataset()
    results['Configuration'] = check_data_yaml()
    results['Directories'] = check_directories()
    results['Scripts'] = check_scripts()
    
    # Print summary
    return print_summary(results)

if __name__ == "__main__":
    sys.exit(main())
