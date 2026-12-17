#!/usr/bin/env bash
# Tier 1 instant offline verification gate (Linux/macOS parity with scripts/verify.ps1).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if [ -d "$HOME/.rokit/bin" ]; then
  export PATH="$HOME/.rokit/bin:$PATH"
fi
if [ -d "$HOME/.local/bin" ]; then
  export PATH="$HOME/.local/bin:$PATH"
fi

START_MS="$(python3 -c 'import time; print(int(time.time()*1000))')"
STEP_COUNT=0

fail_step() {
  local step="$1"
  local msg="$2"
  printf 'FAIL [%s]:\n%s\n' "$step" "$msg" >&2
  exit 1
}

run_gate_cli() {
  local step="$1"
  shift
  local out
  if ! out="$("$@" 2>&1)"; then
    fail_step "$step" "$out"
  fi
}

cd "$PROJECT_ROOT"

# 1. UTF-8 BOM guard
STEP_COUNT=$((STEP_COUNT + 1))
python3 - <<'PY' || exit 1
import os, sys
root = os.getcwd()
bom_exts = {'.luau', '.lua', '.json', '.toml', '.yml', '.yaml', '.blink', '.ps1', '.sh', '.md', '.luaurc', '.gitignore', '.gitattributes'}
skip_dirs = {'.git', 'Packages', 'ServerPackages', 'dist', '.tools'}
for dirpath, dirnames, filenames in os.walk(root):
    dirnames[:] = [d for d in dirnames if d not in skip_dirs]
    for fn in filenames:
        ext = os.path.splitext(fn)[1].lower()
        if ext in bom_exts or fn.lower() in bom_exts:
            p = os.path.join(dirpath, fn)
            with open(p, 'rb') as f:
                if f.read(3) == b'\xef\xbb\xbf':
                    rel = os.path.relpath(p, root)
                    print(f"FAIL [utf8-bom]:\nUTF-8 BOM detected in {rel}", file=sys.stderr)
                    sys.exit(1)
PY

# 2. Bare __STUDIO_DEV__ guard across src/ and tests/
STEP_COUNT=$((STEP_COUNT + 1))
python3 - <<'PY' || exit 1
import os, re, sys
root = os.getcwd()
pattern = re.compile(r'\bif\s+__STUDIO_DEV__\s+then\b')
for sub in ('src', 'tests'):
    base = os.path.join(root, sub)
    if not os.path.isdir(base):
        continue
    for dirpath, _, filenames in os.walk(base):
        rel_dir = os.path.relpath(dirpath, root).replace('\\', '/')
        if rel_dir.startswith('src/shared/Generated') or rel_dir.startswith('tests/vendor'):
            continue
        for fn in filenames:
            if fn.endswith(('.luau', '.lua')):
                p = os.path.join(dirpath, fn)
                with open(p, 'r', encoding='utf-8') as f:
                    for idx, line in enumerate(f, 1):
                        if pattern.search(line):
                            rel = os.path.relpath(p, root).replace('\\', '/')
                            print(
                                f"FAIL [studio-dev-guard]:\n{rel}:{idx}: use 'if __STUDIO_DEV__ ~= false and RunService:IsStudio() then' so Studio dev does not evaluate falsy",
                                file=sys.stderr,
                            )
                            sys.exit(1)
PY

# 3. Antigravity plugin manifest link health check
STEP_COUNT=$((STEP_COUNT + 1))
if [ -f "$PROJECT_ROOT/.agents/plugins.json" ]; then
  python3 - <<'PY' || exit 1
import json, os, sys
p = os.path.join(os.getcwd(), '.agents', 'plugins.json')
try:
    with open(p, 'r', encoding='utf-8') as f:
        manifest = json.load(f)
except Exception as exc:
    print(f"FAIL [plugins-link]:\nInvalid JSON in .agents/plugins.json: {exc}", file=sys.stderr)
    sys.exit(1)
entries = manifest.get('entries') or []
if not entries:
    print("FAIL [plugins-link]:\n.agents/plugins.json has no entries", file=sys.stderr)
    sys.exit(1)
