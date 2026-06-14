#!/bin/bash
set -e

echo ""
echo "============================================"
echo "  WHOLESALE MANAGER - APK BUILD SCRIPT"
echo "============================================"
echo ""

# ── Check Flutter ────────────────────────────
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter not found!"
    echo ""
    echo "Install Flutter first:"
    echo "  Mac:   https://docs.flutter.dev/get-started/install/macos"
    echo "  Linux: https://docs.flutter.dev/get-started/install/linux"
    echo ""
    echo "Quick install (Mac with Homebrew):"
    echo "  brew install --cask flutter"
    exit 1
fi

echo "✅ Flutter found: $(flutter --version | head -1)"
echo ""

# ── Get packages ────────────────────────────
echo "📦 [1/3] Installing packages..."
flutter pub get
echo ""

# ── Build APK ───────────────────────────────
echo "🔨 [2/3] Building Release APK (3-5 minutes)..."
flutter build apk --release
echo ""

# ── Copy APK ────────────────────────────────
APK_SRC="build/app/outputs/flutter-apk/app-release.apk"
APK_DEST="$HOME/Desktop/WholesaleManager.apk"

echo "📋 [3/3] Copying APK to Desktop..."
cp "$APK_SRC" "$APK_DEST" 2>/dev/null || cp "$APK_SRC" "$HOME/WholesaleManager.apk"

echo ""
echo "============================================"
echo "  ✅ BUILD SUCCESSFUL!"
echo "  APK saved to: $APK_DEST"
echo "============================================"
echo ""
echo "To install on Android device:"
echo "  adb install $APK_DEST"
echo "  OR transfer to phone via USB/WhatsApp/email"
echo ""
