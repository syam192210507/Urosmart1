#!/bin/bash

# Quick Start Script for Training UroSmart Model
# This script sets up everything and starts training

echo "🚀 UroSmart Model Training - Quick Start"
echo "========================================"

# Check Python version
python_version=$(python3 --version 2>&1 | awk '{print $2}')
echo "✓ Python version: $python_version"

# Create virtual environment
echo ""
echo "📦 Creating virtual environment..."
python3 -m venv venv
source venv/bin/activate

# Install dependencies
echo ""
echo "📥 Installing dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

# Prepare dataset structure
echo ""
echo "📁 Creating dataset structure..."
python3 prepare_dataset.py

# Check if dataset exists
if [ ! -d "dataset/train/images" ] || [ -z "$(ls -A dataset/train/images)" ]; then
    echo ""
    echo "⚠️  Dataset not found!"
    echo ""
    echo "Please add your dataset:"
    echo "1. Place training images in: dataset/train/images/"
    echo "2. Place training labels in: dataset/train/labels/"
    echo "3. Place validation images in: dataset/valid/images/"
    echo "4. Place validation labels in: dataset/valid/labels/"
    echo ""
    echo "Label format (one line per object):"
    echo "class_id x_center y_center width height"
    echo ""
    echo "Class IDs:"
    echo "  0 = yeast"
    echo "  1 = triple_phosphate"
    echo "  2 = calcium_oxalate"
    echo "  3 = squamous_cells"
    echo ""
    echo "After adding your dataset, run:"
    echo "  source venv/bin/activate"
    echo "  python3 train_yolo.py"
    exit 1
fi

# Count images
train_count=$(ls dataset/train/images/*.{jpg,jpeg,png} 2>/dev/null | wc -l)
valid_count=$(ls dataset/valid/images/*.{jpg,jpeg,png} 2>/dev/null | wc -l)

echo ""
echo "📊 Dataset summary:"
echo "  Training images: $train_count"
echo "  Validation images: $valid_count"

if [ "$train_count" -lt 100 ]; then
    echo ""
    echo "⚠️  Warning: Small dataset detected ($train_count images)"
    echo "Recommended: 500+ images for good accuracy"
    echo ""
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Start training
echo ""
echo "🎯 Starting training..."
echo "This may take 1-3 hours depending on your hardware."
echo ""
python3 train_yolo.py

# Check if training succeeded
if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Training completed successfully!"
    echo ""
    echo "📦 Your Core ML model is ready:"
    echo "  Location: runs/detect/urine_microscopy/weights/best.mlpackage"
    echo ""
    echo "📋 Next steps:"
    echo "  1. Rename to: UrineMicroscopyDetector.mlmodel"
    echo "  2. Drag into Xcode project"
    echo "  3. Check 'Target Membership' for UroSmart"
    echo "  4. Build and run the app!"
    echo ""
else
    echo ""
    echo "❌ Training failed. Check the error messages above."
    echo "Common issues:"
    echo "  - GPU memory: Reduce BATCH_SIZE in train_yolo.py"
    echo "  - Missing labels: Check dataset/train/labels/"
    echo "  - Wrong format: Verify YOLO label format"
    echo ""
fi
