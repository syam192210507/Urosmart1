# UroSmart Python Scripts

This directory contains all Python scripts for dataset management and model training.

## Directory Structure

```
scripts/
├── dataset_tools/          # Dataset preparation and analysis tools
│   ├── fix_labels.py      # Fix Create ML annotation labels
│   ├── augment_dataset.py # Augment minority classes
│   └── diagnose_dataset.py # Diagnose dataset issues
└── training/              # Model training scripts
    ├── prepare_dataset.py # Convert annotations to YOLO format
    ├── train_yolo.py      # Train YOLOv8 model
    ├── requirements.txt   # Python dependencies
    ├── quick_start.sh     # Quick start script
    └── TRAINING_GUIDE.md  # Detailed training guide
```

## Dataset Tools

### 1. Fix Labels (`dataset_tools/fix_labels.py`)
Fixes Create ML annotation labels to match app expectations.

**Usage:**
```bash
python scripts/dataset_tools/fix_labels.py
```

**What it does:**
- Corrects label names (e.g., "calcium oxalatecrystal" → "calcium_oxalate")
- Creates backups before modifying
- Ensures consistency across train/test/valid sets

### 2. Augment Dataset (`dataset_tools/augment_dataset.py`)
Augments minority classes to balance class distribution.

**Usage:**
```bash
python scripts/dataset_tools/augment_dataset.py
```

**Features:**
- Automatic class imbalance detection
- Multiple augmentation techniques (flip, rotate, brightness, contrast, blur, sharpen)
- Adjusts bounding boxes for transformations
- Configurable target samples per class

### 3. Diagnose Dataset (`dataset_tools/diagnose_dataset.py`)
Analyzes dataset for potential issues affecting model accuracy.

**Usage:**
```bash
python scripts/dataset_tools/diagnose_dataset.py
```

**Checks:**
- Class distribution and imbalance
- Missing annotations
- Bounding box sizes
- Label consistency across splits
- Cross-split validation

## Training Scripts

### 1. Prepare Dataset (`training/prepare_dataset.py`)
Converts various annotation formats to YOLO format.

**Usage:**
```bash
python scripts/training/prepare_dataset.py
```

**Features:**
- Creates YOLO dataset structure
- Converts COCO to YOLO format
- Splits dataset into train/val/test
- Generates data.yaml configuration
- Validates dataset structure

### 2. Train YOLO (`training/train_yolo.py`)
Trains YOLOv8 model for urine microscopy object detection.

**Usage:**
```bash
python scripts/training/train_yolo.py
```

**Features:**
- YOLOv8 training with custom configuration
- Automatic augmentation
- Core ML export for iOS
- GPU/CPU support
- Early stopping

**Configuration:**
- Model size: yolov8n (nano), yolov8s (small), yolov8m (medium)
- Epochs: 100 (adjustable)
- Image size: 640x640
- Batch size: 16 (adjust based on GPU memory)

## Quick Start

### For Create ML Users:

1. **Fix labels:**
   ```bash
   python scripts/dataset_tools/fix_labels.py
   ```

2. **Diagnose issues:**
   ```bash
   python scripts/dataset_tools/diagnose_dataset.py
   ```

3. **Augment if needed:**
   ```bash
   python scripts/dataset_tools/augment_dataset.py
   ```

### For YOLO Training:

1. **Install dependencies:**
   ```bash
   pip install -r scripts/training/requirements.txt
   ```

2. **Prepare dataset:**
   ```bash
   python scripts/training/prepare_dataset.py
   ```

3. **Train model:**
   ```bash
   python scripts/training/train_yolo.py
   ```

4. **Export to Core ML:**
   - Model automatically exports to Core ML format
   - Rename `.mlpackage` to `UrineMicroscopyDetector.mlmodel`
   - Drag into Xcode project

## Requirements

### Dataset Tools:
- Python 3.7+
- Pillow (for augmentation)

### Training:
- Python 3.8+
- ultralytics (YOLOv8)
- PyTorch
- See `training/requirements.txt` for full list

## Expected Classes

All scripts expect these four classes:
- `yeast`
- `triple_phosphate`
- `calcium_oxalate`
- `squamous_cells`

## Notes

- Always backup your dataset before running modification scripts
- Scripts create automatic backups when modifying files
- For best results, use augmentation before training
- Validate dataset structure before training
- GPU recommended for training (but not required)

## Troubleshooting

**Low accuracy (< 20%):**
1. Run `diagnose_dataset.py` to identify issues
2. Fix labels with `fix_labels.py`
3. Balance classes with `augment_dataset.py`
4. Ensure sufficient training data (100+ images per class)
5. Train from scratch with corrected data

**Import errors:**
```bash
pip install -r scripts/training/requirements.txt
```

**Dataset path issues:**
- Update paths in scripts to match your dataset location
- Default: `/Users/sail/Downloads/app.v2i.createml (1)`
