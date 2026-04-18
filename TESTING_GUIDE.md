# Smart Focus Cube - Testing Guide

## 🧪 ESP32 Firmware Testing

### Step 1: Build and Upload

```bash
# Navigate to project
cd D:\USER\smart_cube

# Build firmware
pio run

# Upload to ESP32
pio run --target upload

# Monitor serial output
pio device monitor --baud 115200
```

**Or use VS Code PlatformIO:**
1. Open folder in VS Code
2. Click "PlatformIO: Build" (✓)
3. Click "PlatformIO: Upload" (→)
4. Click "PlatformIO: Serial Monitor"

### Step 2: Expected Output

```
==========================================
   SMART FOCUS CUBE - Initializing
==========================================

[INIT] Starting MPU6050 orientation detector...
[ORIENTATION] MPU6050 initialized successfully
[INIT] ✓ Orientation detection ready

[INIT] Setup complete!
==========================================
Flip the cube to detect orientation...
```

### Step 3: Test All 6 Faces

**Face 1 (25 min):** Place cube flat
```
>> FACE DETECTED: 25 MIN (Default Focus)
>> Timer would start: 25 minutes
Raw: ax=143 ay=-892 az=16234
```

**Face 2 (50 min):** Flip upside down
**Face 3 (10 min):** Rotate 90° to side
**Face 4 (5 min):** Rotate to opposite side
**Face 5 (Break):** Rotate to another side
**Face 6 (Off):** Rotate to last side

### Troubleshooting

**"MPU6050 initialization failed"**
- Check wiring (VCC to 3.3V NOT 5V!)
- Verify I2C connections
- Try different jumper wires

**"No face detection"**
- Check raw accelerometer values
- Adjust ACCEL_THRESHOLD in orientation.h (try 12000)

---

## 📱 Flutter App Testing

### Step 1: Setup

```bash
cd D:\USER\smart_cube

# Run setup script
setup_flutter.bat

# Or manual:
flutter create --org com.kings.cse --project-name focus_cube_app mobile_app
cd mobile_app
flutter pub get
```

### Step 2: Copy App Files

Copy from session folder to `mobile_app/lib/`:
- screens/
- services/
- models/
- widgets/
- main.dart

### Step 3: Configure Android

Edit `android/app/build.gradle`:
```gradle
minSdkVersion 26
```

Edit `AndroidManifest.xml`: Add permissions

### Step 4: Run

```bash
flutter run
```

### Expected UI
- ✅ Bottom navigation with 4 tabs
- ✅ Home screen with timer display
- ✅ Blocklist screen with app list
- ✅ Stats screen with charts
- ✅ Settings screen

---

## 🔗 Integration Testing

1. Upload ESP32 firmware
2. Run Flutter app on phone
3. App should scan and find "FocusCube"
4. Connect via BLE
5. Flip cube - timer should update in app

---

## ✅ Success Criteria

- [ ] ESP32 detects all 6 faces correctly
- [ ] Serial output shows face changes
- [ ] Flutter app builds without errors
- [ ] App UI displays all screens
- [ ] BLE scanning works
- [ ] (Future) Timer syncs between cube and app

Ready to test! 🚀
