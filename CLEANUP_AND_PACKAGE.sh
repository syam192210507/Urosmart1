#!/bin/bash
# Cleanup and Package UroSmart for Transfer to Another Mac

echo "🧹 Cleaning up UroSmart project..."
echo ""

# Remove virtual environments (will be recreated on new Mac)
echo "📦 Removing virtual environments (this will save ~3GB)..."
rm -rf venv/ 2>/dev/null
rm -rf backend/venv/ 2>/dev/null
rm -rf dataset_yolo/__pycache__/ 2>/dev/null
rm -rf scripts/__pycache__/ 2>/dev/null

# Remove Python cache
echo "🗑️  Removing Python cache files..."
find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null
find . -type f -name "*.pyc" -delete 2>/dev/null
find . -type f -name "*.pyo" -delete 2>/dev/null

# Remove training artifacts (keep only the trained model)
echo "📊 Cleaning training artifacts..."
rm -rf runs/
rm -f training_output.log
rm -f training_pid.txt
rm -f TRAINING_STATUS_NOW.txt
rm -f STOP_TRAINING_NOW.txt

# Remove old documentation files (keep only essential)
echo "📚 Cleaning documentation..."
KEEP_DOCS=(
    "README.md"
    "BACKEND_EXPLAINED.md"
    "MODEL_CONNECTION_GUIDE.md"
    "ESSENTIAL_FILES.md"
    "TRANSFER_CHECKLIST.md"
)

# Remove all .md files in root except the ones to keep
for file in *.md; do
    if [[ -f "$file" ]] && [[ ! " ${KEEP_DOCS[@]} " =~ " ${file} " ]]; then
        rm -f "$file"
        echo "   Removed: $file"
    fi
done

# Remove temporary scripts
echo "🔧 Cleaning temporary scripts..."
rm -f check_training_status.py
rm -f check_training.sh
rm -f quick_train.py
rm -f resume_training.py
rm -f train_federated.py
rm -f train_new_model.py
rm -f fix_your_labels.py
rm -f watch_training.sh
rm -f setup_and_train.sh
rm -f setup_training.sh
rm -f test_integration.sh
rm -f MONITORING_COMMANDS.sh

# Remove old model files (keep only the trained one)
echo "🤖 Cleaning old model files..."
rm -f yolov8n.pt

# Remove Xcode user data
echo "📱 Cleaning Xcode user data..."
rm -rf UroSmart.xcodeproj/xcuserdata/
rm -rf UroSmart.xcodeproj/project.xcworkspace/xcuserdata/

# Remove macOS system files
echo "🍎 Cleaning macOS system files..."
find . -name ".DS_Store" -delete 2>/dev/null
find . -name "._*" -delete 2>/dev/null

# Remove backend instance data (database will be recreated)
echo "💾 Cleaning backend instance data..."
rm -rf backend/instance/urosmart.db
rm -rf backend/uploads/images/*
rm -rf backend/uploads/reports/*

# Keep federated models directory but clean old versions
echo "🧠 Cleaning federated models..."
rm -f backend/federated_models/global_model_v*.json
# Keep global_model_latest.json

# Remove old Models directory if it exists (we use ml_training/)
rm -rf Models/

# Remove federated_learning_implementation (duplicate)
rm -rf federated_learning_implementation/

echo ""
echo "✅ Cleanup complete!"
echo ""
echo "📦 Project is now ready to transfer to another Mac"
echo "   Total size should be much smaller now"
echo ""
echo "📋 Next steps:"
echo "   1. Copy the entire UroSmart folder to new Mac"
echo "   2. Run: ./SETUP_NEW_MAC.sh on the new Mac"
echo ""

