#!/bin/bash

# UroSmart Model Training Setup and Execution Script
# This script sets up the environment and starts training

set -e  # Exit on error

echo "🔬 UroSmart Model Training Setup"
echo "=================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo -e "${YELLOW}Creating virtual environment...${NC}"
    python3 -m venv venv
fi

# Activate virtual environment
echo -e "${BLUE}Activating virtual environment...${NC}"
source venv/bin/activate

# Upgrade pip
echo -e "${BLUE}Upgrading pip...${NC}"
pip install --upgrade pip

# Install dependencies
echo -e "${BLUE}Installing dependencies...${NC}"
echo ""
echo "This will install:"
echo "  • ultralytics (YOLOv8)"
echo "  • torch (PyTorch)"
echo "  • torchvision"
echo "  • coremltools (for iOS export)"
echo ""

pip install ultralytics coremltools

# Verify installation
echo ""
echo -e "${GREEN}✅ Dependencies installed!${NC}"
echo ""

# Show system info
echo -e "${BLUE}System Information:${NC}"
python3 -c "
import torch
import platform
print(f'  Python: {platform.python_version()}')
print(f'  PyTorch: {torch.__version__}')
print(f'  MPS Available: {torch.backends.mps.is_available()}')
print(f'  MPS Built: {torch.backends.mps.is_built()}')
"

echo ""
echo -e "${YELLOW}Ready to start training!${NC}"
echo ""
echo "Options:"
echo "  1. Start training now (recommended)"
echo "  2. Exit and train manually later"
echo ""
read -p "Enter choice (1 or 2): " choice

if [ "$choice" = "1" ]; then
    echo ""
    echo -e "${GREEN}🚀 Starting model training...${NC}"
    echo ""
    echo "⏱️  Estimated time: 1-3 hours (depending on your Mac)"
    echo "💡 You can monitor progress in the terminal"
    echo ""
    sleep 2
    
    # Run training script
    python3 train_new_model.py
    
elif [ "$choice" = "2" ]; then
    echo ""
    echo -e "${BLUE}To train later, run:${NC}"
    echo "  source venv/bin/activate"
    echo "  python3 train_new_model.py"
    echo ""
else
    echo -e "${RED}Invalid choice. Exiting.${NC}"
    exit 1
fi
