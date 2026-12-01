#!/usr/bin/env bash
set -euo pipefail

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK was not found. Install Flutter and ensure 'flutter' is on PATH."
  exit 1
fi

flutter create --platforms=android --org com.manifest.app --project-name manifest .
flutter pub get
dart run flutter_launcher_icons
./scripts/apply_android_phase2.sh
printf '\nManifest Android scaffold, launcher icons and Phase 2 notification engine are ready. Run: flutter run\n'
