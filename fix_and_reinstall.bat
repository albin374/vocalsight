@echo off
echo ========================================
echo Cleaning and Reinstalling App
echo ========================================
echo.

echo Step 1: Stopping Flutter...
cd /d "%~dp0flutter_auth_app"
flutter clean
echo.

echo Step 2: Getting dependencies...
flutter pub get
echo.

echo Step 3: Building fresh APK...
flutter build apk --debug
echo.

echo Step 4: Installing on device...
flutter install
echo.

echo ========================================
echo Done! Now run: flutter run
echo ========================================
pause
