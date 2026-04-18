#include "orientation.h"
#include <Wire.h>

// MPU6050 register addresses
#define MPU6050_PWR_MGMT_1   0x6B
#define MPU6050_ACCEL_XOUT_H 0x3B
#define MPU6050_CONFIG       0x1A
#define MPU6050_ACCEL_CONFIG 0x1C

OrientationDetector::OrientationDetector() {
    currentFace = FACE_UNKNOWN;
    lastStableFace = FACE_UNKNOWN;
    lastChangeTime = 0;
    debounceDelay = 500;  // 500ms debounce to prevent flicker
    mpuInitialized = false;
}

bool OrientationDetector::begin() {
    Wire.begin(21, 22);  // SDA=GPIO21, SCL=GPIO22
    delay(100);
    
    mpuInitialized = initMPU6050();
    
    if (mpuInitialized) {
        Serial.println("[ORIENTATION] MPU6050 initialized successfully");
    } else {
        Serial.println("[ORIENTATION] ERROR: MPU6050 initialization failed!");
    }
    
    return mpuInitialized;
}

bool OrientationDetector::initMPU6050() {
    // Wake up MPU6050 (it starts in sleep mode)
    Wire.beginTransmission(MPU6050_ADDR);
    Wire.write(MPU6050_PWR_MGMT_1);
    Wire.write(0x00);  // Clear sleep bit
    uint8_t error = Wire.endTransmission();
    
    if (error != 0) {
        Serial.print("[ORIENTATION] I2C error: ");
        Serial.println(error);
        return false;
    }
    
    delay(100);
    
    // Configure accelerometer range to ±2g (most sensitive)
    Wire.beginTransmission(MPU6050_ADDR);
    Wire.write(MPU6050_ACCEL_CONFIG);
    Wire.write(0x00);  // ±2g range
    Wire.endTransmission();
    
    // Set low pass filter for stability
    Wire.beginTransmission(MPU6050_ADDR);
    Wire.write(MPU6050_CONFIG);
    Wire.write(0x03);  // DLPF_CFG = 3 (~44Hz bandwidth)
    Wire.endTransmission();
    
    delay(50);
    
    return true;
}

void OrientationDetector::readAccelerometer(int16_t &ax, int16_t &ay, int16_t &az) {
    Wire.beginTransmission(MPU6050_ADDR);
    Wire.write(MPU6050_ACCEL_XOUT_H);
    Wire.endTransmission(false);
    Wire.requestFrom(MPU6050_ADDR, (uint8_t)6);
    
    if (Wire.available() == 6) {
        ax = (Wire.read() << 8) | Wire.read();
        ay = (Wire.read() << 8) | Wire.read();
        az = (Wire.read() << 8) | Wire.read();
    } else {
        ax = ay = az = 0;
    }
}

CubeFace OrientationDetector::detectFaceFromAccel(int16_t ax, int16_t ay, int16_t az) {
    // Detect which axis is aligned with gravity (±1g = ±16384 raw value)
    // Use threshold of ±14000 to allow for slight tilt
    
    if (az > ACCEL_THRESHOLD) {
        return FACE_25_MIN;  // Face 1 up: Z-axis positive
    } 
    else if (az < -ACCEL_THRESHOLD) {
        return FACE_50_MIN;  // Face 2 up: Z-axis negative
    }
    else if (ax > ACCEL_THRESHOLD) {
        return FACE_10_MIN;  // Face 3 up: X-axis positive
    }
    else if (ax < -ACCEL_THRESHOLD) {
        return FACE_5_MIN;   // Face 4 up: X-axis negative
    }
    else if (ay > ACCEL_THRESHOLD) {
        return FACE_BREAK;   // Face 5 up: Y-axis positive
    }
    else if (ay < -ACCEL_THRESHOLD) {
        return FACE_OFF;     // Face 6 up: Y-axis negative
    }
    
    return FACE_UNKNOWN;
}

CubeFace OrientationDetector::update() {
    if (!mpuInitialized) {
        return FACE_UNKNOWN;
    }
    
    int16_t ax, ay, az;
    readAccelerometer(ax, ay, az);
    
    CubeFace detectedFace = detectFaceFromAccel(ax, ay, az);
    
    // Debouncing: only accept new face if it's stable for debounceDelay ms
    if (detectedFace != currentFace && detectedFace != FACE_UNKNOWN) {
        unsigned long now = millis();
        
        // If this is a new detection, start debounce timer
        if (detectedFace != lastStableFace) {
            lastStableFace = detectedFace;
            lastChangeTime = now;
        }
        // If same detection persists for debounceDelay, accept it
        else if (now - lastChangeTime >= debounceDelay) {
            currentFace = detectedFace;
            
            Serial.print("[ORIENTATION] Face changed to: ");
            Serial.print(getFaceName());
            Serial.print(" (");
            Serial.print(getTimerDuration());
            Serial.print(" min) | Raw: ax=");
            Serial.print(ax);
            Serial.print(" ay=");
            Serial.print(ay);
            Serial.print(" az=");
            Serial.println(az);
        }
    }
    
    return currentFace;
}

CubeFace OrientationDetector::getCurrentFace() {
    return currentFace;
}

int OrientationDetector::getTimerDuration() {
    switch (currentFace) {
        case FACE_5_MIN:  return 5;
        case FACE_10_MIN: return 10;
        case FACE_25_MIN: return 25;
        case FACE_50_MIN: return 50;
        case FACE_BREAK:  return 0;   // Break mode - no timer
        case FACE_OFF:    return -1;  // Off mode
        default:          return 0;
    }
}

const char* OrientationDetector::getFaceName() {
    switch (currentFace) {
        case FACE_5_MIN:  return "5 MIN (Quick Task)";
        case FACE_10_MIN: return "10 MIN (Short Focus)";
        case FACE_25_MIN: return "25 MIN (Default Focus)";
        case FACE_50_MIN: return "50 MIN (Deep Focus)";
        case FACE_BREAK:  return "BREAK MODE";
        case FACE_OFF:    return "OFF";
        default:          return "UNKNOWN";
    }
}

bool OrientationDetector::hasChanged() {
    static CubeFace previousFace = FACE_UNKNOWN;
    bool changed = (currentFace != previousFace && currentFace != FACE_UNKNOWN);
    previousFace = currentFace;
    return changed;
}
