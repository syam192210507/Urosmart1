#!/usr/bin/env python3
"""
Fix label inconsistencies in your Create ML dataset
Specifically for your dataset: app.v5i.createml
"""

import json
from pathlib import Path
import shutil

def fix_labels(dataset_path):
    """Fix label inconsistencies"""
    
    dataset_path = Path(dataset_path)
    
    # Label mappings to fix
    label_fixes = {
        'calcium_oxalatecrystal': 'calcium_oxalate',
        'squamous_cell': 'squamous_cells',
        # Keep these as-is
        'yeast': 'yeast',
        'triple_phosphate': 'triple_phosphate'
    }
    
    print("🔧 Fixing labels in your dataset...")
    print(f"Dataset: {dataset_path}\n")
    
    for split in ['train', 'test', 'valid']:
        annotation_file = dataset_path / split / '_annotations.createml.json'
        
        if not annotation_file.exists():
            print(f"⚠️  Skipping {split} - file not found")
            continue
        
        # Backup original file
        backup_file = annotation_file.with_suffix('.json.backup')
        if not backup_file.exists():
            shutil.copy(annotation_file, backup_file)
            print(f"✅ Backed up {split} annotations")
        
        # Load annotations
        with open(annotation_file, 'r') as f:
            data = json.load(f)
        
        # Fix labels
        changes_made = 0
        for item in data:
            for ann in item.get('annotations', []):
                old_label = ann.get('label', '')
                if old_label in label_fixes:
                    new_label = label_fixes[old_label]
                    if old_label != new_label:
                        ann['label'] = new_label
                        changes_made += 1
        
        # Save fixed annotations
        with open(annotation_file, 'w') as f:
            json.dump(data, f, indent=2)
        
        print(f"✅ Fixed {split}: {changes_made} labels updated")
    
    print("\n" + "="*70)
    print("✅ LABELS FIXED!")
    print("="*70)
    print("\nLabel changes made:")
    print("  • calcium_oxalatecrystal → calcium_oxalate")
    print("  • squamous_cell → squamous_cells")
    print("\nBackup files created (*.backup) in case you need to revert")
    print("\n⚠️  IMPORTANT: You MUST retrain your model now!")
    print("   The old model learned the wrong labels.")

if __name__ == "__main__":
    dataset_path = "/Users/sail/Downloads/app.v5i.createml"
    fix_labels(dataset_path)
