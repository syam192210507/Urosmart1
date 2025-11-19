#!/bin/bash
# Setup Script for UroSmart on a New Mac

echo "🚀 Setting up UroSmart on this Mac..."
echo ""

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

# Check Python 3
if ! command -v python3 &> /dev/null; then
    echo "❌ Python 3 is not installed. Please install Python 3 first."
    exit 1
fi

echo "✅ Python 3 found: $(python3 --version)"
echo ""

# Setup Backend
echo "📦 Setting up backend..."
cd backend

# Create virtual environment
if [ ! -d "venv" ]; then
    echo "   Creating virtual environment..."
    python3 -m venv venv
fi

# Activate and install dependencies
echo "   Installing backend dependencies..."
source venv/bin/activate
pip install --upgrade pip --quiet
pip install -r requirements.txt --quiet

# Install ML dependencies
echo "   Installing ML dependencies (this may take a few minutes)..."
pip install ultralytics torch torchvision pillow numpy --quiet

# Verify model exists
if [ ! -f "models/best.pt" ]; then
    echo "   ⚠️  WARNING: models/best.pt not found!"
    echo "   Detection will not work until model is added."
else
    echo "   ✅ YOLO model found: models/best.pt"
fi

# Create necessary directories
mkdir -p instance
mkdir -p uploads/images
mkdir -p uploads/reports
mkdir -p federated_models

cd ..

# Setup iOS App
echo ""
echo "📱 Setting up iOS app..."
echo "   Open UroSmart.xcodeproj in Xcode"
echo "   Make sure best.mlpackage is included in target membership"
echo ""

# Verify Core ML model
if [ -f "UroSmart/ml_training/best.mlpackage/Manifest.json" ]; then
    echo "   ✅ Core ML model found: UroSmart/ml_training/best.mlpackage"
else
    echo "   ⚠️  WARNING: Core ML model not found!"
    echo "   App will use backend model only."
fi

echo ""
echo "✅ Setup complete!"
echo ""
echo "📋 To start the backend:"
echo "   cd backend"
echo "   source venv/bin/activate"
echo "   python3 app.py"
echo ""
echo "📋 To run iOS app:"
echo "   open UroSmart.xcodeproj"
echo "   Press Cmd + R in Xcode"
echo ""

