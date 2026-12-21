#!/usr/bin/env bash
# tool/release.sh (macOS atau Linux)
set -e

flutter analyze
flutter test
flutter build apk --release
flutter build appbundle --release

echo "Build selesai:"
echo "  APK: build/app/outputs/flutter-apk/app-release.apk"
echo "  AAB: build/app/outputs/bundle/release/app-release.aab"
