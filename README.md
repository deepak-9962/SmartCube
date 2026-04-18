# Smart Focus Cube

## 🎓 College Project
**Team:** Deepak S, Asbourn Joel I, Jebarson, Gokul  
**Department:** Computer Science and Engineering  
**College:** Kings Engineering College  
**Year:** 3rd Year

## 📱 Project Overview
Smart Focus Cube - A physical IoT productivity device combining Pomodoro time management with NFC-based app blocking to eliminate digital distraction for students.

## 🔧 Hardware Components
- ESP32 DevKit (ESP32-WROOM-32)
- MPU6050 GY-521 (6-axis accelerometer + gyroscope)
- PN532 NFC Module
- SSD1306 OLED Display (128x64)
- WS2812B LED Ring (8 LEDs)
- Passive Buzzer
- 18650 Li-Ion Battery + TP4056 Charger

## 📂 Project Structure
```
smart_cube/
├── src/                    # ESP32 firmware source code
│   ├── main.cpp           # Main program
│   └── orientation.cpp    # MPU6050 face detection
├── include/               # Header files
│   └── orientation.h      # Orientation detector class
├── mobile_app/            # Flutter mobile application
│   └── lib/              # App source code
├── platformio.ini         # PlatformIO configuration
└── README.md             # This file
```

## 🚀 Quick Start

### ESP32 Firmware
```bash
# Build firmware
pio run

# Upload to ESP32
pio run --target upload

# Monitor serial output
pio device monitor
```

### Flutter Mobile App
```bash
# Create Flutter project (first time only)
flutter create --org com.kings.cse --project-name focus_cube_app mobile_app

# Install dependencies
cd mobile_app
flutter pub get

# Run on connected device
flutter run
```

## 🎯 How It Works

### Face Detection
The cube detects which face is pointing up using the MPU6050 accelerometer:
- **Face 1** (Z+): 25 min Default Focus
- **Face 2** (Z-): 50 min Deep Focus
- **Face 3** (X+): 10 min Short Focus
- **Face 4** (X-): 5 min Quick Task
- **Face 5** (Y+): Break Mode
- **Face 6** (Y-): Off Mode

### User Flow
1. User flips cube to desired timer face
2. ESP32 detects orientation and starts timer
3. BLE signal sent to Flutter app
4. App blocks distracting apps via Accessibility Service
5. OLED shows countdown, LED ring drains visually
6. Timer ends → buzzer beeps → apps unlock

## 📊 Features

### ✅ Implemented (Phase 1)
- [x] MPU6050 orientation detection
- [x] 6-face recognition with debouncing
- [x] Serial debugging output
- [x] Flutter app UI (home, blocklist, stats, settings)
- [x] BLE service for ESP32 communication
- [x] SQLite database for session tracking

### ⏳ In Progress (Phase 2-4)
- [ ] OLED display integration
- [ ] LED ring countdown animation
- [ ] Buzzer alerts
- [ ] PN532 NFC module
- [ ] Accessibility Service for app blocking
- [ ] Auto-unlock on timer end
- [ ] Deep sleep power management

## 🔌 Wiring Diagram

### MPU6050 (I2C Address: 0x68)
```
MPU6050 → ESP32
VCC     → 3.3V (NOT 5V!)
GND     → GND
SDA     → GPIO 21
SCL     → GPIO 22
```

### Future Components
- **OLED** (0x3C): GPIO 21/22 (shared I2C)
- **PN532** (0x24): GPIO 21/22 (shared I2C)
- **LED Ring**: GPIO 2
- **Buzzer**: GPIO 18

## 📖 Documentation
- `TESTING_GUIDE.md` - Hardware testing procedures
- `WIRING_REFERENCE.md` - Complete wiring diagrams
- `FLUTTER_SETUP.md` - Mobile app setup guide
- `FLUTTER_APP_README.md` - App documentation

## 🛠️ Development Tools
- **ESP32 Firmware**: PlatformIO + Arduino Framework
- **Mobile App**: Flutter 3.x (Dart)
- **Database**: SQLite
- **Communication**: Bluetooth Low Energy (BLE)

## 📈 Progress
- **Phase 1:** Hardware Foundation - ✅ 50% Complete
- **Phase 2:** NFC Integration - ⏳ Pending
- **Phase 3:** Flutter App - ✅ 60% Complete
- **Phase 4:** Smart Logic - ⏳ Pending
- **Phase 5:** Enclosure - ⏳ Pending

## 💰 Total Cost
Approximately ₹2,495 for all components

## 📧 Contact
For questions or collaboration:
- Deepak S - Team Lead
- Asbourn Joel I
- Jebarson
- Gokul

---

**Kings Engineering College - CSE Department**  
*Innovation in IoT and Productivity Technology*
