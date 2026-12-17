#!/usr/bin/env bash
# Builds a playable development .rbxl from default.project.json and installs the reviewed backdrop + HQ exports.
# Linux/macOS parity with scripts/build-dev.ps1.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
OUTPUT="${1:-.tools/dev-hq.rbxl}"
HQ_MODEL="${2:-${HQ_MODEL_PATH:-assets/exports/SkyCarrierLobby.rbxm}}"
BACKDROP_MODEL="${3:-${BACKDROP_MODEL_PATH:-assets/exports/SkyCarrierBackdrop.rbxm}}"

if [ -d "$HOME/.rokit/bin" ]; then
  export PATH="$HOME/.rokit/bin:$PATH"
fi
if [ -d "$HOME/.local/bin" ]; then
  export PATH="$HOME/.local/bin:$PATH"
fi

cd "$PROJECT_ROOT"

if [ -e "$OUTPUT" ]; then
  echo "FAIL [build-dev]: output path already exists: $OUTPUT (choose a fresh path so designer work is never overwritten)" >&2
  exit 1
fi

mkdir -p "$(dirname "$OUTPUT")"
TMP_SCRIPTS="$(mktemp /tmp/devkit-hq-scripts-XXXXXX.rbxl)"
TMP_SKY="$(mktemp /tmp/devkit-hq-sky-XXXXXX.rbxl)"
rm -f "$TMP_SKY"
trap 'rm -f "$TMP_SCRIPTS" "$TMP_SKY"' EXIT

rojo build default.project.json --output "$TMP_SCRIPTS"
lune run scripts/lobby/sky install "$TMP_SCRIPTS" "$TMP_SKY" "$BACKDROP_MODEL"
lune run scripts/lobby/hq install "$TMP_SKY" "$OUTPUT" "$HQ_MODEL"
lune run scripts/lobby/sky validate "$OUTPUT"
lune run scripts/lobby/hq validate "$OUTPUT"
lune run scripts/perf/audit_rbxl.luau --require-targets "$OUTPUT"

SIZE_KB="$(python3 -c "import os; print(f'{os.path.getsize(\"$OUTPUT\")/1024:.1f}')")"
echo "PASS: dev place ready at $OUTPUT (${SIZE_KB} KB, backdrop + HQ validated & world-audited)."
