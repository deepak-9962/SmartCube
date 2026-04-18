@echo off
echo Copying Flutter app files...
echo.

REM Copy all Dart files from session folder to mobile_app
xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\flutter_main.dart" "D:\USER\smart_cube\mobile_app\lib\main.dart*"

mkdir "D:\USER\smart_cube\mobile_app\lib\screens" 2>nul
mkdir "D:\USER\smart_cube\mobile_app\lib\services" 2>nul  
mkdir "D:\USER\smart_cube\mobile_app\lib\models" 2>nul
mkdir "D:\USER\smart_cube\mobile_app\lib\widgets" 2>nul

xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\home_screen.dart" "D:\USER\smart_cube\mobile_app\lib\screens\"
xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\blocklist_screen.dart" "D:\USER\smart_cube\mobile_app\lib\screens\"
xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\stats_screen.dart" "D:\USER\smart_cube\mobile_app\lib\screens\"
xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\settings_screen.dart" "D:\USER\smart_cube\mobile_app\lib\screens\"

xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\ble_service.dart" "D:\USER\smart_cube\mobile_app\lib\services\"
xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\database_service.dart" "D:\USER\smart_cube\mobile_app\lib\services\"

xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\session_model.dart" "D:\USER\smart_cube\mobile_app\lib\models\session.dart*"
xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\blocked_app_model.dart" "D:\USER\smart_cube\mobile_app\lib\models\blocked_app.dart*"

xcopy /Y "C:\Users\DEEPAK\.copilot\session-state\40a9c565-f961-4806-838b-71d3ec7711a9\files\timer_display.dart" "D:\USER\smart_cube\mobile_app\lib\widgets\"

echo.
echo ========================================
echo All files copied successfully!
echo ========================================
echo.
echo Now run:
echo   cd mobile_app
echo   flutter pub get
echo   flutter run
echo.
pause
