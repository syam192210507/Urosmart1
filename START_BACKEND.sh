#!/bin/bash
# Simple script to start the backend server

cd "$(dirname "$0")/backend"

echo "🚀 Starting UroSmart Backend Server..."
echo ""

# Check if venv exists, create if not
if [ ! -d "venv" ]; then
    echo "📦 Creating virtual environment (first time setup)..."
    python3 -m venv venv
    echo "✅ Virtual environment created"
    echo ""
fi

# Activate venv
echo "🔧 Activating virtual environment..."
source venv/bin/activate

# Install dependencies if needed
echo "📥 Checking dependencies..."
if ! python3 -c "import flask" 2>/dev/null; then
    echo "   Installing Flask and dependencies (this may take 2-3 minutes)..."
    pip install --upgrade pip --quiet
    pip install -r requirements.txt --quiet
    echo "   ✅ Flask installed"
fi

if ! python3 -c "from ultralytics import YOLO" 2>/dev/null; then
    echo "   Installing ML libraries (this may take 3-5 minutes)..."
    pip install ultralytics torch torchvision pillow numpy --quiet
    echo "   ✅ ML libraries installed"
fi

# Check model
echo ""
if [ -f "models/best.pt" ]; then
    MODEL_SIZE=$(ls -lh models/best.pt | awk '{print $5}')
    echo "✅ YOLO model found: models/best.pt ($MODEL_SIZE)"
else
    echo "⚠️  WARNING: models/best.pt not found!"
    echo "   Detection will not work without the model."
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🌐 Starting server on http://localhost:5000"
echo "📚 API Health: http://localhost:5000/api/health"
echo "🔬 Detection: http://localhost:5000/api/detect"
echo ""
echo "⚠️  Keep this window open while using the app!"
echo "Press Ctrl+C to stop the server"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

python3 app.py

