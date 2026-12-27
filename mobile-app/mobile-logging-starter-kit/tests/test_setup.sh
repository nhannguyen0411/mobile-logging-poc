#!/usr/bin/env bash
# Offline shell smoke test: fixture projects, not real mobile builds.
set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(mktemp -d)"
trap 'rm -rf "$ROOT"' EXIT
export POC_APPS_DIR="$ROOT/apps"
mkdir -p "$POC_APPS_DIR/NativeIOS/NativeIOS.xcodeproj" "$POC_APPS_DIR/NativeIOS/NativeIOS"
printf 'original SwiftUI template\n' > "$POC_APPS_DIR/NativeIOS/NativeIOS/ContentView.swift"

# Simulate generators to verify our shell workflow without network or toolchains.
mkdir -p "$ROOT/bin"
cat > "$ROOT/bin/android" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == create ]]
out=""
for arg in "$@"; do
  case "$arg" in --output=*) out="${arg#--output=}";; esac
done
[[ -n "$out" ]]
[[ "$*" == *"--min-sdk=26"* ]]
mkdir -p "$out/app/src/main/java/com/example/mobilelogging/android"
touch "$out/gradlew"
echo original > "$out/app/src/main/java/com/example/mobilelogging/android/MainActivity.kt"
FAKE
cat > "$ROOT/bin/npx" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
[[ "$*" == "@react-native-community/cli@latest init ReactNativePoc" ]]
mkdir -p ReactNativePoc/{ios,android}
echo '{"dependencies":{"react-native-safe-area-context":"test"}}' > ReactNativePoc/package.json
echo original > ReactNativePoc/App.tsx
FAKE
cat > "$ROOT/bin/flutter" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
[[ "$*" == "create --empty --platforms=android,ios --org com.example.mobilelogging flutter_poc" ]]
mkdir -p flutter_poc/{ios,android,lib}
echo 'name: flutter_poc' > flutter_poc/pubspec.yaml
echo original > flutter_poc/lib/main.dart
FAKE
# node is only existence checked; no real dependency install in this test.
touch "$ROOT/bin/node"
chmod +x "$ROOT/bin/"*
export PATH="$ROOT/bin:$PATH"

bash "$KIT/setup.sh" apply ios
bash "$KIT/setup.sh" create android
bash "$KIT/setup.sh" create react-native
bash "$KIT/setup.sh" create flutter

cmp "$KIT/sources/ios/ContentView.swift" "$POC_APPS_DIR/NativeIOS/NativeIOS/ContentView.swift"
cmp "$KIT/sources/android/MainActivity.kt" "$POC_APPS_DIR/NativeAndroid/app/src/main/java/com/example/mobilelogging/android/MainActivity.kt"
cmp "$KIT/sources/react-native/App.tsx" "$POC_APPS_DIR/ReactNativePoc/App.tsx"
cmp "$KIT/sources/flutter/main.dart" "$POC_APPS_DIR/flutter_poc/lib/main.dart"

count_before="$(find "$POC_APPS_DIR/.poc-backups" -type f | wc -l | tr -d ' ')"
[[ "$count_before" == 4 ]]
bash "$KIT/setup.sh" apply ios
count_after="$(find "$POC_APPS_DIR/.poc-backups" -type f | wc -l | tr -d ' ')"
[[ "$count_before" == "$count_after" ]]
if bash "$KIT/setup.sh" create android; then
  echo 'FAIL: create overwrote existing project' >&2
  exit 1
fi
cmp "$KIT/sources/android/MainActivity.kt" "$POC_APPS_DIR/NativeAndroid/app/src/main/java/com/example/mobilelogging/android/MainActivity.kt"
echo 'PASS: four screen copies, backup, idempotent apply and overwrite guard. Fake generators only.'
