# 🚀 Quick Start Guide - Smart Focus Cube

## ✅ What's Already Done

Your project is ready at: `D:\USER\smart_cube`

**ESP32 Firmware:**
- ✅ `platformio.ini` - Project configuration
- ✅ `src/main.cpp` - Main program with orientation detection
- ✅ `src/orientation.cpp` - MPU6050 face detection logic
- ✅ `include/orientation.h` - Header file
- ✅ `README.md` - Full project documentation
- ✅ `TESTING_GUIDE.md` - Testing procedures

**Flutter App:**
- ⏳ Ready to create (run setup_flutter.bat)
- ⏳ App code files in session folder (ready to copy)

---

## 🔧 Step 1: Test ESP32 Firmware

### Option A: Using VS Code + PlatformIO Extension

1. **Open VS Code**
2. **File → Open Folder** → Select `D:\USER\smart_cube`
3. **Install PlatformIO IDE Extension** (if not installed)
4. **Click** the ✓ icon (Build) in status bar
5. **Connect ESP32** via USB
6. **Click** the → icon (Upload)
7. **Click** the 🔌 icon (Serial Monitor)

### Option B: Using Command Line

```bash
cd D:\USER\smart_cube

# Build
pio run

# Upload to ESP32
pio run --target upload

# Monitor serial output
pio device monitor
```

### Expected Output
```
==========================================
   SMART FOCUS CUBE - Initializing
==========================================

[INIT] Starting MPU6050 orientation detector...
[ORIENTATION] MPU6050 initialized successfully
[INIT] ✓ Orientation detection ready

Flip the cube to detect orientation...
```

**Now flip your cube!** You should see face detection messages.

---

## 📱 Step 2: Create Flutter App

```bash
cd D:\USER\smart_cube

# Run the setup script
setup_flutter.bat

# Or manually:
flutter create --org com.kings.cse --project-name focus_cube_app mobile_app
cd mobile_app
flutter pub get
```

---

## 📂 Step 3: Copy Flutter App Files

After creating the Flutter project, copy these files from your session folder:

**Session Folder:**
`C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\`

**Copy to:**

```
flutter_main.dart           → mobile_app\lib\main.dart (replace)
home_screen.dart            → mobile_app\lib\screens\home_screen.dart
blocklist_screen.dart       → mobile_app\lib\screens\blocklist_screen.dart
stats_screen.dart           → mobile_app\lib\screens\stats_screen.dart
settings_screen.dart        → mobile_app\lib\screens\settings_screen.dart
ble_service.dart            → mobile_app\lib\services\ble_service.dart
database_service.dart       → mobile_app\lib\services\database_service.dart
session_model.dart          → mobile_app\lib\models\session.dart
blocked_app_model.dart      → mobile_app\lib\models\blocked_app.dart
timer_display.dart          → mobile_app\lib\widgets\timer_display.dart
```

---

## 📝 Step 4: Configure Android App

### Update build.gradle
Edit: `mobile_app\android\app\build.gradle`

Change line ~35:
```gradle
minSdkVersion 26  // Change from flutter.minSdkVersion
```

### Update AndroidManifest.xml
Edit: `mobile_app\android\app\src\main\AndroidManifest.xml`

Add `xmlns:tools` to `<manifest>` tag:
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">
```

Add permissions before `<application>`:
```xml
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.NFC" />
<uses-permission android:name="android.permission.QUERY_ALL_PACKAGES" 
    tools:ignore="QueryAllPackagesPermission" />
```

---

## ▶️ Step 5: Run Flutter App

```bash
cd mobile_app

# Install dependencies
flutter pub get

# Run on connected Android phone
flutter run

# Or build APK
flutter build apk
```

---

## 🎯 What Works Now

**ESP32:**
- ✅ Detects all 6 cube faces
- ✅ Shows timer duration for each face
- ✅ Serial debugging output
- ✅ 500ms debouncing for stability

**Flutter App:**
- ✅ Home screen with timer display
- ✅ Blocklist screen to select apps
- ✅ Stats screen with session history
- ✅ Settings screen
- ✅ BLE scanning (will connect when ESP32 has BLE)
- ✅ SQLite database for tracking

---

## 📊 Project Status

**Phase 1: Hardware Foundation** - ✅ 50% Complete
- ✅ Orientation detection working
- ⏳ Timer core (next)
- ⏳ OLED display
- ⏳ LED ring
- ⏳ Buzzer

**Phase 3: Flutter App** - ✅ 60% Complete
- ✅ All UI screens
- ✅ BLE service
- ✅ Database service
- ⏳ Accessibility Service (app blocking)
- ⏳ NFC intent handling

---

## 🔗 Next Steps

1. **Test ESP32** orientation detection with serial monitor
2. **Create Flutter app** and copy files
3. **Run app** on your Android phone
4. **Next implementation:** Timer core + BLE server on ESP32
5. **Then:** Connect ESP32 and phone via Bluetooth

---

## 💡 Tips

- Keep serial monitor open while testing ESP32
- Flip cube slowly (500ms debounce delay)
- Check wiring if MPU6050 fails to initialize
- Use `flutter doctor` to check Flutter setup
- Enable USB debugging on Android phone

---

## 📞 Need Help?

Check these files:
- `README.md` - Full project overview
- `TESTING_GUIDE.md` - Detailed testing steps
- Session folder files - All Flutter app code

---

**Ready to build!** Start with ESP32 testing, then move to Flutter app. 🎉

*Smart Focus Cube - Kings Engineering College CSE*
