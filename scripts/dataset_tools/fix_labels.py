#!/usr/bin/env python3
"""
Fix Create ML annotation labels to match app expectations
Run this script to correct label names in your dataset
"""

import json
import os
import shutil
from pathlib import Path

# Label mapping: old_name -> new_name
LABEL_MAPPING = {
    "calcium oxalatecrystal": "calcium_oxalate",
    "calcium oxalate crystal": "calcium_oxalate",
    "triple phosphate crystal": "triple_phosphate",
    "triple phosphatecrystal": "triple_phosphate",
    "squamous cell": "squamous_cells",
    "squamous cells": "squamous_cells",
    "yeast": "yeast"  # Already correct
}

def fix_annotation_file(json_path):
    """Fix labels in a single annotation JSON file"""
    print(f"Processing: {json_path}")
    
    with open(json_path, 'r') as f:
        data = json.load(f)
    
    changes_made = 0
    
    # Process each image's annotations
    for item in data:
        if 'annotations' in item:
            for annotation in item['annotations']:
                old_label = annotation['label']
                
                # Find matching label (case-insensitive)
                new_label = None
                for old, new in LABEL_MAPPING.items():
                    if old_label.lower() == old.lower():
                        new_label = new
                        break
                
                if new_label and old_label != new_label:
                    print(f"  Changed: '{old_label}' → '{new_label}'")
                    annotation['label'] = new_label
                    changes_made += 1
    
    # Save fixed annotations
    if changes_made > 0:
        # Backup original
        backup_path = str(json_path) + '.backup'
        shutil.copy2(json_path, backup_path)
        print(f"  ✓ Backup saved: {backup_path}")
        
        # Write fixed version
        with open(json_path, 'w') as f:
            json.dump(data, f, indent=2)
        print(f"  ✓ Fixed {changes_made} labels")
    else:
        print(f"  ✓ No changes needed")
    
    return changes_made

def main():
    """Fix all annotation files in the dataset"""
    dataset_path = Path("/Users/sail/Downloads/app.v2i.createml (1)")
    
    if not dataset_path.exists():
        print(f"❌ Dataset not found: {dataset_path}")
        return
    
    print("=" * 60)
    print("FIXING CREATE ML ANNOTATION LABELS")
    print("=" * 60)
    print()
    
    total_changes = 0
    
    # Fix train, test, and valid annotations
    for split in ['train', 'test', 'valid']:
        annotation_file = dataset_path / split / '_annotations.createml.json'
        
        if annotation_file.exists():
            print(f"\n📁 {split.upper()} SET")
            print("-" * 60)
            changes = fix_annotation_file(annotation_file)
            total_changes += changes
        else:
            print(f"⚠️  {split} annotations not found")
    
    print()
    print("=" * 60)
    print(f"✅ COMPLETE: Fixed {total_changes} total labels")
    print("=" * 60)
    print()
    print("Next steps:")
    print("1. Open Create ML project")
    print("2. Remove old data sources")
    print("3. Re-add the fixed dataset folders")
    print("4. Train again")
    print()
    print("Expected labels now:")
    print("  - yeast")
    print("  - triple_phosphate")
    print("  - calcium_oxalate")
    print("  - squamous_cells")

if __name__ == "__main__":
    main()
