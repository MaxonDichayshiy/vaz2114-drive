#!/usr/bin/env bash
set -euo pipefail

GODOT_VERSION="4.4.1"
GODOT_TAG="4.4.1-stable"
BASE_URL="https://github.com/godotengine/godot/releases/download/${GODOT_TAG}"
WORK_DIR="${TMPDIR:-/tmp}/godot-web-build"
BIN_ZIP="${WORK_DIR}/godot.zip"
TPL_ZIP="${WORK_DIR}/templates.tpz"
mkdir -p "$WORK_DIR" "$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"

command -v unzip >/dev/null 2>&1 || { echo "unzip is required" >&2; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }

curl -fL --retry 3 "$BASE_URL/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" -o "$BIN_ZIP"
curl -fL --retry 3 "$BASE_URL/Godot_v${GODOT_VERSION}-stable_export_templates.tpz" -o "$TPL_ZIP"
unzip -oq "$BIN_ZIP" -d "$WORK_DIR"
GODOT_BIN="$(find "$WORK_DIR" -maxdepth 1 -type f -name 'Godot_v*-stable_linux.x86_64' -print -quit)"
[ -n "$GODOT_BIN" ] || { echo "Godot binary not found" >&2; exit 1; }
chmod +x "$GODOT_BIN"

mkdir -p "$WORK_DIR/templates"
unzip -oq "$TPL_ZIP" -d "$WORK_DIR/templates"
[ -d "$WORK_DIR/templates/templates" ] || { echo "Unexpected export-template archive layout" >&2; exit 1; }
cp -a "$WORK_DIR/templates/templates/." "$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable/"

"$GODOT_BIN" --headless --path . --editor --quit
mkdir -p public
"$GODOT_BIN" --headless --path . --export-release "Web" public/index.html
test -s public/index.html
echo "Web export completed: public/index.html"
