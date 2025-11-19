#!/usr/bin/env python3
"""
Diagnose Create ML dataset issues that may cause low accuracy
"""

import json
from pathlib import Path
from collections import Counter, defaultdict

def analyze_dataset(dataset_path):
    """Analyze Create ML dataset for potential issues"""
    
    dataset_path = Path(dataset_path)
    
    if not dataset_path.exists():
        print(f"❌ Dataset not found: {dataset_path}")
        return
    
    print("=" * 70)
    print("CREATE ML DATASET DIAGNOSTIC REPORT")
    print("=" * 70)
    print()
    
    issues_found = []
    
    for split in ['train', 'test', 'valid']:
        print(f"\n{'='*70}")
        print(f"📊 {split.upper()} SET ANALYSIS")
        print(f"{'='*70}\n")
        
        annotation_file = dataset_path / split / '_annotations.createml.json'
        images_dir = dataset_path / split
        
        if not annotation_file.exists():
            print(f"⚠️  Annotation file not found: {annotation_file}")
            issues_found.append(f"Missing {split} annotations")
            continue
        
        # Load annotations
        with open(annotation_file, 'r') as f:
            data = json.load(f)
        
        # Statistics
        total_images = len(data)
        total_annotations = 0
        label_counts = Counter()
        images_without_annotations = 0
        annotation_sizes = []
        unique_labels = set()
        
        for item in data:
            annotations = item.get('annotations', [])
            
            if not annotations:
                images_without_annotations += 1
            
            total_annotations += len(annotations)
            
            for ann in annotations:
                label = ann.get('label', 'UNKNOWN')
                unique_labels.add(label)
                label_counts[label] += 1
                
                # Check bounding box size
                coords = ann.get('coordinates', {})
                width = coords.get('width', 0)
                height = coords.get('height', 0)
                area = width * height
                annotation_sizes.append(area)
        
        # Print statistics
        print(f"📁 Total Images: {total_images}")
        print(f"🏷️  Total Annotations: {total_annotations}")
        print(f"📊 Avg Annotations per Image: {total_annotations/total_images if total_images > 0 else 0:.2f}")
        print(f"⚠️  Images without annotations: {images_without_annotations}")
        
        if images_without_annotations > 0:
            issues_found.append(f"{split}: {images_without_annotations} images without annotations")
        
        print(f"\n🏷️  CLASS DISTRIBUTION:")
        print("-" * 70)
        for label, count in label_counts.most_common():
            percentage = (count / total_annotations * 100) if total_annotations > 0 else 0
            print(f"  • {label:25s}: {count:4d} ({percentage:5.1f}%)")
        
        # Check for class imbalance
        if label_counts:
            max_count = max(label_counts.values())
            min_count = min(label_counts.values())
            imbalance_ratio = max_count / min_count if min_count > 0 else float('inf')
            
            print(f"\n⚖️  Class Imbalance Ratio: {imbalance_ratio:.2f}:1")
            if imbalance_ratio > 10:
                issues_found.append(f"{split}: Severe class imbalance ({imbalance_ratio:.1f}:1)")
                print("  ⚠️  WARNING: Severe class imbalance detected!")
        
        # Check annotation sizes
        if annotation_sizes:
            avg_size = sum(annotation_sizes) / len(annotation_sizes)
            min_size = min(annotation_sizes)
            max_size = max(annotation_sizes)
            
            print(f"\n📏 BOUNDING BOX SIZES:")
            print("-" * 70)
            print(f"  • Average area: {avg_size:.0f}")
            print(f"  • Min area: {min_size:.0f}")
            print(f"  • Max area: {max_size:.0f}")
            
            # Check for very small annotations
            tiny_annotations = sum(1 for size in annotation_sizes if size < 100)
            if tiny_annotations > 0:
                percentage = (tiny_annotations / len(annotation_sizes) * 100)
                print(f"  ⚠️  Tiny annotations (<100px²): {tiny_annotations} ({percentage:.1f}%)")
                if percentage > 20:
                    issues_found.append(f"{split}: {percentage:.1f}% annotations are very small")
        
        # Check for label consistency
        print(f"\n🔍 UNIQUE LABELS FOUND: {len(unique_labels)}")
        for label in sorted(unique_labels):
            print(f"  • {label}")
    
    # Cross-split analysis
    print(f"\n{'='*70}")
    print("🔄 CROSS-SPLIT ANALYSIS")
    print(f"{'='*70}\n")
    
    # Check if labels are consistent across splits
    all_labels = defaultdict(set)
    for split in ['train', 'test', 'valid']:
        annotation_file = dataset_path / split / '_annotations.createml.json'
        if annotation_file.exists():
            with open(annotation_file, 'r') as f:
                data = json.load(f)
            for item in data:
                for ann in item.get('annotations', []):
                    all_labels[split].add(ann.get('label', 'UNKNOWN'))
    
    if all_labels:
        train_labels = all_labels.get('train', set())
        test_labels = all_labels.get('test', set())
        valid_labels = all_labels.get('valid', set())
        
        # Labels only in test but not in train
        test_only = test_labels - train_labels
        if test_only:
            print(f"⚠️  Labels in TEST but not in TRAIN: {test_only}")
            issues_found.append(f"Test set has labels not seen in training: {test_only}")
        
        # Labels only in valid but not in train
        valid_only = valid_labels - train_labels
        if valid_only:
            print(f"⚠️  Labels in VALID but not in TRAIN: {valid_only}")
            issues_found.append(f"Validation set has labels not seen in training: {valid_only}")
        
        if not test_only and not valid_only:
            print("✅ All test/valid labels are present in training set")
    
    # Summary
    print(f"\n{'='*70}")
    print("📋 ISSUES SUMMARY")
    print(f"{'='*70}\n")
    
    if issues_found:
        print(f"⚠️  Found {len(issues_found)} potential issues:\n")
        for i, issue in enumerate(issues_found, 1):
            print(f"{i}. {issue}")
    else:
        print("✅ No major issues detected!")
    
    # Recommendations
    print(f"\n{'='*70}")
    print("💡 RECOMMENDATIONS FOR 11% ACCURACY")
    print(f"{'='*70}\n")
    
    print("1. **Check Label Consistency**")
    print("   - Ensure all labels match exactly (case-sensitive)")
    print("   - Run fix_labels.py if you haven't already")
    print()
    print("2. **Verify Annotations Quality**")
    print("   - Open a few images in Create ML and verify bounding boxes")
    print("   - Ensure boxes tightly fit the objects")
    print()
    print("3. **Increase Training Data**")
    print("   - 11% accuracy often indicates insufficient training data")
    print("   - Aim for at least 100+ images per class")
    print()
    print("4. **Balance Your Classes**")
    print("   - If one class has 10x more samples, model may be biased")
    print("   - Consider augmentation or collecting more data")
    print()
    print("5. **Create ML Settings**")
    print("   - Try increasing max iterations (e.g., 10000+)")
    print("   - Ensure you're using 'Object Detection' not 'Classification'")
    print("   - Check that augmentation is enabled")
    print()
    print("6. **Start Fresh**")
    print("   - If labels were wrong during training, you MUST retrain")
    print("   - Create ML learns from the data it was given")

if __name__ == "__main__":
    import sys
    
    if len(sys.argv) > 1:
        dataset_path = sys.argv[1]
    else:
        # Default path - UPDATE THIS to your dataset location
        dataset_path = "/Users/sail/Downloads/app.v5i.createml"
        print(f"⚠️  Using default path: {dataset_path}")
        print(f"   To use a different path: python diagnose_dataset.py /path/to/dataset\n")
    
    analyze_dataset(dataset_path)
