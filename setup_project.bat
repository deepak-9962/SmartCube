@echo off
REM ===================================================================
REM SMART FOCUS CUBE - Complete Project Setup
REM ===================================================================
REM Team: Deepak S, Asbourn Joel I, Jebarson, Gokul
REM College: Kings Engineering College - CSE 3rd Year
REM ===================================================================

echo.
echo ========================================
echo   SMART FOCUS CUBE - Project Setup
echo ========================================
echo.

cd /d "%~dp0"

REM Create ESP32 firmware structure
echo [1/3] Creating ESP32 firmware folders...
mkdir include 2>nul
mkdir src 2>nul
mkdir lib 2>nul
mkdir test 2>nul
echo Done!

REM Create Flutter app structure
echo [2/3] Creating Flutter project...
echo Run this command manually:
echo   flutter create --org com.kings.cse --project-name focus_cube_app mobile_app
echo.
echo After that, run: setup_flutter_files.bat
echo.

REM Instructions
echo [3/3] Next Steps:
echo.
echo ESP32 Firmware:
echo   1. Open this folder in VS Code with PlatformIO
echo   2. Build: pio run
echo   3. Upload: pio run --target upload
echo.
echo Flutter App:
echo   1. Run: flutter create --org com.kings.cse --project-name focus_cube_app mobile_app
echo   2. Run: setup_flutter_files.bat
echo   3. Run: cd mobile_app ^&^& flutter pub get
echo   4. Run: flutter run
echo.
echo ========================================
echo Setup folders created successfully!
echo ========================================
echo.
pause
