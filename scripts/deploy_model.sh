#!/bin/bash
# Deploy trained model to backend

set -e

echo "🚀 Deploying Model to Backend"
echo "======================================"

# Paths
BACKEND_DIR="/Users/sail/Desktop/UroSmart/backend"
MODELS_DIR="$BACKEND_DIR/models"
RUNS_DIR="/Users/sail/Desktop/UroSmart/runs"

# Create models directory
mkdir -p "$MODELS_DIR"

# Find the latest trained model
if [ -d "$RUNS_DIR/urine_detection/weights" ]; then
    BEST_MODEL="$RUNS_DIR/urine_detection/weights/best.pt"
    LAST_MODEL="$RUNS_DIR/urine_detection/weights/last.pt"
    
    if [ -f "$BEST_MODEL" ]; then
        echo "✅ Found best model: $BEST_MODEL"
        cp "$BEST_MODEL" "$MODELS_DIR/best.pt"
        echo "✅ Deployed to: $MODELS_DIR/best.pt"
    elif [ -f "$LAST_MODEL" ]; then
        echo "⚠️  Best model not found, using last checkpoint"
        cp "$LAST_MODEL" "$MODELS_DIR/best.pt"
        echo "✅ Deployed to: $MODELS_DIR/best.pt"
    else
        echo "❌ No trained model found!"
        echo "   Train a model first with:"
        echo "   python scripts/training/train_yolo_backend.py"
        exit 1
    fi
else
    echo "❌ No training runs found!"
    echo "   Train a model first with:"
    echo "   python scripts/training/train_yolo_backend.py"
    exit 1
fi

# Check model file
MODEL_SIZE=$(du -h "$MODELS_DIR/best.pt" | cut -f1)
echo ""
echo "📊 Model Info:"
echo "  Location: $MODELS_DIR/best.pt"
echo "  Size: $MODEL_SIZE"

# Test if backend can load it
echo ""
echo "🔍 Testing model loading..."
cd "$BACKEND_DIR"

if [ -d ".venv311" ]; then
    source .venv311/bin/activate
elif [ -d "venv" ]; then
    source venv/bin/activate
else
    echo "⚠️  Virtual environment not found"
fi

python -c "
try:
    from ultralytics import YOLO
    model = YOLO('$MODELS_DIR/best.pt')
    print('✅ Model loads successfully!')
    print(f'   Classes: {model.names}')
except Exception as e:
    print(f'❌ Error loading model: {e}')
    exit(1)
"

echo ""
echo "🎉 Deployment complete!"
echo ""
echo "🚀 Start backend with:"
echo "   cd $BACKEND_DIR"
echo "   source .venv311/bin/activate"
echo "   python app.py"
echo ""
echo "🧪 Test detection with:"
echo "   python test_detection.py"
