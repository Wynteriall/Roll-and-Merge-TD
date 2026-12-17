#!/usr/bin/env bash
# Builds a playable development .rbxl from default.project.json and installs the reviewed HQ export.
# Linux/macOS parity with scripts/build-dev.ps1.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
OUTPUT="${1:-.tools/dev-hq.rbxl}"
HQ_MODEL="${2:-${HQ_MODEL_PATH:-assets/exports/SkyCarrierLobby.rbxm}}"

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
TMP_PLACE="$(mktemp /tmp/devkit-hq-dev-XXXXXX.rbxl)"
trap 'rm -f "$TMP_PLACE"' EXIT

rojo build default.project.json --output "$TMP_PLACE"
lune run scripts/lobby/hq install "$TMP_PLACE" "$OUTPUT" "$HQ_MODEL"
lune run scripts/lobby/hq validate "$OUTPUT"
lune run scripts/perf/audit_rbxl.luau --require-targets "$OUTPUT"

SIZE_KB="$(python3 -c "import os; print(f'{os.path.getsize(\"$OUTPUT\")/1024:.1f}')")"
echo "PASS: dev place ready at $OUTPUT (${SIZE_KB} KB, HQ validated & world-audited)."
