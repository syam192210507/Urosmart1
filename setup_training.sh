#!/bin/bash

# UroSmart Training Setup Script
# This script prepares your environment for model training

set -e

echo "================================"
echo "🚀 UroSmart Training Setup"
echo "================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check Python version
echo -e "\n${YELLOW}Checking Python version...${NC}"
python_version=$(python3 --version 2>&1 | awk '{print $2}')
echo "Python version: $python_version"

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo -e "\n${YELLOW}Creating virtual environment...${NC}"
    python3 -m venv venv
    echo -e "${GREEN}✓ Virtual environment created${NC}"
else
    echo -e "${GREEN}✓ Virtual environment already exists${NC}"
fi

# Activate virtual environment
echo -e "\n${YELLOW}Activating virtual environment...${NC}"
source venv/bin/activate
echo -e "${GREEN}✓ Virtual environment activated${NC}"

# Upgrade pip
echo -e "\n${YELLOW}Upgrading pip...${NC}"
pip install --upgrade pip setuptools wheel > /dev/null 2>&1
echo -e "${GREEN}✓ pip upgraded${NC}"

# Install required packages
echo -e "\n${YELLOW}Installing required packages...${NC}"
pip install -q \
    ultralytics \
    torch \
    torchvision \
    numpy \
    pillow \
    opencv-python \
    matplotlib \
    pyyaml \
    requests \
    coremltools

echo -e "${GREEN}✓ All packages installed${NC}"

# Check dataset
echo -e "\n${YELLOW}Checking dataset...${NC}"

if [ -d "dataset_yolo/train/images" ] && [ -d "dataset_yolo/valid/images" ]; then
    train_count=$(ls dataset_yolo/train/images 2>/dev/null | wc -l)
    valid_count=$(ls dataset_yolo/valid/images 2>/dev/null | wc -l)
    
    if [ "$train_count" -gt 0 ] && [ "$valid_count" -gt 0 ]; then
        echo -e "${GREEN}✓ Dataset found${NC}"
        echo "  Training images: $train_count"
        echo "  Validation images: $valid_count"
    else
        echo -e "${RED}✗ Dataset directories are empty${NC}"
        echo "  Please download the dataset from:"
        echo "  https://universe.roboflow.com/doctor-app/app-iaxyc/dataset/9"
        echo ""
        echo "  Extract to: dataset_yolo/"
    fi
else
    echo -e "${RED}✗ Dataset not found${NC}"
    echo "  Please download the dataset from:"
    echo "  https://universe.roboflow.com/doctor-app/app-iaxyc/dataset/9"
    echo ""
    echo "  Extract to: dataset_yolo/"
fi

# Verify data.yaml
if [ -f "dataset_yolo/data.yaml" ]; then
    echo -e "${GREEN}✓ data.yaml found${NC}"
else
    echo -e "${RED}✗ data.yaml not found${NC}"
fi

# Create necessary directories
echo -e "\n${YELLOW}Creating directories...${NC}"
mkdir -p runs/detect
mkdir -p backend/uploads/images
mkdir -p backend/uploads/reports
echo -e "${GREEN}✓ Directories created${NC}"

# Summary
echo -e "\n${GREEN}================================${NC}"
echo -e "${GREEN}✓ Setup Complete!${NC}"
echo -e "${GREEN}================================${NC}"

echo -e "\n${YELLOW}Next steps:${NC}"
echo "1. Download dataset from:"
echo "   https://universe.roboflow.com/doctor-app/app-iaxyc/dataset/9"
echo ""
echo "2. Extract to: dataset_yolo/"
echo ""
echo "3. Run training:"
echo "   python train_new_model.py"
echo ""
echo "4. Monitor training:"
echo "   tensorboard --logdir runs/detect"
echo ""
echo "5. For more details, see: TRAINING_GUIDE.md"
echo ""

# Check if dataset is ready
if [ -d "dataset_yolo/train/images" ] && [ "$(ls dataset_yolo/train/images 2>/dev/null | wc -l)" -gt 0 ]; then
    echo -e "${GREEN}Dataset is ready! You can start training now.${NC}"
    echo ""
    echo "Run: python train_new_model.py"
else
    echo -e "${YELLOW}⚠️  Dataset not ready. Please download it first.${NC}"
fi

echo ""
