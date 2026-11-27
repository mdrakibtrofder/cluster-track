#!/usr/bin/env bash
# Creates the platform folders (android, ios, web, macos), installs packages and
# checks the project. Safe to run more than once: your code is not overwritten.
set -euo pipefail
cd "$(dirname "$0")/.."

command -v flutter >/dev/null || {
  echo "Flutter is not on your PATH. See https://docs.flutter.dev/get-started/install"
  exit 1
}

flutter create . \
  --project-name cluster_track \
  --org com.mdrakibtrofder \
  --platforms android,ios,web,macos

# Show "cluster-track" as the app's name (the Dart package name needs "_").
rename() { # file, perl expression
  if [ -f "$1" ]; then perl -0pi -e "$2" "$1"; fi
}
rename android/app/src/main/AndroidManifest.xml \
  's/android:label="[^"]*"/android:label="cluster-track"/'
rename ios/Runner/Info.plist \
  's/(<key>CFBundleDisplayName<\/key>\s*<string>)[^<]*/${1}cluster-track/'
rename macos/Runner/Configs/AppInfo.xcconfig \
  's/^PRODUCT_NAME = .*/PRODUCT_NAME = cluster-track/m'
rename web/index.html 's/<title>[^<]*<\/title>/<title>cluster-track<\/title>/'
rename web/manifest.json \
  's/"(name|short_name)": "[^"]*"/"$1": "cluster-track"/g'

flutter pub get
flutter analyze || echo "Analyzer reported messages (see above)."
flutter test

echo
echo "Ready. Start the app with:  flutter run"
