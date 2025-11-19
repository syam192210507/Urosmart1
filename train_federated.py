#!/usr/bin/env python3
"""
Federated Learning Training Script for UroSmart
Converts labeled image data into training samples and uploads to federated server
"""

import os
import json
import requests
import numpy as np
from pathlib import Path
from PIL import Image
import base64
from datetime import datetime
import uuid
import argparse

# Configuration
FEDERATED_SERVER_URL = "http://localhost:5001/api/federated"
TRAIN_DATA_PATH = "/Users/sail/Downloads/app.v2i.createml (1)/train"
VALID_DATA_PATH = "/Users/sail/Downloads/app.v2i.createml (1)/valid"
TEST_DATA_PATH = "/Users/sail/Downloads/app.v2i.createml (1)/test"
YOLO_TRAIN_PATH = "/Users/sail/Downloads/app.v9i.yolov8/train"

# Class mapping (YOLO format uses class IDs)
CLASS_NAMES = {
    'yeast': 0,
    'squamous_cells': 1,
    'triple_phosphate': 2,
    'calcium_oxalate': 3
}

# Reverse mapping for YOLO class IDs
CLASS_ID_TO_NAME = {v: k for k, v in CLASS_NAMES.items()}

class FederatedTrainer:
    def __init__(self, server_url=FEDERATED_SERVER_URL, device_id=None):
        self.server_url = server_url
        self.device_id = device_id or str(uuid.uuid4())
        self.current_version = 0
        self.samples_processed = 0
        self.fetch_current_version()
        
    def fetch_current_version(self):
        """Fetch current model version from server"""
        try:
            response = requests.get(f"{self.server_url}/stats", timeout=5)
            if response.status_code == 200:
                data = response.json()
                self.current_version = data.get('current_version', 0)
                print(f"✅ Connected to server. Current model version: {self.current_version}")
            else:
                print(f"⚠️  Could not fetch version: {response.status_code}")
        except Exception as e:
            print(f"❌ Error connecting to server: {e}")
            print(f"   Make sure server is running at {self.server_url}")
            raise
    
    def extract_class_from_filename(self, filename):
        """Extract class label from filename"""
        filename_lower = filename.lower()
        
        for class_name in CLASS_NAMES.keys():
            if class_name in filename_lower:
                return class_name
        
        return None
    
    def process_yolo_dataset(self, yolo_path, max_samples=None):
        """Process YOLO format dataset (images + txt labels)"""
        samples = []
        images_path = os.path.join(yolo_path, 'images')
        labels_path = os.path.join(yolo_path, 'labels')
        
        if not os.path.exists(images_path) or not os.path.exists(labels_path):
            print(f"❌ YOLO dataset not found at {yolo_path}")
            return samples
        
        image_files = sorted([f for f in os.listdir(images_path) if f.lower().endswith(('.jpg', '.jpeg', '.png'))])
        
        if max_samples:
            image_files = image_files[:max_samples]
        
        print(f"\n📁 Processing YOLO dataset with {len(image_files)} images from {yolo_path}...")
        
        for idx, filename in enumerate(image_files):
            try:
                image_path = os.path.join(images_path, filename)
                label_filename = os.path.splitext(filename)[0] + '.txt'
                label_path = os.path.join(labels_path, label_filename)
                
                if not os.path.exists(label_path):
                    print(f"   ⚠️  Skipping {filename} - no label file")
                    continue
                
                # Read label file to get class IDs
                class_ids = set()
                with open(label_path, 'r') as f:
                    for line in f:
                        parts = line.strip().split()
                        if parts:
                            class_id = int(parts[0])
                            class_ids.add(class_id)
                
                # Read and encode image
                with Image.open(image_path) as img:
                    # Convert to RGB if needed
                    if img.mode != 'RGB':
                        img = img.convert('RGB')
                    
                    # Resize to standard size
                    img = img.resize((224, 224), Image.Resampling.LANCZOS)
                    img_bytes = img.tobytes()
                    
                    # Create ground truth labels based on detected classes
                    ground_truth = {
                        'yeast': 0 in class_ids,
                        'triplePhosphate': 2 in class_ids,
                        'calciumOxalate': 3 in class_ids,
                        'squamousCells': 1 in class_ids,
                        'uricAcid': False
                    }
                    
                    sample = {
                        'image_data': base64.b64encode(img_bytes).decode('utf-8'),
                        'labels': ground_truth,
                        'filename': filename,
                        'class_ids': list(class_ids)
                    }
                    
                    samples.append(sample)
                    
                    if (idx + 1) % 100 == 0:
                        print(f"   ✓ Processed {idx + 1}/{len(image_files)} images")
                
            except Exception as e:
                print(f"   ❌ Error processing {filename}: {e}")
                continue
        
        print(f"✅ Successfully processed {len(samples)} YOLO samples")
        return samples
    
    def process_dataset(self, data_path, max_samples=None):
        """Process images and create training samples"""
        samples = []
        image_files = sorted([f for f in os.listdir(data_path) if f.lower().endswith(('.jpg', '.jpeg', '.png'))])
        
        if max_samples:
            image_files = image_files[:max_samples]
        
        print(f"\n📁 Processing {len(image_files)} images from {data_path}...")
        
        for idx, filename in enumerate(image_files):
            try:
                image_path = os.path.join(data_path, filename)
                
                # Extract class label
                class_label = self.extract_class_from_filename(filename)
                if not class_label:
                    print(f"   ⚠️  Skipping {filename} - could not determine class")
                    continue
                
                # Read and encode image
                with Image.open(image_path) as img:
                    # Convert to RGB if needed
                    if img.mode != 'RGB':
                        img = img.convert('RGB')
                    
                    # Resize to standard size (224x224 for efficiency)
                    img = img.resize((224, 224), Image.Resampling.LANCZOS)
                    
                    # Convert to bytes
                    img_bytes = img.tobytes()
                    
                    # Create ground truth labels (binary for each class)
                    ground_truth = {
                        'yeast': class_label == 'yeast',
                        'triplePhosphate': class_label == 'triple_phosphate',
                        'calciumOxalate': class_label == 'calcium_oxalate',
                        'squamousCells': class_label == 'squamous_cells',
                        'uricAcid': False  # Not in this dataset
                    }
                    
                    sample = {
                        'image_data': base64.b64encode(img_bytes).decode('utf-8'),
                        'labels': ground_truth,
                        'filename': filename,
                        'class': class_label
                    }
                    
                    samples.append(sample)
                    
                    if (idx + 1) % 100 == 0:
                        print(f"   ✓ Processed {idx + 1}/{len(image_files)} images")
                
            except Exception as e:
                print(f"   ❌ Error processing {filename}: {e}")
                continue
        
        print(f"✅ Successfully processed {len(samples)} samples")
        return samples
    
    def compute_weight_updates(self, samples):
        """Compute simulated weight updates from training samples"""
        # Count class occurrences
        class_counts = {
            'yeast': 0,
            'triple_phosphate': 0,
            'calcium_oxalate': 0,
            'squamous_cells': 0,
            'uric_acid': 0
        }
        
        for sample in samples:
            labels = sample['labels']
            if labels['yeast']:
                class_counts['yeast'] += 1
            if labels['triplePhosphate']:
                class_counts['triple_phosphate'] += 1
            if labels['calciumOxalate']:
                class_counts['calcium_oxalate'] += 1
            if labels['squamousCells']:
                class_counts['squamous_cells'] += 1
            if labels['uricAcid']:
                class_counts['uric_acid'] += 1
        
        # Create weight updates (normalized by sample count)
        weight_updates = {}
        for class_name, count in class_counts.items():
            weight_key = f"{class_name}_weights"
            weight_updates[weight_key] = [float(count) / len(samples)] * 10
        
        return weight_updates, class_counts
    
    def upload_model_update(self, samples):
        """Upload model update to federated server"""
        if not samples:
            print("❌ No samples to upload")
            return False
        
        print(f"\n📤 Uploading {len(samples)} samples to federated server...")
        
        # Compute weight updates
        weight_updates, class_counts = self.compute_weight_updates(samples)
        
        # Calculate metrics
        avg_loss = 0.15  # Simulated
        avg_accuracy = 0.82  # Simulated
        
        # Create model update payload
        model_update = {
            'device_id': self.device_id,
            'version': self.current_version,
            'weight_updates': weight_updates,
            'num_samples': len(samples),
            'training_loss': avg_loss,
            'validation_accuracy': avg_accuracy,
            'timestamp': datetime.utcnow().isoformat()
        }
        
        try:
            response = requests.post(
                f"{self.server_url}/upload_update",
                json=model_update,
                timeout=30
            )
            
            if response.status_code == 200:
                result = response.json()
                print(f"✅ Upload successful!")
                print(f"   Pending updates: {result.get('pending_updates', 'N/A')}")
                print(f"   Server version: {result.get('current_version', 'N/A')}")
                print(f"\n📊 Class Distribution:")
                for class_name, count in class_counts.items():
                    pct = (count / len(samples)) * 100
                    print(f"   - {class_name}: {count} ({pct:.1f}%)")
                return True
            else:
                print(f"❌ Upload failed: {response.status_code}")
                print(f"   Response: {response.text}")
                return False
                
        except Exception as e:
            print(f"❌ Error uploading: {e}")
            return False
    
    def train(self, data_path=TRAIN_DATA_PATH, max_samples=None, upload=True, use_yolo=False):
        """Full training pipeline"""
        print(f"\n{'='*60}")
        print(f"🚀 UroSmart Federated Learning Training")
        print(f"{'='*60}")
        print(f"Device ID: {self.device_id}")
        print(f"Server: {self.server_url}")
        print(f"Format: {'YOLO' if use_yolo else 'CreateML'}")
        
        # Process dataset
        if use_yolo:
            samples = self.process_yolo_dataset(data_path, max_samples)
        else:
            samples = self.process_dataset(data_path, max_samples)
        
        if not samples:
            print("❌ No samples processed. Exiting.")
            return False
        
        # Upload to server
        if upload:
            success = self.upload_model_update(samples)
            return success
        else:
            print(f"✅ Processed {len(samples)} samples (upload disabled)")
            return True
    
    def check_server_status(self):
        """Check server status and aggregation progress"""
        try:
            response = requests.get(f"{self.server_url}/stats", timeout=5)
            if response.status_code == 200:
                stats = response.json()
                print(f"\n📊 Server Status:")
                print(f"   Current version: {stats.get('current_version', 'N/A')}")
                print(f"   Pending updates: {stats.get('pending_updates', 'N/A')}/{stats.get('aggregation_threshold', 'N/A')}")
                print(f"   Has global model: {stats.get('has_global_model', False)}")
                return stats
            else:
                print(f"❌ Error: {response.status_code}")
                return None
        except Exception as e:
            print(f"❌ Error checking status: {e}")
            return None


