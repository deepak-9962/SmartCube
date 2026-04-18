#include <Arduino.h>
#include <Wire.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include "orientation.h"

// ===================================================================
// SMART FOCUS CUBE - Main Firmware
// ===================================================================
// Hardware: ESP32 DevKit + MPU6050 + PN532 + OLED + WS2812B
// Team: Deepak S, Asbourn Joel I, Jebarson, Gokul
// College: Kings Engineering College - CSE 3rd Year
// ===================================================================

OrientationDetector orientation;

// BLE UUIDs aligned with the Flutter app.
static const char* SERVICE_UUID = "4fafc201-1fb5-459e-8fcc-c5c9c331914b";
static const char* LOCK_STATE_UUID = "beb5483e-36e1-4688-b7f5-ea07361b26a8";
static const char* TIMER_UUID = "beb5483e-36e1-4688-b7f5-ea07361b26a9";
static const char* MODE_UUID = "beb5483e-36e1-4688-b7f5-ea07361b26aa";
static const char* COMMAND_UUID = "beb5483e-36e1-4688-b7f5-ea07361b26ab";

BLEServer* g_bleServer = nullptr;
BLECharacteristic* g_lockStateCharacteristic = nullptr;
BLECharacteristic* g_timerCharacteristic = nullptr;
BLECharacteristic* g_modeCharacteristic = nullptr;
BLECharacteristic* g_commandCharacteristic = nullptr;

volatile bool g_bleClientConnected = false;
volatile bool g_bleNeedsSync = false;
volatile int g_pendingCommand = -1;

bool g_sessionActive = false;
uint8_t g_currentModeCode = 255;  // 255 = OFF
uint16_t g_totalSeconds = 0;
uint16_t g_remainingSeconds = 0;
unsigned long g_lastTickMillis = 0;

bool isValidModeCode(uint8_t modeCode) {
  return modeCode == 0 || modeCode == 5 || modeCode == 10 ||
         modeCode == 25 || modeCode == 50 || modeCode == 255;
}

uint16_t modeCodeToMinutes(uint8_t modeCode) {
  switch (modeCode) {
    case 5:  return 5;
    case 10: return 10;
    case 25: return 25;
    case 50: return 50;
    default: return 0;
  }
}

const char* modeCodeName(uint8_t modeCode) {
  switch (modeCode) {
    case 5:   return "5 MIN";
    case 10:  return "10 MIN";
    case 25:  return "25 MIN";
    case 50:  return "50 MIN";
    case 0:   return "BREAK";
    case 255: return "OFF";
    default:  return "UNKNOWN";
  }
}

uint8_t modeCodeFromFace(CubeFace face) {
  switch (face) {
    case FACE_5_MIN:  return 5;
    case FACE_10_MIN: return 10;
    case FACE_25_MIN: return 25;
    case FACE_50_MIN: return 50;
    case FACE_BREAK:  return 0;
    case FACE_OFF:    return 255;
    default:          return 255;
  }
}

void publishLockState(bool notify) {
  if (g_lockStateCharacteristic == nullptr) {
    return;
  }

  uint8_t state = g_sessionActive ? 1 : 0;
  g_lockStateCharacteristic->setValue(&state, 1);
  if (notify && g_bleClientConnected) {
    g_lockStateCharacteristic->notify();
  }
}

void publishTimer(bool notify) {
  if (g_timerCharacteristic == nullptr) {
    return;
  }

  uint8_t payload[2] = {
      static_cast<uint8_t>(g_remainingSeconds & 0xFF),
      static_cast<uint8_t>((g_remainingSeconds >> 8) & 0xFF),
  };
  g_timerCharacteristic->setValue(payload, sizeof(payload));
  if (notify && g_bleClientConnected) {
    g_timerCharacteristic->notify();
  }
}

void publishMode(bool notify) {
  if (g_modeCharacteristic == nullptr) {
    return;
  }

  uint8_t mode = g_currentModeCode;
  g_modeCharacteristic->setValue(&mode, 1);
  if (notify && g_bleClientConnected) {
    g_modeCharacteristic->notify();
  }
}

void publishAll(bool notify) {
  publishLockState(notify);
  publishTimer(notify);
  publishMode(notify);
}

bool applyModeCode(uint8_t modeCode, const char* source, bool notify) {
  if (!isValidModeCode(modeCode)) {
    Serial.print("[BLE] Ignoring invalid mode code: ");
    Serial.println(modeCode);
    return false;
  }

  g_currentModeCode = modeCode;

  const uint16_t minutes = modeCodeToMinutes(modeCode);
  if (minutes > 0) {
    g_sessionActive = true;
    g_totalSeconds = minutes * 60;
    g_remainingSeconds = g_totalSeconds;
    g_lastTickMillis = millis();
  } else {
    g_sessionActive = false;
    g_totalSeconds = 0;
    g_remainingSeconds = 0;
  }

  publishAll(notify);

  Serial.print("[STATE] Source=");
  Serial.print(source);
  Serial.print(" | Mode=");
  Serial.print(modeCodeName(g_currentModeCode));
  Serial.print(" (code ");
  Serial.print(g_currentModeCode);
  Serial.print(") | Lock=");
  Serial.print(g_sessionActive ? "LOCKED" : "UNLOCKED");
  Serial.print(" | Remaining=");
  Serial.print(g_remainingSeconds);
  Serial.println(" sec");

  return true;
}

