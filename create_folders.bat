@echo off
REM Smart Focus Cube - Quick Setup
echo.
echo Creating project folders...
echo.

cd /d D:\USER\smart_cube

REM Create ESP32 folders
mkdir include 2>nul
mkdir src 2>nul
mkdir lib 2>nul
mkdir test 2>nul

echo ESP32 folders created!
echo.
echo Now run these commands:
echo.
echo 1. For ESP32 files: I will create them after you run this
echo 2. For Flutter: flutter create --org com.kings.cse --project-name focus_cube_app mobile_app
echo.
pause
