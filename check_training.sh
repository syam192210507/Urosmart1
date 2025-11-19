#!/bin/bash

# Training Status Checker for UroSmart Model

echo "🔬 UroSmart Model Training Status"
echo "=================================="
echo ""

# Check if training is running
PID=$(cat training_pid.txt 2>/dev/null)
if [ -n "$PID" ] && ps -p $PID > /dev/null 2>&1; then
    echo "✅ Training is RUNNING (PID: $PID)"
    echo ""
    
    # Show latest progress
    echo "📊 Latest Progress:"
    echo "-------------------"
    tail -30 training_output.log | grep -E "Epoch|mAP|precision|recall|loss|Downloading|Starting|completed" || tail -30 training_output.log
    
    echo ""
    echo "📁 Output directory:"
    if [ -d "runs/detect/urosmart_model" ]; then
        echo "   runs/detect/urosmart_model/"
        ls -lh runs/detect/urosmart_model/weights/ 2>/dev/null | grep -E "best|last" || echo "   (weights not yet saved)"
    else
        echo "   (not created yet - still initializing)"
    fi
    
else
    echo "⚠️  Training is NOT running"
    echo ""
    
    # Check if completed
    if grep -q "Training completed" training_output.log 2>/dev/null; then
        echo "✅ Training COMPLETED!"
        echo ""
        echo "📁 Model location:"
        ls -lh runs/detect/urosmart_model/weights/ 2>/dev/null
    elif grep -q "Error\|Failed\|Exception" training_output.log 2>/dev/null; then
        echo "❌ Training FAILED - check logs:"
        echo ""
        tail -50 training_output.log | grep -A 5 -B 5 "Error\|Failed\|Exception"
    else
        echo "ℹ️  Training may not have started yet"
    fi
fi

echo ""
echo "💡 Commands:"
echo "   Watch live: tail -f training_output.log"
echo "   Full log:   cat training_output.log"
echo "   Stop:       kill $PID"
