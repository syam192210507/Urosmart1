#!/usr/bin/env python3
"""
Convert Create ML dataset to YOLO format for backend training
"""

import os
import json
import shutil
from pathlib import Path
from PIL import Image

def convert_createml_to_yolo(createml_path, output_path):
    """
    Convert Create ML annotations to YOLO format
    
    Create ML format: JSON with bounding boxes
    YOLO format: .txt files with normalized coordinates
    """
    
    print("🔄 Converting Create ML dataset to YOLO format...")
    
    # Class mapping
    class_names = ['yeast', 'triple_phosphate', 'calcium_oxalate', 'squamous_cells']
    class_to_id = {name: idx for idx, name in enumerate(class_names)}
    
    # Create output directories
    output_path = Path(output_path)
    for split in ['train', 'val', 'test']:
        (output_path / 'images' / split).mkdir(parents=True, exist_ok=True)
        (output_path / 'labels' / split).mkdir(parents=True, exist_ok=True)
    
    # Process each split
    for split in ['train', 'valid', 'test']:
        createml_split = Path(createml_path) / split
        if not createml_split.exists():
            print(f"⚠️  Split '{split}' not found, skipping...")
            continue
        
        # Map 'valid' to 'val' for YOLO
        yolo_split = 'val' if split == 'valid' else split
        
        print(f"\n📁 Processing {split} split...")
        
        # Find annotation file
        annotation_file = createml_split / 'annotations.json'
        if not annotation_file.exists():
            print(f"⚠️  No annotations.json found in {split}, skipping...")
            continue
        
        # Load annotations
        with open(annotation_file, 'r') as f:
            annotations = json.load(f)
        
        image_count = 0
        annotation_count = 0
        
        # Process each image
        for item in annotations:
            image_filename = item.get('image', item.get('imagefilename', ''))
            if not image_filename:
                continue
            
            image_path = createml_split / image_filename
            if not image_path.exists():
                print(f"⚠️  Image not found: {image_filename}")
                continue
            
            # Copy image
            output_image_path = output_path / 'images' / yolo_split / image_filename
            shutil.copy2(image_path, output_image_path)
            
            # Get image dimensions
            try:
                img = Image.open(image_path)
                img_width, img_height = img.size
            except Exception as e:
                print(f"❌ Error reading image {image_filename}: {e}")
                continue
            
            # Convert annotations to YOLO format
            yolo_annotations = []
            
            annotations_list = item.get('annotations', [])
            for ann in annotations_list:
                label = ann.get('label', '').lower().strip()
                
                # Normalize label names
                if 'calcium' in label or 'oxalate' in label:
                    label = 'calcium_oxalate'
                elif 'squamous' in label or 'cell' in label:
                    label = 'squamous_cells'
                elif 'triple' in label or 'phosphate' in label:
                    label = 'triple_phosphate'
                elif 'yeast' in label:
                    label = 'yeast'
                
                if label not in class_to_id:
                    print(f"⚠️  Unknown label: {label}")
                    continue
                
                class_id = class_to_id[label]
                
                # Get bounding box coordinates
                coords = ann.get('coordinates', {})
                x = coords.get('x', 0)
                y = coords.get('y', 0)
                width = coords.get('width', 0)
                height = coords.get('height', 0)
                
                # Convert to YOLO format (normalized center coordinates)
                x_center = (x + width / 2) / img_width
                y_center = (y + height / 2) / img_height
                norm_width = width / img_width
                norm_height = height / img_height
                
                # Ensure values are in [0, 1]
                x_center = max(0, min(1, x_center))
                y_center = max(0, min(1, y_center))
                norm_width = max(0, min(1, norm_width))
                norm_height = max(0, min(1, norm_height))
                
                yolo_annotations.append(f"{class_id} {x_center:.6f} {y_center:.6f} {norm_width:.6f} {norm_height:.6f}")
                annotation_count += 1
            
            # Write YOLO annotation file
            label_filename = Path(image_filename).stem + '.txt'
            label_path = output_path / 'labels' / yolo_split / label_filename
            
            with open(label_path, 'w') as f:
                f.write('\n'.join(yolo_annotations))
            
            image_count += 1
        
        print(f"✅ Processed {image_count} images with {annotation_count} annotations")
    
    # Create data.yaml file
    yaml_content = f"""# UroSmart Dataset Configuration
path: {output_path.absolute()}
train: images/train
val: images/val
test: images/test

# Classes
nc: {len(class_names)}
names: {class_names}
"""
    
    yaml_path = output_path / 'data.yaml'
    with open(yaml_path, 'w') as f:
        f.write(yaml_content)
    
    print(f"\n✅ Conversion complete!")
    print(f"📁 Output directory: {output_path}")
    print(f"📄 Config file: {yaml_path}")
    print(f"\n🚀 Ready to train with: python scripts/training/train_yolo.py")


if __name__ == '__main__':
    import sys
    
    # Default paths
    createml_path = "/Users/sail/Desktop/UroSmart/uri.mlproj"
    output_path = "/Users/sail/Desktop/UroSmart/dataset_yolo"
    
    # Allow command-line override
    if len(sys.argv) > 1:
        createml_path = sys.argv[1]
    if len(sys.argv) > 2:
        output_path = sys.argv[2]
    
    print("🔄 Create ML to YOLO Converter")
    print("=" * 50)
    print(f"📂 Input:  {createml_path}")
    print(f"📂 Output: {output_path}")
    print("=" * 50)
    
    if not os.path.exists(createml_path):
        print(f"❌ Error: Input path not found: {createml_path}")
        print("\nUsage:")
        print(f"  python {sys.argv[0]} <createml_path> [output_path]")
        print("\nExample:")
        print(f"  python {sys.argv[0]} /path/to/dataset.mlproj /path/to/output")
        sys.exit(1)
    
    convert_createml_to_yolo(createml_path, output_path)
