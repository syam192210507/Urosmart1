#!/usr/bin/env python3
"""
Augment minority classes in Create ML dataset to balance class distribution
This will create augmented copies of images with fewer samples
"""

import json
import shutil
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter
import random
from collections import Counter

# Target samples per class (adjust based on your needs)
TARGET_SAMPLES_PER_CLASS = 300

# Classes that need augmentation (will be calculated automatically)
MINORITY_THRESHOLD = 200  # Classes with fewer than this will be augmented

def augment_image(image_path, output_path, augmentation_type):
    """Apply augmentation to an image"""
    img = Image.open(image_path)
    
    if augmentation_type == 'flip_horizontal':
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    
    elif augmentation_type == 'flip_vertical':
        img = img.transpose(Image.FLIP_TOP_BOTTOM)
    
    elif augmentation_type == 'rotate_90':
        img = img.rotate(90, expand=True)
    
    elif augmentation_type == 'rotate_270':
        img = img.rotate(270, expand=True)
    
    elif augmentation_type == 'brightness_up':
        enhancer = ImageEnhance.Brightness(img)
        img = enhancer.enhance(1.3)
    
    elif augmentation_type == 'brightness_down':
        enhancer = ImageEnhance.Brightness(img)
        img = enhancer.enhance(0.7)
    
    elif augmentation_type == 'contrast_up':
        enhancer = ImageEnhance.Contrast(img)
        img = enhancer.enhance(1.3)
    
    elif augmentation_type == 'contrast_down':
        enhancer = ImageEnhance.Contrast(img)
        img = enhancer.enhance(0.7)
    
    elif augmentation_type == 'blur':
        img = img.filter(ImageFilter.GaussianBlur(radius=1))
    
    elif augmentation_type == 'sharpen':
        img = img.filter(ImageFilter.SHARPEN)
    
    img.save(output_path)
    return img.size

def adjust_bbox_for_augmentation(bbox, img_width, img_height, augmentation_type):
    """Adjust bounding box coordinates based on augmentation type"""
    x = bbox['x']
    y = bbox['y']
    width = bbox['width']
    height = bbox['height']
    
    if augmentation_type == 'flip_horizontal':
        # Flip x coordinate
        x = img_width - x - width
    
    elif augmentation_type == 'flip_vertical':
        # Flip y coordinate
        y = img_height - y - height
    
    elif augmentation_type == 'rotate_90':
        # Rotate 90 degrees clockwise
        new_x = img_height - y - height
        new_y = x
        new_width = height
        new_height = width
        return {'x': new_x, 'y': new_y, 'width': new_width, 'height': new_height}
    
    elif augmentation_type == 'rotate_270':
        # Rotate 270 degrees clockwise (90 counter-clockwise)
        new_x = y
        new_y = img_width - x - width
        new_width = height
        new_height = width
        return {'x': new_x, 'y': new_y, 'width': new_width, 'height': new_height}
    
    # For brightness, contrast, blur, sharpen - no bbox adjustment needed
    return {'x': x, 'y': y, 'width': width, 'height': height}

