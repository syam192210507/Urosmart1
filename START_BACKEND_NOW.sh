#!/bin/bash
# Quick script to start the backend with YOLO model

cd "$(dirname "$0")/backend"

echo "🚀 Starting UroSmart Backend with YOLO Model..."
echo ""

# Check if venv exists, create if not
if [ ! -d "venv" ]; then
    echo "📦 Creating virtual environment..."
    python3 -m venv venv
fi

# Activate venv
source venv/bin/activate

# Install dependencies if needed
if ! python3 -c "import flask" 2>/dev/null; then
    echo "📥 Installing dependencies..."
    pip install -q -r requirements.txt
fi

# Check if YOLO model exists
if [ ! -f "models/best.pt" ]; then
    echo "⚠️  WARNING: models/best.pt not found!"
    echo "   Detection will use heuristic fallback."
    echo ""
else
    echo "✅ YOLO model found: models/best.pt"
    echo ""
fi

# Start the server
echo "🌐 Backend will be available at: http://localhost:5000"
echo "📚 API docs: http://localhost:5000/api/health"
echo ""
echo "Press Ctrl+C to stop the server"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

python3 app.py