void updateSessionTimer() {
  if (!g_sessionActive) {
    return;
  }

  const unsigned long now = millis();
  if (now - g_lastTickMillis < 1000) {
    return;
  }

  const unsigned long elapsedSeconds = (now - g_lastTickMillis) / 1000;
  g_lastTickMillis += elapsedSeconds * 1000;

  if (g_remainingSeconds > elapsedSeconds) {
    g_remainingSeconds -= static_cast<uint16_t>(elapsedSeconds);
    publishTimer(true);
    return;
  }

  g_remainingSeconds = 0;
  g_sessionActive = false;
  publishTimer(true);
  publishLockState(true);
  Serial.println("[TIMER] Session completed. Unlocking apps.");
}

class FocusCubeServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer* server) override {
    (void)server;
    g_bleClientConnected = true;
    g_bleNeedsSync = true;
    Serial.println("[BLE] Mobile app connected");
  }

  void onDisconnect(BLEServer* server) override {
    (void)server;
    g_bleClientConnected = false;
    BLEDevice::startAdvertising();
    Serial.println("[BLE] Mobile app disconnected. Advertising restarted.");
  }
};

class FocusCubeCommandCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* characteristic) override {
    const std::string value = characteristic->getValue();
    if (value.empty()) {
      return;
    }

    const uint8_t requestedMode = static_cast<uint8_t>(value[0]);
    if (!isValidModeCode(requestedMode)) {
      Serial.print("[BLE] Received invalid command byte: ");
      Serial.println(requestedMode);
      return;
    }

    g_pendingCommand = requestedMode;
    Serial.print("[BLE] Queued command from app: ");
    Serial.println(requestedMode);
  }
};

void setupBleServer() {
  BLEDevice::init("FocusCube");

  g_bleServer = BLEDevice::createServer();
  g_bleServer->setCallbacks(new FocusCubeServerCallbacks());

  BLEService* service = g_bleServer->createService(SERVICE_UUID);

  g_lockStateCharacteristic = service->createCharacteristic(
      LOCK_STATE_UUID,
      BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  g_lockStateCharacteristic->addDescriptor(new BLE2902());

  g_timerCharacteristic = service->createCharacteristic(
      TIMER_UUID,
      BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  g_timerCharacteristic->addDescriptor(new BLE2902());

  g_modeCharacteristic = service->createCharacteristic(
      MODE_UUID,
      BLECharacteristic::PROPERTY_READ |
          BLECharacteristic::PROPERTY_NOTIFY |
          BLECharacteristic::PROPERTY_WRITE |
          BLECharacteristic::PROPERTY_WRITE_NR);
  g_modeCharacteristic->addDescriptor(new BLE2902());

  g_commandCharacteristic = service->createCharacteristic(
      COMMAND_UUID,
      BLECharacteristic::PROPERTY_WRITE |
          BLECharacteristic::PROPERTY_WRITE_NR);

  BLECharacteristicCallbacks* commandCallbacks = new FocusCubeCommandCallbacks();
  g_modeCharacteristic->setCallbacks(commandCallbacks);
  g_commandCharacteristic->setCallbacks(commandCallbacks);

  service->start();

  BLEAdvertising* advertising = BLEDevice::getAdvertising();
  advertising->addServiceUUID(SERVICE_UUID);
  advertising->setScanResponse(true);
  advertising->setMinPreferred(0x06);
  advertising->setMinPreferred(0x12);
  BLEDevice::startAdvertising();

  publishAll(false);
  Serial.println("[BLE] Service started. Advertising as 'FocusCube'.");
}

void setup() {
  // Initialize serial communication for debugging
  Serial.begin(115200);
  delay(1000);
  
  Serial.println("\n\n==========================================");
  Serial.println("   SMART FOCUS CUBE - Initializing");
  Serial.println("==========================================");
  
  // Initialize orientation detection (MPU6050)
  Serial.println("\n[INIT] Starting MPU6050 orientation detector...");
  if (orientation.begin()) {
    Serial.println("[INIT] Orientation detection ready");
  } else {
    Serial.println("[INIT] Orientation detection FAILED");
    Serial.println("[ERROR] Check MPU6050 wiring:");
    Serial.println("  VCC  -> 3.3V");
    Serial.println("  GND  -> GND");
    Serial.println("  SDA  -> GPIO 21");
    Serial.println("  SCL  -> GPIO 22");
  }

  Serial.println("\n[INIT] Starting BLE server...");
  setupBleServer();

  // Default startup mode is OFF.
  applyModeCode(255, "BOOT", false);
  
  Serial.println("\n[INIT] Setup complete!");
  Serial.println("==========================================");
  Serial.println("Flip the cube or use app quick actions...\n");
}

void loop() {
  // Process pending app command in the main loop context.
  if (g_pendingCommand >= 0) {
    const uint8_t command = static_cast<uint8_t>(g_pendingCommand);
    g_pendingCommand = -1;
    applyModeCode(command, "APP", true);
  }

  // Update orientation detection
  CubeFace currentFace = orientation.update();
  
  // Check if face changed
  if (orientation.hasChanged()) {
    Serial.println("----------------------------------------");
    Serial.print(">> FACE DETECTED: ");
    Serial.println(orientation.getFaceName());
    
    int duration = orientation.getTimerDuration();
    if (duration > 0) {
      Serial.print(">> Timer started: ");
      Serial.print(duration);
      Serial.println(" minutes");
    } else if (duration == 0) {
      Serial.println(">> Break mode - apps unlocked");
    } else {
      Serial.println(">> Off mode");
    }

    const uint8_t orientationMode = modeCodeFromFace(currentFace);
    applyModeCode(orientationMode, "CUBE", true);
    Serial.println("----------------------------------------\n");
  }

  if (g_bleNeedsSync) {
    g_bleNeedsSync = false;
    publishAll(true);
  }

  updateSessionTimer();
  
  delay(50);  // Keep loop responsive for BLE + timer updates.
}