def augment_dataset(dataset_path, split='train'):
    """Augment minority classes in the dataset"""
    
    dataset_path = Path(dataset_path)
    split_dir = dataset_path / split
    annotation_file = split_dir / '_annotations.createml.json'
    
    if not annotation_file.exists():
        print(f"❌ Annotation file not found: {annotation_file}")
        return
    
    print(f"\n{'='*70}")
    print(f"🔄 AUGMENTING {split.upper()} SET")
    print(f"{'='*70}\n")
    
    # Load annotations
    with open(annotation_file, 'r') as f:
        data = json.load(f)
    
    # Count samples per class
    class_images = {}  # class -> list of image indices
    for idx, item in enumerate(data):
        for ann in item.get('annotations', []):
            label = ann['label']
            if label not in class_images:
                class_images[label] = []
            if idx not in class_images[label]:
                class_images[label].append(idx)
    
    # Show current distribution
    print("📊 Current class distribution:")
    for label, images in sorted(class_images.items(), key=lambda x: len(x[1])):
        print(f"  • {label:25s}: {len(images):4d} images")
    
    print(f"\n🎯 Target: {TARGET_SAMPLES_PER_CLASS} images per class\n")
    
    # Identify classes that need augmentation
    classes_to_augment = {
        label: images 
        for label, images in class_images.items() 
        if len(images) < MINORITY_THRESHOLD
    }
    
    if not classes_to_augment:
        print("✅ No classes need augmentation!")
        return
    
    print(f"🔧 Classes to augment: {list(classes_to_augment.keys())}\n")
    
    # Augmentation types
    augmentation_types = [
        'flip_horizontal',
        'flip_vertical',
        'brightness_up',
        'brightness_down',
        'contrast_up',
        'contrast_down',
        'blur',
        'sharpen',
        'rotate_90',
        'rotate_270',
    ]
    
    # Create backup
    backup_file = str(annotation_file) + '.before_augmentation'
    shutil.copy2(annotation_file, backup_file)
    print(f"💾 Backup saved: {backup_file}\n")
    
    new_annotations = []
    augmentation_count = 0
    
    # Process each class that needs augmentation
    for label, image_indices in classes_to_augment.items():
        current_count = len(image_indices)
        needed = TARGET_SAMPLES_PER_CLASS - current_count
        
        print(f"🔄 Augmenting '{label}': need {needed} more samples")
        
        # Calculate how many augmentations per image
        augmentations_per_image = (needed // current_count) + 1
        
        for img_idx in image_indices:
            item = data[img_idx]
            image_filename = item['image']
            image_path = split_dir / image_filename
            
            if not image_path.exists():
                print(f"  ⚠️  Image not found: {image_path}")
                continue
            
            # Get original image dimensions
            with Image.open(image_path) as img:
                img_width, img_height = img.size
            
            # Create augmented versions
            for aug_num in range(augmentations_per_image):
                if augmentation_count >= needed:
                    break
                
                # Choose random augmentation
                aug_type = random.choice(augmentation_types)
                
                # Create new filename
                name_parts = image_filename.rsplit('.', 1)
                new_filename = f"{name_parts[0]}_aug_{label}_{aug_num}_{aug_type}.{name_parts[1]}"
                new_image_path = split_dir / new_filename
                
                # Augment image
                try:
                    new_size = augment_image(image_path, new_image_path, aug_type)
                    
                    # Adjust image dimensions for rotation
                    if aug_type in ['rotate_90', 'rotate_270']:
                        new_img_width, new_img_height = new_size
                    else:
                        new_img_width, new_img_height = img_width, img_height
                    
                    # Create new annotation entry
                    new_item = {
                        'image': new_filename,
                        'annotations': []
                    }
                    
                    # Adjust bounding boxes for this class only
                    for ann in item.get('annotations', []):
                        if ann['label'] == label:
                            new_coords = adjust_bbox_for_augmentation(
                                ann['coordinates'],
                                img_width,
                                img_height,
                                aug_type
                            )
                            
                            new_item['annotations'].append({
                                'label': ann['label'],
                                'coordinates': new_coords
                            })
                    
                    new_annotations.append(new_item)
                    augmentation_count += 1
                    
                except Exception as e:
                    print(f"  ⚠️  Error augmenting {image_filename}: {e}")
                    continue
            
            if augmentation_count >= needed:
                break
        
        print(f"  ✅ Created {augmentation_count} augmented samples for '{label}'")
        augmentation_count = 0
    
    # Add new annotations to dataset
    data.extend(new_annotations)
    
    # Save updated annotations
    with open(annotation_file, 'w') as f:
        json.dump(data, f, indent=2)
    
    # Show new distribution
    print(f"\n{'='*70}")
    print("📊 NEW CLASS DISTRIBUTION:")
    print(f"{'='*70}\n")
    
    new_class_counts = Counter()
    for item in data:
        for ann in item.get('annotations', []):
            new_class_counts[ann['label']] += 1
    
    for label, count in new_class_counts.most_common():
        print(f"  • {label:25s}: {count:4d} annotations")
    
    print(f"\n✅ Augmentation complete!")
    print(f"📁 Total images now: {len(data)}")
    print(f"🔄 New augmented images: {len(new_annotations)}")

def main():
    """Main augmentation workflow"""
    dataset_path = Path("/Users/sail/Downloads/app.v2i.createml (1)")
    
    if not dataset_path.exists():
        print(f"❌ Dataset not found: {dataset_path}")
        return
    
    print("=" * 70)
    print("🎨 CREATE ML DATASET AUGMENTATION")
    print("=" * 70)
    print()
    print(f"Target samples per class: {TARGET_SAMPLES_PER_CLASS}")
    print(f"Augmenting classes with < {MINORITY_THRESHOLD} samples")
    print()
    
    # Augment training set (most important)
    augment_dataset(dataset_path, 'train')
    
    # Optionally augment validation set
    print("\n" + "="*70)
    response = input("Augment validation set too? (y/n): ").lower()
    if response == 'y':
        augment_dataset(dataset_path, 'valid')
    
    print("\n" + "="*70)
    print("✅ AUGMENTATION COMPLETE!")
    print("="*70)
    print()
    print("📋 Next steps:")
    print("1. Open Create ML")
    print("2. Create a NEW project (don't reuse the old one)")
    print("3. Add the augmented dataset")
    print("4. Train from scratch")
    print()
    print("⚠️  IMPORTANT: You MUST train from scratch!")
    print("   The old model learned from imbalanced data.")

if __name__ == "__main__":
    try:
        from PIL import Image, ImageEnhance, ImageFilter
    except ImportError:
        print("❌ Pillow library not found!")
        print("📦 Installing Pillow...")
        import subprocess
        subprocess.check_call(['pip3', 'install', 'Pillow'])
        print("✅ Pillow installed! Please run the script again.")
        exit(0)
    
    main()
