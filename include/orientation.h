#ifndef ORIENTATION_H
#define ORIENTATION_H

#include <Arduino.h>

// Face enumeration matching cube orientation
enum CubeFace {
    FACE_UNKNOWN = 0,
    FACE_25_MIN = 1,      // Face 1: Default focus (az = +16384)
    FACE_50_MIN = 2,      // Face 2: Deep focus (az = -16384)
    FACE_10_MIN = 3,      // Face 3: Short focus (ax = +16384)
    FACE_5_MIN = 4,       // Face 4: Quick task (ax = -16384)
    FACE_BREAK = 5,       // Face 5: Break mode (ay = +16384)
    FACE_OFF = 6          // Face 6: Off mode (ay = -16384)
};

// Orientation detection class
class OrientationDetector {
private:
    CubeFace currentFace;
    CubeFace lastStableFace;
    unsigned long lastChangeTime;
    unsigned long debounceDelay;
    
    // MPU6050 I2C address
    const uint8_t MPU6050_ADDR = 0x68;
    
    // Accelerometer threshold for face detection (±14000 raw value at 1g)
    const int16_t ACCEL_THRESHOLD = 14000;
    
    bool mpuInitialized;
    
    // Helper functions
    bool initMPU6050();
    void readAccelerometer(int16_t &ax, int16_t &ay, int16_t &az);
    CubeFace detectFaceFromAccel(int16_t ax, int16_t ay, int16_t az);
    
public:
    OrientationDetector();
    
    bool begin();
    CubeFace update();
    CubeFace getCurrentFace();
    int getTimerDuration();  // Returns duration in minutes
    const char* getFaceName();
    bool hasChanged();
};

#endif
