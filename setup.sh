#!/usr/bin/env bash
# One-command sandbox bootstrap. The cloud sandbox resets between sessions,
# so every session starts with:  ./setup.sh
# Idempotent: skips the download if the binary is already present.
set -euo pipefail

GODOT_VERSION="4.7.2"
GODOT_BIN="Godot_v${GODOT_VERSION}-stable_linux.x86_64"
# Construct the URL directly: the GitHub release API rate-limits
# unauthenticated requests (see docs/project-notes.md, "Known wrinkles").
GODOT_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/${GODOT_BIN}.zip"

cd "$(dirname "$0")"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "==> Downloading Godot ${GODOT_VERSION}"
  curl -fsSL -o godot.zip "$GODOT_URL"
  unzip -q -o godot.zip && rm godot.zip
  chmod +x "$GODOT_BIN"
fi

echo "==> $("./$GODOT_BIN" --headless --version)"

# xvfb is needed for rendered frames; --headless alone renders nothing.
if ! command -v xvfb-run >/dev/null 2>&1; then
  echo "==> Installing xvfb"
  (sudo -n apt-get install -y -qq xvfb || apt-get install -y -qq xvfb) >/dev/null 2>&1 \
    || echo "    (xvfb install failed; screenshots unavailable, tests still run)"
fi

if [[ -f project.godot ]]; then
  echo "==> Importing project"
  "./$GODOT_BIN" --headless --import >/dev/null 2>&1 || true
  echo "==> Ready. Run tests with:  ./$GODOT_BIN --headless res://tests/smoke.tscn"
else
  echo "==> No project.godot yet; Godot is ready."
fi
