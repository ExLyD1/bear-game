#!/usr/bin/env bash
# Installs the whole Bear Camp toolchain into .toolchain/. Safe to run again.
# Supports macOS (SPEC.md 5) and Linux cloud machines (SPEC.md 5 Linux notes).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

TOOLCHAIN="$ROOT/.toolchain"
BIN="$TOOLCHAIN/bin"
DOWNLOADS="$TOOLCHAIN/downloads"
GODOT_VERSION="4.7.2"
GODOT_TAG="4.7.2-stable"
OS="$(uname -s)"
ARCH="$(uname -m)"

mkdir -p "$TOOLCHAIN" "$BIN" "$DOWNLOADS"
# Godot must ignore the toolchain folder.
if [[ ! -f "$TOOLCHAIN/.gdignore" ]]; then
  : > "$TOOLCHAIN/.gdignore"
fi

log() { printf '\n== %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

download() {
  local url="$1" dest="$2"
  if [[ -f "$dest" && -s "$dest" ]]; then
    echo "already have $(basename "$dest")"
    return 0
  fi
  echo "downloading $url"
  local tmp="${dest}.part"
  if have curl; then
    curl -L --fail --retry 4 --retry-delay 4 -o "$tmp" "$url"
  else
    wget -O "$tmp" "$url"
  fi
  mv "$tmp" "$dest"
}

need_cmd() {
  if ! have "$1"; then
    echo "missing command: $1" >&2
    exit 1
  fi
}

need_cmd curl
need_cmd unzip
need_cmd tar

# --- system packages on a cloud Linux box ---------------------------------
if [[ "$OS" == "Linux" ]] && have sudo; then
  log "Linux packages Godot, screenshots and Android tools need"
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    unzip zip wget curl ca-certificates \
    libgl1 libglx-mesa0 libegl1 libgles2 libglu1-mesa \
    libx11-6 libxcursor1 libxi6 libxinerama1 libxrandr2 libxkbcommon0 \
    libfontconfig1 libasound2t64 libpulse0 \
    xvfb mesa-vulkan-drivers vulkan-tools \
    openjdk-21-jdk-headless \
    python3 python3-venv python3-pip \
    >/dev/null || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    unzip zip wget curl ca-certificates \
    libgl1 libx11-6 libxcursor1 libxi6 libxinerama1 libxrandr2 \
    libfontconfig1 xvfb mesa-vulkan-drivers \
    >/dev/null
fi

# --- 1. Godot -------------------------------------------------------------
log "Godot ${GODOT_VERSION}"
resolve_godot() {
  local candidate="$1"
  if [[ -z "$candidate" ]]; then
    return 1
  fi
  if [[ -L "$candidate" || -e "$candidate" ]]; then
    local resolved
    resolved="$(readlink -f "$candidate" 2>/dev/null || true)"
    if [[ -n "$resolved" && -x "$resolved" && "$resolved" != "$BIN/godot" ]]; then
      echo "$resolved"
      return 0
    fi
  fi
  return 1
}

GODOT_BIN=""
if have godot && godot --version 2>/dev/null | grep -q "${GODOT_VERSION}"; then
  GODOT_BIN="$(resolve_godot "$(command -v godot)" || true)"
fi
if [[ -z "$GODOT_BIN" ]]; then
  GODOT_BIN="$(resolve_godot "$BIN/godot" || true)"
fi
if [[ -z "$GODOT_BIN" && "$OS" == "Darwin" && -x "/Applications/Godot.app/Contents/MacOS/Godot" ]]; then
  GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
fi
if [[ -z "$GODOT_BIN" ]]; then
  RAW_EXISTING="$(find "$TOOLCHAIN/godot" -maxdepth 3 -type f \( -name 'Godot_v*_linux*' -o -name 'Godot' \) 2>/dev/null | head -n 1 || true)"
  if [[ -n "$RAW_EXISTING" && -x "$RAW_EXISTING" ]]; then
    GODOT_BIN="$RAW_EXISTING"
  fi
fi

if [[ -z "$GODOT_BIN" ]]; then
  if [[ "$OS" == "Linux" ]]; then
    ZIP="$DOWNLOADS/Godot_v${GODOT_TAG}_linux.x86_64.zip"
    download "https://github.com/godotengine/godot/releases/download/${GODOT_TAG}/Godot_v${GODOT_TAG}_linux.x86_64.zip" "$ZIP"
    unzip -o -q "$ZIP" -d "$TOOLCHAIN/godot"
    RAW="$(find "$TOOLCHAIN/godot" -maxdepth 1 -type f -name 'Godot_v*_linux*' | head -n 1)"
    chmod +x "$RAW"
    ln -sfn "$RAW" "$BIN/godot"
    GODOT_BIN="$BIN/godot"
  elif [[ "$OS" == "Darwin" ]]; then
    if [[ "$ARCH" == "arm64" ]]; then
      ZIP="$DOWNLOADS/Godot_v${GODOT_TAG}_macos.universal.zip"
      download "https://github.com/godotengine/godot/releases/download/${GODOT_TAG}/Godot_v${GODOT_TAG}_macos.universal.zip" "$ZIP"
    else
      ZIP="$DOWNLOADS/Godot_v${GODOT_TAG}_macos.universal.zip"
      download "https://github.com/godotengine/godot/releases/download/${GODOT_TAG}/Godot_v${GODOT_TAG}_macos.universal.zip" "$ZIP"
    fi
    unzip -o -q "$ZIP" -d "$TOOLCHAIN/godot"
    GODOT_BIN="$TOOLCHAIN/godot/Godot.app/Contents/MacOS/Godot"
    ln -sfn "$GODOT_BIN" "$BIN/godot"
  else
    echo "unsupported OS: $OS" >&2
    exit 1
  fi
else
  if [[ "$GODOT_BIN" != "$BIN/godot" ]]; then
    ln -sfn "$GODOT_BIN" "$BIN/godot"
  fi
fi
export PATH="$BIN:$PATH"
export GODOT="$BIN/godot"
"$GODOT" --version

# --- 2. Export templates --------------------------------------------------
log "Export templates"
if [[ "$OS" == "Darwin" ]]; then
  TEMPLATES_DIR="$HOME/Library/Application Support/Godot/export_templates/${GODOT_VERSION}.stable"
else
  TEMPLATES_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"
fi
mkdir -p "$TEMPLATES_DIR"
if [[ ! -f "$TEMPLATES_DIR/android_debug.apk" || ! -f "$TEMPLATES_DIR/web_nothreads_release.zip" && ! -f "$TEMPLATES_DIR/web_release.zip" ]]; then
  TPZ="$DOWNLOADS/Godot_v${GODOT_TAG}_export_templates.tpz"
  download "https://github.com/godotengine/godot/releases/download/${GODOT_TAG}/Godot_v${GODOT_TAG}_export_templates.tpz" "$TPZ"
  TMP_TPL="$TOOLCHAIN/templates-unpack"
  rm -rf "$TMP_TPL"
  mkdir -p "$TMP_TPL"
  unzip -o -q "$TPZ" -d "$TMP_TPL"
  if [[ -d "$TMP_TPL/templates" ]]; then
    cp -R "$TMP_TPL/templates/." "$TEMPLATES_DIR/"
  else
    cp -R "$TMP_TPL/." "$TEMPLATES_DIR/"
  fi
  rm -rf "$TMP_TPL"
fi
ls "$TEMPLATES_DIR" | head
test -f "$TEMPLATES_DIR/android_debug.apk"
test -f "$TEMPLATES_DIR/version.txt"

# --- 3. JDK ---------------------------------------------------------------
log "JDK"
if [[ -z "${JAVA_HOME:-}" ]]; then
  if [[ "$OS" == "Darwin" ]]; then
    if /usr/libexec/java_home >/dev/null 2>&1; then
      JAVA_HOME="$(/usr/libexec/java_home)"
    fi
  else
    if [[ -d /usr/lib/jvm/java-21-openjdk-amd64 ]]; then
      JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
    elif [[ -d /usr/lib/jvm/java-17-openjdk-amd64 ]]; then
      JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"
    elif have java; then
      JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
    fi
  fi
fi
if [[ -z "${JAVA_HOME:-}" || ! -x "${JAVA_HOME}/bin/java" ]]; then
  log "Downloading Temurin JDK 17 into .toolchain/jdk"
  if [[ "$OS" == "Linux" ]]; then
    JDK_URL="https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse"
  else
    JDK_URL="https://api.adoptium.net/v3/binary/latest/17/ga/mac/aarch64/jdk/hotspot/normal/eclipse"
  fi
  JDK_TAR="$DOWNLOADS/jdk17.tar.gz"
  download "$JDK_URL" "$JDK_TAR"
  rm -rf "$TOOLCHAIN/jdk"
  mkdir -p "$TOOLCHAIN/jdk"
  tar -xzf "$JDK_TAR" -C "$TOOLCHAIN/jdk" --strip-components=1
  JAVA_HOME="$TOOLCHAIN/jdk"
  if [[ "$OS" == "Darwin" && -d "$TOOLCHAIN/jdk/Contents/Home" ]]; then
    JAVA_HOME="$TOOLCHAIN/jdk/Contents/Home"
  fi
fi
export JAVA_HOME
export PATH="$JAVA_HOME/bin:$PATH"
java -version

# --- 4. Android SDK -------------------------------------------------------
log "Android SDK"
ANDROID_SDK="$TOOLCHAIN/android-sdk"
CMDLINE="$ANDROID_SDK/cmdline-tools/latest"
if [[ ! -x "$CMDLINE/bin/sdkmanager" ]]; then
  if [[ "$OS" == "Linux" ]]; then
    SDK_ZIP="$DOWNLOADS/commandlinetools-linux.zip"
    download "https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip" "$SDK_ZIP"
  else
    SDK_ZIP="$DOWNLOADS/commandlinetools-mac.zip"
    download "https://dl.google.com/android/repository/commandlinetools-mac-11076708_latest.zip" "$SDK_ZIP"
  fi
  rm -rf "$ANDROID_SDK/cmdline-tools"
  mkdir -p "$ANDROID_SDK/cmdline-tools"
  unzip -o -q "$SDK_ZIP" -d "$ANDROID_SDK/cmdline-tools"
  # The zip unpacks as cmdline-tools/, we need cmdline-tools/latest/.
  if [[ -d "$ANDROID_SDK/cmdline-tools/cmdline-tools" ]]; then
    mv "$ANDROID_SDK/cmdline-tools/cmdline-tools" "$CMDLINE"
  fi
fi
export ANDROID_HOME="$ANDROID_SDK"
export ANDROID_SDK_ROOT="$ANDROID_SDK"
export PATH="$CMDLINE/bin:$ANDROID_SDK/platform-tools:$PATH"
yes | sdkmanager --sdk_root="$ANDROID_SDK" --licenses >/dev/null || true
sdkmanager --sdk_root="$ANDROID_SDK" "platform-tools" "build-tools;36.0.0" "platforms;android-36"
# apksigner lives under build-tools; keep a stable copy on PATH.
BT="$(ls -d "$ANDROID_SDK/build-tools"/* | sort | tail -n 1)"
ln -sfn "$BT/apksigner" "$BIN/apksigner"
ln -sfn "$ANDROID_SDK/platform-tools/adb" "$BIN/adb"
"$BIN/apksigner" --version || true

# --- 5. Godot editor settings --------------------------------------------
log "Godot editor settings"
if [[ "$OS" == "Darwin" ]]; then
  EDITOR_DIR="$HOME/Library/Application Support/Godot"
else
  EDITOR_DIR="$HOME/.config/godot"
fi
mkdir -p "$EDITOR_DIR"
SETTINGS="$EDITOR_DIR/editor_settings-4.7.tres"
if [[ -f "$SETTINGS" ]]; then
  cp "$SETTINGS" "$SETTINGS.bak.$(date +%s)"
fi
# Create a settings file if Godot has not written one yet.
if [[ ! -f "$SETTINGS" ]]; then
  cat > "$SETTINGS" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "${JAVA_HOME}"
export/android/android_sdk_path = "${ANDROID_SDK}"
EOF
else
  python3 - "$SETTINGS" "$JAVA_HOME" "$ANDROID_SDK" <<'PY'
import pathlib, re, sys
path, java, sdk = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
text = path.read_text()
def upsert(src, key, value):
    line = f'{key} = "{value}"'
    pat = re.compile(rf'^{re.escape(key)}\s*=\s*.*$', re.M)
    if pat.search(src):
        return pat.sub(line, src)
    if "[resource]" in src:
        return src.replace("[resource]", "[resource]\n" + line, 1)
    return src + "\n" + line + "\n"
text = upsert(text, "export/android/java_sdk_path", java)
text = upsert(text, "export/android/android_sdk_path", sdk)
path.write_text(text)
PY
fi
grep -E 'java_sdk_path|android_sdk_path' "$SETTINGS" || true

# Debug keystore: Godot creates one on first export. Pre-create a local one so
# headless export never waits on a missing key.
KEYSTORE="$EDITOR_DIR/debug.keystore"
if [[ ! -f "$KEYSTORE" ]]; then
  KEYSTORE="$TOOLCHAIN/debug.keystore"
fi
if [[ ! -f "$TOOLCHAIN/debug.keystore" ]]; then
  keytool -genkeypair -keystore "$TOOLCHAIN/debug.keystore" -storepass android \
    -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null
fi

# --- 6. Python 3.13 + Blender (bpy) --------------------------------------
log "Python 3.13 and bpy"
if [[ ! -x "$BIN/uv" ]]; then
  curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR="$BIN" UV_NO_MODIFY_PATH=1 sh
fi
export PATH="$BIN:$PATH"
uv python install 3.13
if [[ ! -x "$TOOLCHAIN/venv/bin/python" ]]; then
  uv venv "$TOOLCHAIN/venv" --python 3.13
fi
uv pip install --python "$TOOLCHAIN/venv/bin/python" "bpy==5.3.1" numpy pillow
"$TOOLCHAIN/venv/bin/python" -c "import bpy, numpy, PIL; print('bpy', bpy.app.version_string)"

# --- env helper -----------------------------------------------------------
cat > "$TOOLCHAIN/env.sh" <<EOF
# Source this file: . .toolchain/env.sh
export PATH="$BIN:$JAVA_HOME/bin:$ANDROID_SDK/platform-tools:$PATH"
export GODOT="$BIN/godot"
export JAVA_HOME="$JAVA_HOME"
export ANDROID_HOME="$ANDROID_SDK"
export ANDROID_SDK_ROOT="$ANDROID_SDK"
export BEAR_CAMP_PYTHON="$TOOLCHAIN/venv/bin/python"
EOF

log "Versions"
echo "os: $OS $ARCH"
echo -n "godot: "; "$GODOT" --version
echo -n "java: "; java -version 2>&1 | head -n 1
echo -n "adb: "; "$ANDROID_SDK/platform-tools/adb" version | head -n 1
echo -n "apksigner: "; "$BIN/apksigner" --version
echo -n "python: "; "$TOOLCHAIN/venv/bin/python" --version
echo -n "bpy: "; "$TOOLCHAIN/venv/bin/python" -c "import bpy; print(bpy.app.version_string)"
echo "templates: $TEMPLATES_DIR"
echo "setup complete"
