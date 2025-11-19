#!/bin/bash

# Live Training Monitor for Terminal
# Run this in a terminal to watch training in real-time

cd /Users/sail/Desktop/UroSmart

clear

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║        🚀 UroSmart Training - Live Terminal Monitor 🚀        ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📊 Watching training metrics (updates every 5 seconds)..."
echo "Press Ctrl+C to stop"
echo ""

# Function to format and display metrics
show_metrics() {
    clear
    
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║        🚀 UroSmart Training - Live Terminal Monitor 🚀        ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    
    # Get current time
    current_time=$(date "+%Y-%m-%d %H:%M:%S")
    echo "⏰ Current Time: $current_time"
    echo ""
    
    # Check if results.csv exists
    if [ ! -f "runs/detect/urosmart_model3/results.csv" ]; then
        echo "❌ Results file not found. Training may not have started yet."
        return
    fi
    
    # Count epochs
    epoch_count=$(tail -1 runs/detect/urosmart_model3/results.csv | cut -d',' -f1)
    
    echo "📊 LATEST EPOCH RESULTS"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    
    # Parse and display metrics
    latest_line=$(tail -1 runs/detect/urosmart_model3/results.csv)
    
    epoch=$(echo "$latest_line" | cut -d',' -f1)
    time=$(echo "$latest_line" | cut -d',' -f2)
    box_loss=$(echo "$latest_line" | cut -d',' -f3)
    cls_loss=$(echo "$latest_line" | cut -d',' -f4)
    dfl_loss=$(echo "$latest_line" | cut -d',' -f5)
    precision=$(echo "$latest_line" | cut -d',' -f6)
    recall=$(echo "$latest_line" | cut -d',' -f7)
    mAP50=$(echo "$latest_line" | cut -d',' -f8)
    mAP50_95=$(echo "$latest_line" | cut -d',' -f9)
    val_box=$(echo "$latest_line" | cut -d',' -f10)
    val_cls=$(echo "$latest_line" | cut -d',' -f11)
    val_dfl=$(echo "$latest_line" | cut -d',' -f12)
    
    echo "Epoch: $epoch/150"
    echo "Time: ${time}s"
    echo ""
    
    echo "📈 TRAINING LOSS (Lower is Better)"
    echo "├─ box_loss: $box_loss"
    echo "├─ cls_loss: $cls_loss"
    echo "└─ dfl_loss: $dfl_loss"
    echo ""
    
    echo "✅ VALIDATION METRICS (Higher is Better)"
    echo "├─ Precision: $precision"
    echo "├─ Recall: $recall"
    echo "├─ mAP50: $mAP50"
    echo "└─ mAP50-95: $mAP50_95"
    echo ""
    
    echo "📉 VALIDATION LOSS (Lower is Better)"
    echo "├─ val/box_loss: $val_box"
    echo "├─ val/cls_loss: $val_cls"
    echo "└─ val/dfl_loss: $val_dfl"
    echo ""
    
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    
    # Check training status
    if pgrep -f "python train_new_model.py" > /dev/null; then
        echo "🟢 Training Status: RUNNING"
    else
        echo "🟡 Training Status: NOT DETECTED (may have completed)"
    fi
    
    echo ""
    echo "🔄 Refreshing in 5 seconds... (Press Ctrl+C to stop)"
    echo ""
}

# Main loop
while true; do
    show_metrics
    sleep 5
done
