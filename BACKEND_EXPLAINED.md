# 🔧 Backend Architecture & Functioning

## 📍 Backend Location

Your backend is located at:
```
/Users/sail/Desktop/UroSmart/backend/
```

---

## 📁 Backend Structure

```
backend/
├── app.py                    # Main Flask API server (port 5000)
├── ml_detector.py           # YOLO model detection engine
├── federated_server.py       # Federated learning server (port 5001)
├── federated_learning.py    # Federated learning manager
├── models/
│   └── best.pt              # Your trained YOLO model (5.9 MB) ⭐
├── federated_models/        # Aggregated federated models
├── instance/
│   └── urosmart.db         # SQLite database
├── uploads/                # Uploaded images and reports
│   ├── images/
│   └── reports/
├── venv/                   # Python virtual environment
└── requirements.txt        # Python dependencies
```

---

## 🚀 How It Works

### 1. **Main Server** (`app.py`)

**Location**: `backend/app.py`  
**Port**: `5000`  
**Framework**: Flask (Python web framework)

**What it does**:
- Provides REST API endpoints for your iOS app
- Handles authentication (signup/login)
- Stores medical reports in SQLite database
- Serves detection API using YOLO model
- Manages file uploads/downloads

**Key Components**:
```python
# Database Models
- User: Stores user accounts
- MedicalReport: Stores detection reports

# API Endpoints (16 total):
- /api/health - Health check
- /api/auth/signup - User registration
- /api/auth/login - User login
- /api/detect - Object detection (uses YOLO) ⭐
- /api/detect/status - Check if detection available
- /api/reports - Create/get reports
- /api/files/reports/<filename> - Download PDFs
```

---

### 2. **ML Detection Engine** (`ml_detector.py`)

**Location**: `backend/ml_detector.py`  
**Purpose**: Loads and runs your YOLO model

**How it works**:

```python
1. Loads YOLO model from: backend/models/best.pt
2. Receives image bytes from API
3. Runs YOLO detection on image
4. Returns detection results:
   {
     "yeast": {"present": true, "count": 5, "confidence": 0.78},
     "triple_phosphate": {"present": false, "count": 0, "confidence": 0.0},
     "calcium_oxalate": {"present": true, "count": 2, "confidence": 0.65},
     "squamous_cells": {"present": false, "count": 0, "confidence": 0.0},
     "uric_acid": {"present": false, "count": 0, "confidence": 0.0}
   }
```

**Model Location**: `backend/models/best.pt` (5.9 MB)

---

### 3. **Detection Flow**

```
iOS App (Scan Image)
    ↓
POST /api/detect
    ↓
app.py → detect_microscopy_objects()
    ↓
ml_detector.py → detect_objects()
    ↓
YOLO Model (best.pt) → Object Detection
    ↓
Results → JSON Response
    ↓
iOS App → Display Results
```

---

## 🔌 API Endpoints

### **Detection Endpoint** (Most Important)

**URL**: `POST http://localhost:5000/api/detect`

**Request**:
```http
POST /api/detect
Content-Type: multipart/form-data

file: <image_file>
confidence: 0.25
```

**Response**:
```json
{
  "message": "Detection completed",
  "detection_results": {
    "success": true,
    "results": {
      "yeast": {
        "present": true,
        "count": 5,
        "confidence": 0.78
      },
      "triple_phosphate": {
        "present": false,
        "count": 0,
        "confidence": 0.0
      },
      ...
    },
    "total_objects": 7
  }
}
```

### **Status Check**

**URL**: `GET http://localhost:5000/api/detect/status`

**Response**:
```json
{
  "available": true,
  "libraries": {
    "yolo": true,
    "tensorflow": false,
    "torch": true
  },
  "message": "ML detection is available"
}
```

---

## 📱 How iOS App Connects

### **App Configuration**

**File**: `UroSmart/AppConfig.swift`

```swift
static var apiBaseURL: String {
    #if DEBUG
    return "http://localhost:5000"  // Simulator
    #else
    return "https://api.urosmart.com"  // Production
    #endif
}
```

### **Detection Request**

**File**: `UroSmart/ImageAnalyzer.swift`

```swift
// 1. Check if backend is available
GET http://localhost:5000/api/detect/status

// 2. If available, send image for detection
POST http://localhost:5000/api/detect
Content-Type: multipart/form-data
Body: image file + confidence threshold

// 3. Parse response and display results
```

---

## 🗄️ Database

**Location**: `backend/instance/urosmart.db`  
**Type**: SQLite

