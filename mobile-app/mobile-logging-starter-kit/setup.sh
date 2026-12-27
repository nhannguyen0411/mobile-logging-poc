#!/usr/bin/env bash
set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPS_DIR="${POC_APPS_DIR:-$KIT_DIR/apps}"

usage() {
  cat <<'HELP'
Usage:
  bash setup.sh check
  bash setup.sh create android
  bash setup.sh create react-native
  bash setup.sh create flutter
  bash setup.sh apply ios [project-directory]
  bash setup.sh apply android [project-directory]
  bash setup.sh apply react-native [project-directory]
  bash setup.sh apply flutter [project-directory]

iOS: first create NativeIOS with the official Xcode App template; then apply.
Android: use the official Android CLI, or Android Studio Empty Activity and apply.
React Native, Flutter: create invokes their official CLIs and then applies the source.
Default app root: <kit>/apps. To change it set POC_APPS_DIR to an absolute path.
The original screen is backed up before replacement. Existing project folders
are never overwritten by the create command.
HELP
}

die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
require_cmd() { command -v "$1" >/dev/null 2>&1 || die "Missing $1. See README.md."; }
project_name() {
  case "$1" in
    ios) printf '%s\n' NativeIOS ;;
    android) printf '%s\n' NativeAndroid ;;
    react-native) printf '%s\n' ReactNativePoc ;;
    flutter) printf '%s\n' flutter_poc ;;
    *) die "Unknown platform: $1" ;;
  esac
}

check() {
  printf 'App root: %s\n\n' "$APPS_DIR"
  for cmd in xcodebuild xcrun java adb android node npm npx ruby bundle pod flutter; do
    if command -v "$cmd" >/dev/null 2>&1; then
      printf '%-12s %s\n' "$cmd" "$(command -v "$cmd")"
    else
      printf '%-12s %s\n' "$cmd" '(not found in PATH)'
    fi
  done
  printf '\nAndroid Studio GUI is an alternative to the android CLI.\n'
  printf 'This is a PATH inventory, not a full SDK/IDE health check. See README.md.\n'
}

copy_screen() {
  local src="$1" dest="$2" platform="$3"
  [ -f "$src" ] || die "Missing kit file: $src"
  [ -f "$dest" ] || die "Template source not found: $dest"
  if cmp -s "$src" "$dest"; then
    printf 'Already applied: %s\n' "$dest"
    return
  fi
  local backup_dir
  mkdir -p "$APPS_DIR/.poc-backups/$platform"
  backup_dir="$(mktemp -d "$APPS_DIR/.poc-backups/$platform/original.XXXXXXXX")"
  cp -p "$dest" "$backup_dir/"
  cp "$src" "$dest"
  printf 'Applied: %s\nBackup:  %s\n' "$dest" "$backup_dir"
}

apply_screen() {
  local platform="$1" target="$2" main=""
  [ -d "$target" ] || die "Project directory not found: $target. Create the official template first."
  case "$platform" in
    ios)
      [ -d "$target/NativeIOS.xcodeproj" ] || die "Expected NativeIOS.xcodeproj in $target."
      copy_screen "$KIT_DIR/sources/ios/ContentView.swift" "$target/NativeIOS/ContentView.swift" "$platform"
      ;;
    android)
      [ -f "$target/gradlew" ] || die "Expected an Android Gradle project in $target."
      for main in "$target/app/src/main/java/com/example/mobilelogging/android/MainActivity.kt" "$target/app/src/main/kotlin/com/example/mobilelogging/android/MainActivity.kt"; do
        [ -f "$main" ] && break
      done
      [ -f "$main" ] || die "Cannot find MainActivity.kt. Use package/namespace com.example.mobilelogging.android and the Empty Activity (Compose) template."
      copy_screen "$KIT_DIR/sources/android/MainActivity.kt" "$main" "$platform"
      ;;
    react-native)
      [ -f "$target/package.json" ] && [ -d "$target/android" ] && [ -d "$target/ios" ] || die "Expected a bare React Native template."
      grep -q '"react-native-safe-area-context"' "$target/package.json" || die "Modern official React Native template with react-native-safe-area-context required."
      copy_screen "$KIT_DIR/sources/react-native/App.tsx" "$target/App.tsx" "$platform"
      ;;
    flutter)
      [ -f "$target/pubspec.yaml" ] && [ -d "$target/android" ] && [ -d "$target/ios" ] || die "Expected a Flutter mobile app template."
      copy_screen "$KIT_DIR/sources/flutter/main.dart" "$target/lib/main.dart" "$platform"
      ;;
    *) die "Unknown platform: $platform" ;;
  esac
}

create_project() {
  local platform="$1" target="$2"
  [ ! -e "$target" ] || die "$target already exists. Nothing overwritten. If it is a clean template, run apply explicitly."
  case "$platform" in
    ios)
      die "Create NativeIOS in Xcode using File > New > Project > iOS App; then run apply ios."
      ;;
    android)
      require_cmd android
      # Default official template: empty Compose Activity.
      # No --force: never overwrite an existing project.
      android create --name=NativeAndroid \
        --application-id=com.example.mobilelogging.android \
        --namespace=com.example.mobilelogging.android \
        --min-sdk=26 --output="$target"
      ;;
    react-native)
      require_cmd node
      require_cmd npx
      (cd "$APPS_DIR" && npx @react-native-community/cli@latest init ReactNativePoc)
      ;;
    flutter)
      require_cmd flutter
      (cd "$APPS_DIR" && flutter create --empty --platforms=android,ios \
        --org com.example.mobilelogging flutter_poc)
      ;;
    *) die "Unknown platform: $platform" ;;
  esac
  apply_screen "$platform" "$target"
  printf '\nProject ready for local build: %s\n' "$target"
}

case "${1:-help}" in
  help|-h|--help) usage ;;
  check) [ "$#" -eq 1 ] || die "check takes no arguments."; check ;;
  create|apply)
    [ "$#" -ge 2 ] && [ "$#" -le 3 ] || die "Provide one platform (and optional directory for apply)."
    action="$1"
    platform="$2"
    name="$(project_name "$platform")"
    mkdir -p "$APPS_DIR"
    APPS_DIR="$(cd "$APPS_DIR" && pwd)"
    if [ "$action" = create ]; then
      [ "$#" -eq 2 ] || die "create uses the default name; set POC_APPS_DIR to change the parent."
      create_project "$platform" "$APPS_DIR/$name"
    else
      apply_screen "$platform" "${3:-$APPS_DIR/$name}"
    fi
    ;;
  *) usage; die "Unknown action: $1" ;;
esac
