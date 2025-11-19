"""
Dataset Preparation Script
Converts various annotation formats to YOLO format
"""

import os
import json
import shutil
from pathlib import Path
import yaml

def create_yolo_structure(output_dir="dataset"):
    """Create YOLO dataset folder structure"""
    
    dirs = [
        f"{output_dir}/train/images",
        f"{output_dir}/train/labels",
        f"{output_dir}/valid/images",
        f"{output_dir}/valid/labels",
        f"{output_dir}/test/images",
        f"{output_dir}/test/labels",
    ]
    
    for dir_path in dirs:
        os.makedirs(dir_path, exist_ok=True)
    
    print(f"✅ Created YOLO dataset structure in '{output_dir}/'")

def create_data_yaml(output_dir="dataset", class_names=None):
    """Create data.yaml configuration file"""
    
    if class_names is None:
        class_names = [
            "yeast",
            "triple_phosphate",
            "calcium_oxalate",
            "squamous_cells"
        ]
    
    data_yaml = {
        "path": os.path.abspath(output_dir),
        "train": "train/images",
        "val": "valid/images",
        "test": "test/images",
        "nc": len(class_names),
        "names": class_names
    }
    
    yaml_path = f"{output_dir}/data.yaml"
    with open(yaml_path, 'w') as f:
        yaml.dump(data_yaml, f, default_flow_style=False)
    
    print(f"✅ Created data.yaml with {len(class_names)} classes")
    print(f"Classes: {', '.join(class_names)}")

def convert_coco_to_yolo(coco_json_path, images_dir, output_dir="dataset", split="train"):
    """Convert COCO format annotations to YOLO format"""
    
    print(f"\n📦 Converting COCO annotations to YOLO format ({split})...")
    
    with open(coco_json_path, 'r') as f:
        coco_data = json.load(f)
    
    # Create category mapping
    categories = {cat['id']: cat['name'] for cat in coco_data['categories']}
    category_to_id = {name: idx for idx, name in enumerate(categories.values())}
    
    # Process each image
    images_dict = {img['id']: img for img in coco_data['images']}
    
    for annotation in coco_data['annotations']:
        image_id = annotation['image_id']
        image_info = images_dict[image_id]
        
        # Get image dimensions
        img_width = image_info['width']
        img_height = image_info['height']
        
        # Get bounding box [x, y, width, height]
        bbox = annotation['bbox']
        
        # Convert to YOLO format [class_id, x_center, y_center, width, height] (normalized)
        x_center = (bbox[0] + bbox[2] / 2) / img_width
        y_center = (bbox[1] + bbox[3] / 2) / img_height
        width = bbox[2] / img_width
        height = bbox[3] / img_height
        
        # Get class ID
        category_name = categories[annotation['category_id']]
        class_id = category_to_id[category_name]
        
        # Write YOLO annotation
        image_filename = image_info['file_name']
        label_filename = os.path.splitext(image_filename)[0] + '.txt'
        label_path = f"{output_dir}/{split}/labels/{label_filename}"
        
        with open(label_path, 'a') as f:
            f.write(f"{class_id} {x_center:.6f} {y_center:.6f} {width:.6f} {height:.6f}\n")
        
        # Copy image
        src_image = os.path.join(images_dir, image_filename)
        dst_image = f"{output_dir}/{split}/images/{image_filename}"
        if os.path.exists(src_image):
            shutil.copy2(src_image, dst_image)
    
    print(f"✅ Converted {len(coco_data['annotations'])} annotations")

def split_dataset(images_dir, labels_dir, output_dir="dataset", train_ratio=0.8, val_ratio=0.1):
    """Split dataset into train/val/test sets"""
    
    import random
    
    print(f"\n✂️ Splitting dataset (train: {train_ratio}, val: {val_ratio}, test: {1-train_ratio-val_ratio})...")
    
    # Get all image files
    image_files = [f for f in os.listdir(images_dir) if f.endswith(('.jpg', '.jpeg', '.png'))]
    random.shuffle(image_files)
    
    # Calculate split indices
    total = len(image_files)
    train_end = int(total * train_ratio)
    val_end = train_end + int(total * val_ratio)
    
    splits = {
        'train': image_files[:train_end],
        'valid': image_files[train_end:val_end],
        'test': image_files[val_end:]
    }
    
    # Copy files to respective folders
    for split_name, files in splits.items():
        for img_file in files:
            # Copy image
            src_img = os.path.join(images_dir, img_file)
            dst_img = f"{output_dir}/{split_name}/images/{img_file}"
            shutil.copy2(src_img, dst_img)
            
            # Copy label
            label_file = os.path.splitext(img_file)[0] + '.txt'
            src_label = os.path.join(labels_dir, label_file)
            dst_label = f"{output_dir}/{split_name}/labels/{label_file}"
            if os.path.exists(src_label):
                shutil.copy2(src_label, dst_label)
        
        print(f"  {split_name}: {len(files)} images")
    
    print("✅ Dataset split completed!")

def validate_yolo_dataset(dataset_dir="dataset"):
    """Validate YOLO dataset"""
    
    print(f"\n🔍 Validating YOLO dataset in '{dataset_dir}'...")
    
    issues = []
    
    for split in ['train', 'valid']:
        images_dir = f"{dataset_dir}/{split}/images"
        labels_dir = f"{dataset_dir}/{split}/labels"
        
        if not os.path.exists(images_dir):
            issues.append(f"Missing {images_dir}")
            continue
        
        images = set(os.path.splitext(f)[0] for f in os.listdir(images_dir) if f.endswith(('.jpg', '.jpeg', '.png')))
        labels = set(os.path.splitext(f)[0] for f in os.listdir(labels_dir) if f.endswith('.txt'))
        
        missing_labels = images - labels
        extra_labels = labels - images
        
        if missing_labels:
            issues.append(f"{split}: {len(missing_labels)} images without labels")
        if extra_labels:
            issues.append(f"{split}: {len(extra_labels)} labels without images")
        
        print(f"  {split}: {len(images)} images, {len(labels)} labels")
    
    if issues:
        print("\n⚠️ Issues found:")
        for issue in issues:
            print(f"  - {issue}")
        return False
    else:
        print("\n✅ Dataset validation passed!")
        return True

# Example usage
if __name__ == "__main__":
    print("🔧 Dataset Preparation Tool")
    print("=" * 50)
    
    # Step 1: Create structure
    create_yolo_structure()
    
    # Step 2: Create data.yaml
    create_data_yaml()
    
    print("\n📋 Next steps:")
    print("1. Place your images in dataset/train/images/ and dataset/valid/images/")
    print("2. Place corresponding labels in dataset/train/labels/ and dataset/valid/labels/")
    print("3. Run validate_yolo_dataset() to check")
    print("4. Run train_yolo.py to train the model")
    print("\nLabel format (YOLO): class_id x_center y_center width height (normalized 0-1)")
