@echo off
title Wholesale Manager - APK Builder
color 0A

echo.
echo ============================================
echo   WHOLESALE MANAGER - APK BUILD SCRIPT
echo ============================================
echo.

REM ── Check Flutter is installed ──────────────
where flutter >nul 2>nul
if %errorlevel% neq 0 (
    echo [ERROR] Flutter not found!
    echo.
    echo Please install Flutter first:
    echo 1. Go to: https://docs.flutter.dev/get-started/install/windows
    echo 2. Download Flutter SDK
    echo 3. Extract to C:\flutter
    echo 4. Add C:\flutter\bin to your PATH
    echo 5. Run this script again
    echo.
    pause
    exit /b 1
)

echo [OK] Flutter found
flutter --version
echo.

REM ── Get packages ────────────────────────────
echo [1/3] Installing packages...
flutter pub get
if %errorlevel% neq 0 (
    echo [ERROR] flutter pub get failed
    pause
    exit /b 1
)

REM ── Build APK ───────────────────────────────
echo.
echo [2/3] Building APK (this takes 3-5 minutes)...
flutter build apk --release

if %errorlevel% neq 0 (
    echo.
    echo [ERROR] Build failed!
    echo.
    echo Common fixes:
    echo - Run: flutter doctor  (check for issues)
    echo - Make sure Android Studio is installed
    echo - Make sure you ran: flutterfire configure
    pause
    exit /b 1
)

REM ── Copy to Desktop ─────────────────────────
echo.
echo [3/3] Copying APK to Desktop...
copy "build\app\outputs\flutter-apk\app-release.apk" "%USERPROFILE%\Desktop\WholesaleManager.apk"

echo.
echo ============================================
echo   SUCCESS! APK saved to your Desktop:
echo   WholesaleManager.apk
echo ============================================
echo.
echo To install on Android:
echo 1. Connect your phone via USB
echo 2. Enable Developer Options + USB Debugging
echo 3. Run:  adb install WholesaleManager.apk
echo    OR transfer APK to phone and tap to install
echo.
pause
