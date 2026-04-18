@echo off
REM ===================================================================
REM SMART FOCUS CUBE - Flutter App Setup
REM ===================================================================

echo.
echo ========================================
echo   Flutter App Setup
echo ========================================
echo.

cd /d D:\USER\smart_cube

REM Step 1: Create Flutter project
echo [1/3] Creating Flutter project...
echo.
flutter create --org com.kings.cse --project-name focus_cube_app mobile_app
if errorlevel 1 (
    echo ERROR: Flutter create failed
    echo Make sure Flutter is installed: flutter doctor
    pause
    exit /b 1
)

echo.
echo [1/3] Done!
echo.

REM Step 2: Create folder structure
echo [2/3] Creating app folders...
mkdir mobile_app\lib\screens 2>nul
mkdir mobile_app\lib\services 2>nul
mkdir mobile_app\lib\models 2>nul
mkdir mobile_app\lib\widgets 2>nul
echo [2/3] Done!
echo.

REM Step 3: Install dependencies
echo [3/3] Installing dependencies...
cd mobile_app
call flutter pub get
cd ..
echo [3/3] Done!
echo.

echo ========================================
echo Flutter project created successfully!
echo ========================================
echo.
echo Next: Copy app files from session folder
echo Then: cd mobile_app ^&^& flutter run
echo.
pause
