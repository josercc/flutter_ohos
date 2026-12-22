#!/usr/bin/env bash
# Install FlutterPatch OHOS hotfix engine binaries into a community Flutter-OH SDK.
# Does NOT clone private engine source. Downloads zip via engine.flutterpatch.cn.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
META_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

FLUTTER_ROOT="${FLUTTER_ROOT:-}"
VERSION="3.41.9"
PROXY_BASE="${FLUTTER_OHOS_STORAGE_BASE_URL:-${FLUTTER_STORAGE_BASE_URL:-https://engine.flutterpatch.cn}}"
PROXY_BASE="${PROXY_BASE%/}"
FORCE=0

usage() {
  cat <<EOF
Usage: bash scripts/install_engine.sh --flutter-root=/path/to/flutter_flutter [options]

Options:
  --flutter-root=PATH   Community CPF Flutter SDK root (required)
  --version=X.Y.Z       Pin file under versions/ (default: 3.41.9)
  --proxy-base=URL      Engine CDN front door (default: https://engine.flutterpatch.cn)
  --force               Overwrite existing ohos-arm64-release cache
  -h, --help            Show help
EOF
}

for arg in "$@"; do
  case "$arg" in
    --flutter-root=*) FLUTTER_ROOT="${arg#*=}" ;;
    --version=*) VERSION="${arg#*=}" ;;
    --proxy-base=*) PROXY_BASE="${arg#*=}"; PROXY_BASE="${PROXY_BASE%/}" ;;
    --force) FORCE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown arg: $arg" >&2; usage; exit 2 ;;
  esac
done

if [[ -z "$FLUTTER_ROOT" ]]; then
  echo "ERROR: --flutter-root is required" >&2
  usage
  exit 2
fi
FLUTTER_ROOT="$(cd "$FLUTTER_ROOT" && pwd)"
if [[ ! -d "$FLUTTER_ROOT/bin" ]]; then
  echo "ERROR: not a Flutter SDK root: $FLUTTER_ROOT" >&2
  exit 2
fi

PIN="$META_ROOT/versions/${VERSION}.json"
if [[ ! -f "$PIN" ]]; then
  echo "ERROR: missing pin $PIN" >&2
  exit 2
fi

ENGINE_REV="$(python3 -c "import json; print(json.load(open('$PIN'))['engineRev'].strip())")"
ARTIFACT_PATH="$(python3 -c "import json; print(json.load(open('$PIN'))['artifactPath'].strip())")"
EXPECT_SHA="$(python3 -c "import json; print((json.load(open('$PIN')).get('zipSha256') or '').strip())")"

if [[ -z "$ENGINE_REV" || -z "$ARTIFACT_PATH" ]]; then
  echo "ERROR: pin missing engineRev/artifactPath" >&2
  exit 2
fi

CACHE_DIR="$FLUTTER_ROOT/bin/cache/artifacts/engine/ohos-arm64-release"
if [[ -e "$CACHE_DIR/libflutter.so" && "$FORCE" -ne 1 ]]; then
  echo "WARN: $CACHE_DIR already has libflutter.so (pass --force to overwrite)"
fi

TMP="$(mktemp -d)"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

ZIP_URL="$PROXY_BASE/$ARTIFACT_PATH"
ZIP_FILE="$TMP/ohos-arm64-release.zip"

echo "Downloading $ZIP_URL"
# Follow 302 from engine_proxy → CDN
if command -v curl >/dev/null 2>&1; then
  curl -fL --retry 3 -o "$ZIP_FILE" "$ZIP_URL"
else
  wget -O "$ZIP_FILE" "$ZIP_URL"
fi

if [[ -n "$EXPECT_SHA" ]]; then
  ACTUAL="$(shasum -a 256 "$ZIP_FILE" | awk '{print $1}')"
  if [[ "$ACTUAL" != "$EXPECT_SHA" ]]; then
    echo "ERROR: sha256 mismatch" >&2
    echo "  expected: $EXPECT_SHA" >&2
    echo "  actual:   $ACTUAL" >&2
    exit 1
  fi
  echo "OK sha256 $ACTUAL"
else
  echo "WARN: pin zipSha256 empty — skip checksum (fill after publish)"
fi

mkdir -p "$CACHE_DIR"
EXTRACT="$TMP/extract"
mkdir -p "$EXTRACT"
unzip -qo "$ZIP_FILE" -d "$EXTRACT"

# Prefer archive rooted with libflutter.so / *.har / darwin-x64/
if [[ -f "$EXTRACT/libflutter.so" ]]; then
  SRC="$EXTRACT"
elif [[ -f "$EXTRACT/ohos-arm64-release/libflutter.so" ]]; then
  SRC="$EXTRACT/ohos-arm64-release"
else
  echo "ERROR: zip missing libflutter.so" >&2
  find "$EXTRACT" -maxdepth 3 -type f | head -40 >&2
  exit 1
fi

if [[ "$FORCE" -eq 1 ]]; then
  rm -rf "$CACHE_DIR"
  mkdir -p "$CACHE_DIR"
fi

# Copy files without wiping unrelated cache entries unless --force removed dir
cp -R "$SRC"/. "$CACHE_DIR"/

INTERNAL="$FLUTTER_ROOT/bin/internal"
mkdir -p "$INTERNAL"
echo "$ENGINE_REV" > "$INTERNAL/engine.ohos.version"
# Keep a copy of pin for operators
cp "$PIN" "$CACHE_DIR/flutterpatch_ohos_pin.json" 2>/dev/null || true

echo "OK installed into $CACHE_DIR"
echo "OK engine.ohos.version=$ENGINE_REV"
echo "Next: export FLUTTER_OHOS_STORAGE_BASE_URL=$PROXY_BASE"
echo "      use FLUTTER_ROOT=$FLUTTER_ROOT for builds"
