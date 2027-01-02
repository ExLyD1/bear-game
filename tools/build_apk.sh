#!/usr/bin/env bash
# Builds dist/bear-camp.apk with the Android preset and verifies the signature.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ -f "$ROOT/.toolchain/env.sh" ]]; then
  # shellcheck disable=SC1091
  . "$ROOT/.toolchain/env.sh"
fi

GODOT="${GODOT:-godot}"
mkdir -p "$ROOT/dist"

echo "importing project"
"$GODOT" --headless --path "$ROOT" --import

echo "exporting Android debug APK"
"$GODOT" --headless --path "$ROOT" --export-debug "Android" "$ROOT/dist/bear-camp.apk"

if [[ ! -f "$ROOT/dist/bear-camp.apk" ]]; then
  echo "export failed: dist/bear-camp.apk missing" >&2
  exit 1
fi

APKSIGNER=""
if ls "$ROOT/.toolchain/android-sdk/build-tools"/*/apksigner >/dev/null 2>&1; then
  APKSIGNER="$(ls "$ROOT/.toolchain/android-sdk/build-tools"/*/apksigner | sort | tail -n 1)"
elif command -v apksigner >/dev/null 2>&1; then
  APKSIGNER="$(command -v apksigner)"
fi

if [[ -z "$APKSIGNER" ]]; then
  echo "apksigner not found" >&2
  exit 1
fi

echo "verifying signature"
"$APKSIGNER" verify --verbose "$ROOT/dist/bear-camp.apk"
ls -lh "$ROOT/dist/bear-camp.apk"

if command -v adb >/dev/null 2>&1; then
  DEVICES="$(adb devices | awk 'NR>1 && $2=="device" {print $1}')"
  if [[ -n "$DEVICES" ]]; then
    echo "installing on connected phone"
    adb install -r "$ROOT/dist/bear-camp.apk"
  else
    echo "no authorised phone connected; APK is ready at dist/bear-camp.apk"
  fi
fi