for entry in entries:
    ep = str(entry.get('path') or '')
    if not ep.strip() or not os.path.exists(ep):
        print(f"FAIL [plugins-link]:\n.agents/plugins.json path does not exist: '{ep}'", file=sys.stderr)
        sys.exit(1)
    for name in (entry.get('include_only') or []):
        pj = os.path.join(ep, str(name), 'plugin.json')
        if not os.path.exists(pj):
            print(f"FAIL [plugins-link]:\nPlugin '{name}' missing manifest at {pj}", file=sys.stderr)
            sys.exit(1)
PY
else
  echo "[NOTE] .agents/plugins.json not found; skipping local plugin link check."
fi

# 4. Blink IDL freshness check
STEP_COUNT=$((STEP_COUNT + 1))
if [ ! -f "$PROJECT_ROOT/blink.blink" ]; then
  fail_step "blink-freshness" "Missing blink.blink at project root"
fi
BLINK_TMP="$(mktemp -d)"
trap 'rm -rf "$BLINK_TMP"' EXIT
cp "$PROJECT_ROOT/blink.blink" "$BLINK_TMP/blink.blink"
(
  cd "$BLINK_TMP"
  run_gate_cli "blink-freshness" blink blink.blink --yes --quiet
)
for net_name in Client.luau Server.luau Types.luau; do
  gen_path="$BLINK_TMP/src/shared/Generated/Net/$net_name"
  committed_path="$PROJECT_ROOT/src/shared/Generated/Net/$net_name"
  if [ ! -f "$committed_path" ]; then
    fail_step "blink-freshness" "Missing committed $committed_path (run: blink blink.blink --yes)"
  fi
  if ! diff -u <(tr -d '\r' < "$gen_path") <(tr -d '\r' < "$committed_path") >/dev/null; then
    fail_step "blink-freshness" "Stale generated file src/shared/Generated/Net/$net_name (re-run: blink blink.blink --yes)"
  fi
done

# 5. Rojo sourcemap
STEP_COUNT=$((STEP_COUNT + 1))
run_gate_cli "rojo-sourcemap" rojo sourcemap default.project.json --output sourcemap.json --include-non-scripts

# 6. Selene lint
STEP_COUNT=$((STEP_COUNT + 1))
if [ ! -f "$PROJECT_ROOT/roblox.yml" ]; then
  fail_step "selene" "Missing roblox.yml (run: selene generate-roblox-std)"
fi
run_gate_cli "selene" selene src

# 7. StyLua check
STEP_COUNT=$((STEP_COUNT + 1))
run_gate_cli "stylua" stylua --check src tests

# 8. luau-lsp analyze (LuauSolverV2=false locked per Phase 1)
STEP_COUNT=$((STEP_COUNT + 1))
if [ ! -f "$PROJECT_ROOT/.tools/globalTypes.d.luau" ]; then
  fail_step "luau-lsp" "Missing .tools/globalTypes.d.luau"
fi
run_gate_cli "luau-lsp" luau-lsp analyze \
  --flag:LuauSolverV2=false \
  --sourcemap=sourcemap.json \
  --definitions=.tools/globalTypes.d.luau \
  --definitions=types/devkitGlobals.d.luau \
  src

# 9. Lune Frktest unit tests
STEP_COUNT=$((STEP_COUNT + 1))
run_gate_cli "lune-tests" lune run tests/unit/run.luau

# 10. Hot-loop instrumentation & anti-pattern audit
STEP_COUNT=$((STEP_COUNT + 1))
run_gate_cli "audit-hotloops" lune run scripts/perf/audit_hotloops.luau

# 11. Reviewed HQ & backdrop export catalog validation
STEP_COUNT=$((STEP_COUNT + 1))
run_gate_cli "hq-validate" lune run scripts/lobby/hq validate assets/exports/SkyCarrierLobby.rbxm

STEP_COUNT=$((STEP_COUNT + 1))
run_gate_cli "sky-validate" lune run scripts/lobby/sky validate assets/exports/SkyCarrierBackdrop.rbxm

# 12. Offline .rbxl/.rbxm World Audit (requires at least one target)
STEP_COUNT=$((STEP_COUNT + 1))
run_gate_cli "audit-rbxl" lune run scripts/perf/audit_rbxl.luau --require-targets

END_MS="$(python3 -c 'import time; print(int(time.time()*1000))')"
ELAPSED_MS=$((END_MS - START_MS))
echo "PASS: ${STEP_COUNT} verify checks green (${ELAPSED_MS} ms)."
