# 🔗 Model Connection Guide

## Quick Fix: Connect Your Model

Your YOLO model is ready but **the backend server needs to be running** for detection to work.

### ✅ Step 1: Start Backend Server (REQUIRED)

Open Terminal and run:

```bash
cd /Users/sail/Desktop/UroSmart
./START_BACKEND_NOW.sh
```

**OR manually:**

```bash
cd /Users/sail/Desktop/UroSmart/backend
source venv/bin/activate
python3 app.py
```

You should see:
```
🚀 UroSmart Backend running on http://localhost:5000
✅ YOLOv8 model loaded from models/best.pt
```

**⚠️ Keep this terminal window open!** The server must be running for detection to work.

---

### ✅ Step 2: Run iOS App

1. Open Xcode
2. Build & Run (Cmd + R)
3. Try scanning an image

You should now see in Xcode console:
```
✅ Backend is available, performing detection...
✅ Backend detection successful
Detected: yeast=true, triple_phosphate=false, etc.
```

---

## Current Status

### ✅ What's Working
- **YOLO Model**: Located at `backend/models/best.pt` (5.9 MB) ✅
- **Backend Code**: Configured and ready ✅
- **App Code**: Configured to use backend ✅

### ⚠️ What's Missing
- **Backend Server**: NOT running - you need to start it manually

---

## Troubleshooting

### Issue: "Could not connect to the server"
**Solution**: Start the backend server using Step 1 above

### Issue: "No Core ML model available"
**Solution**: 
1. In Xcode, select `ml_training/best.mlpackage`
2. Check **Target Membership** → `UroSmart` app target
3. Rebuild (Cmd + B)

### Issue: Still no detections
**Check**:
- Backend terminal shows: `✅ YOLOv8 model loaded`
- Xcode console shows: `✅ Backend detection successful`
- Image actually has detectable objects

---

## Two Model Options

1. **Backend YOLO Model** (Recommended)
   - More accurate
   - Requires backend running
   - Uses your trained model

2. **Core ML Model** (Offline fallback)
   - Works without backend
   - Requires `best.mlpackage` in app bundle
   - Less accurate if model not properly trained

The app will **automatically** try backend first, then fallback to Core ML.