def main():
    parser = argparse.ArgumentParser(description='UroSmart Federated Learning Training')
    parser.add_argument('--data-path', default=TRAIN_DATA_PATH, help='Path to training data')
    parser.add_argument('--max-samples', type=int, default=None, help='Max samples to process')
    parser.add_argument('--no-upload', action='store_true', help='Process data without uploading')
    parser.add_argument('--device-id', default=None, help='Device ID (default: random UUID)')
    parser.add_argument('--status', action='store_true', help='Check server status only')
    parser.add_argument('--server-url', default=FEDERATED_SERVER_URL, help='Federated server URL')
    parser.add_argument('--yolo', action='store_true', help='Use YOLO format dataset')
    
    args = parser.parse_args()
    
    try:
        trainer = FederatedTrainer(
            server_url=args.server_url,
            device_id=args.device_id
        )
        
        if args.status:
            trainer.check_server_status()
        else:
            success = trainer.train(
                data_path=args.data_path,
                max_samples=args.max_samples,
                upload=not args.no_upload,
                use_yolo=args.yolo
            )
            
            # Check final status
            trainer.check_server_status()
            
            if success:
                print(f"\n✅ Training completed successfully!")
            else:
                print(f"\n❌ Training failed")
                exit(1)
                
    except Exception as e:
        print(f"\n❌ Fatal error: {e}")
        exit(1)


if __name__ == '__main__':
    main()