**Tables**:
- `users` - User accounts
- `medical_reports` - Detection reports with results

---

## 🧠 YOLO Model Integration

### **Model File**
- **Path**: `backend/models/best.pt`
- **Size**: 5.9 MB
- **Format**: PyTorch (Ultralytics YOLOv8)
- **Classes**: 5 objects (yeast, triple_phosphate, calcium_oxalate, squamous_cells, uric_acid)

### **How Model is Loaded**

```python
# In ml_detector.py
from ultralytics import YOLO

# Load model
model = YOLO("models/best.pt")

# Run detection
results = model(image, conf=0.25)
```

### **Model Detection Process**

1. **Image Input**: Receives JPEG/PNG image bytes
2. **Preprocessing**: Converts to RGB, resizes if needed
3. **YOLO Inference**: Runs model on image
4. **Post-processing**: Extracts bounding boxes, counts objects
5. **Format Results**: Returns structured JSON

---

## 🚀 Starting the Backend

### **Method 1: Quick Script**
```bash
cd /Users/sail/Desktop/UroSmart
./START_BACKEND_NOW.sh
```

### **Method 2: Manual**
```bash
cd /Users/sail/Desktop/UroSmart/backend
source venv/bin/activate
python3 app.py
```

### **Expected Output**
```
🚀 UroSmart Backend running on http://localhost:5000
📚 API Documentation: http://localhost:5000/api/health
✅ YOLOv8 model loaded from models/best.pt
 * Running on all addresses (0.0.0.0)
 * Running on http://127.0.0.1:5000
```

---

## 🔍 Testing the Backend

### **1. Health Check**
```bash
curl http://localhost:5000/api/health
```

### **2. Detection Status**
```bash
curl http://localhost:5000/api/detect/status
```

### **3. Test Detection** (with image)
```bash
curl -X POST http://localhost:5000/api/detect \
  -F "file=@/path/to/image.jpg" \
  -F "confidence=0.25"
```

---

## 📊 Backend Features

### ✅ **What's Working**
- ✅ Flask REST API server
- ✅ YOLO model loading and detection
- ✅ SQLite database for reports
- ✅ User authentication (JWT)
- ✅ File upload/download
- ✅ CORS enabled for iOS app
- ✅ Federated learning support

### 🔧 **Configuration**
- **Port**: 5000 (configurable via `PORT` env var)
- **Database**: SQLite (`instance/urosmart.db`)
- **Model**: `models/best.pt`
- **Upload Limit**: 16 MB
- **Debug Mode**: Enabled (development)

---

## 🔗 Connection Flow Diagram

```
┌─────────────┐
│  iOS App    │
│  (Xcode)    │
└──────┬──────┘
       │
       │ HTTP POST /api/detect
       │ (multipart/form-data)
       │
       ▼
┌─────────────────┐
│  Flask Server   │
│  (app.py)       │
│  Port: 5000     │
└──────┬──────────┘
       │
       │ detect_objects()
       │
       ▼
┌─────────────────┐
│  ml_detector.py │
│  (YOLO Engine)  │
└──────┬──────────┘
       │
       │ YOLO(model, image)
       │
       ▼
┌─────────────────┐
│  best.pt        │
│  (YOLO Model)   │
│  5.9 MB         │
└──────┬──────────┘
       │
       │ Detection Results
       │
       ▼
┌─────────────────┐
│  JSON Response  │
│  → iOS App      │
└─────────────────┘
```

---

## 🛠️ Dependencies

**File**: `backend/requirements.txt`

```
Flask==3.0.0
Flask-CORS==4.0.0
Flask-SQLAlchemy==3.1.1
Flask-Bcrypt==1.0.1
Flask-JWT-Extended==4.6.0
python-dotenv==1.0.0
gunicorn==21.2.0
requests==2.31.0
```

**ML Dependencies** (installed separately):
- `ultralytics` - YOLOv8
- `torch` - PyTorch
- `pillow` - Image processing
- `numpy` - Numerical operations

---

## 📝 Summary

**Backend Location**: `/Users/sail/Desktop/UroSmart/backend/`

**Main Files**:
1. `app.py` - Flask API server
2. `ml_detector.py` - YOLO detection engine
3. `models/best.pt` - Your trained YOLO model

**How it works**:
1. iOS app sends image to `/api/detect`
2. Flask receives request
3. `ml_detector.py` loads YOLO model
4. Model detects objects in image
5. Results returned as JSON
6. iOS app displays results

**To start**: Run `./START_BACKEND_NOW.sh` or `python3 app.py` in backend directory

