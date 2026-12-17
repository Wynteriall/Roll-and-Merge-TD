#!/usr/bin/env bash
# Processes src/ with Darklua (__STUDIO_DEV__ = false) into dist/ and builds dist/release.rbxl.
# Linux/macOS parity with scripts/build-release.ps1.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DIST_DIR="$PROJECT_ROOT/dist"
SCRIPTS_RBXL="$DIST_DIR/release-scripts.rbxl"
SKY_RBXL="$DIST_DIR/release-sky.rbxl"
OUT_RBXL="$DIST_DIR/release.rbxl"
HQ_MODEL="${1:-${HQ_MODEL_PATH:-assets/exports/SkyCarrierLobby.rbxm}}"
BACKDROP_MODEL="${2:-${BACKDROP_MODEL_PATH:-assets/exports/SkyCarrierBackdrop.rbxm}}"

if [ -d "$HOME/.rokit/bin" ]; then
  export PATH="$HOME/.rokit/bin:$PATH"
fi
if [ -d "$HOME/.local/bin" ]; then
  export PATH="$HOME/.local/bin:$PATH"
fi

cd "$PROJECT_ROOT"
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

darklua process --config darklua.release.json src dist

# Verify dev-only Studio markers were completely stripped from dist/ and validation survived
python3 - <<'PY' || exit 1
import os, sys
dist = os.path.join(os.getcwd(), 'dist')
markers = ['__StudioServerBridge', '__StudioClientBridge', 'DevkitPerfHudGui', '__DevkitUiStoryPreview']
for dirpath, _, filenames in os.walk(dist):
    for fn in filenames:
        if fn.endswith('.luau'):
            p = os.path.join(dirpath, fn)
            with open(p, 'r', encoding='utf-8') as f:
                txt = f.read()
            for marker in markers:
                if marker in txt:
                    rel = os.path.relpath(p, os.getcwd())
                    print(f"FAIL [strip-check]: dev marker '{marker}' remained in {rel}", file=sys.stderr)
                    sys.exit(1)

for val_rel in ('dist/server/LobbyWorldSelection.luau', 'dist/server/LobbyBackdrop.luau'):
    with open(val_rel, 'r', encoding='utf-8') as f:
        if 'error(' not in f.read():
            print(f"FAIL [validation-check]: {val_rel} lost runtime error() validation after Darklua", file=sys.stderr)
            sys.exit(1)
PY

rojo build build.project.json --output "$SCRIPTS_RBXL"
lune run scripts/lobby/sky install "$SCRIPTS_RBXL" "$SKY_RBXL" "$BACKDROP_MODEL"
lune run scripts/lobby/hq install "$SKY_RBXL" "$OUT_RBXL" "$HQ_MODEL"
rm -f "$SCRIPTS_RBXL" "$SKY_RBXL"
lune run scripts/lobby/sky validate "$OUT_RBXL"
lune run scripts/lobby/hq validate "$OUT_RBXL"
lune run scripts/perf/audit_rbxl.luau --require-targets "$OUT_RBXL"

SIZE_KB="$(python3 -c "import os; print(f'{os.path.getsize(\"$OUT_RBXL\")/1024:.1f}')")"
echo "PASS: release build ready at dist/release.rbxl (${SIZE_KB} KB, dev harnesses stripped, backdrop + HQ validated & world-audited)."
