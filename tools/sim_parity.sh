#!/usr/bin/env bash
# Byte-compare sim_runner output for seed 42 against the parent commit.
#
# Generates the baseline by running sim_runner on the parent (SIM_BASE, or the
# merge-base of HEAD and origin/main, or HEAD^), then runs the same command on
# the current tree, including uncommitted work, and diffs the JSON.
#
# Usage: tools/sim_parity.sh [path-to-godot]
#   SIM_FIGHTS  default 3 (the CI smoke size)
#   SIM_SEED    default 42
#   SIM_BASE    commit to generate the baseline from
#   SIM_IGNORE_KEYS  comma-separated JSON keys dropped from both outputs before
#               comparing, for a change that removes result fields
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
GODOT="${1:-${GODOT:-godot}}"
FIGHTS="${SIM_FIGHTS:-3}"
SEED="${SIM_SEED:-42}"

if [[ -n "${SIM_BASE:-}" ]]; then
  BASE="$SIM_BASE"
elif git rev-parse --verify origin/main >/dev/null 2>&1; then
  BASE="$(git merge-base HEAD origin/main)"
else
  BASE="$(git rev-parse 'HEAD^')"
fi
if [[ "$BASE" == "$(git rev-parse HEAD)" ]]; then
  BASE="$(git rev-parse 'HEAD^')"
fi

tmp="$(mktemp -d)"
cleanup() {
  git worktree remove --force "$tmp/parent" >/dev/null 2>&1 || true
  git worktree prune >/dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap cleanup EXIT

echo "sim_parity: baseline ${BASE}"
git worktree add --detach "$tmp/parent" "$BASE" >/dev/null

echo "sim_parity: importing parent"
if ! "$GODOT" --headless --path "$tmp/parent" --import >"$tmp/import.log" 2>&1; then
  echo "sim_parity: parent import failed" >&2
  tail -40 "$tmp/import.log" >&2
  exit 1
fi

echo "sim_parity: parent sim --fights ${FIGHTS} --seed ${SEED}"
"$GODOT" --headless --path "$tmp/parent" -s tools/sim_runner.gd -- \
  --fights "$FIGHTS" --seed "$SEED" --out "$tmp/parent.json"

echo "sim_parity: current sim --fights ${FIGHTS} --seed ${SEED}"
"$GODOT" --headless --path "$ROOT" -s tools/sim_runner.gd -- \
  --fights "$FIGHTS" --seed "$SEED" --out "$tmp/current.json"

if [[ -n "${SIM_IGNORE_KEYS:-}" ]]; then
  for side in parent current; do
    python3 - "$tmp/$side.json" "$SIM_IGNORE_KEYS" <<'PY'
import json, sys
path, keys = sys.argv[1], set(sys.argv[2].split(","))
def strip(v):
    if isinstance(v, dict):
        return {k: strip(x) for k, x in v.items() if k not in keys}
    if isinstance(v, list):
        return [strip(x) for x in v]
    return v
with open(path) as f:
    data = strip(json.load(f))
with open(path, "w") as f:
    json.dump(data, f, indent=1)
PY
  done
fi

if cmp -s "$tmp/parent.json" "$tmp/current.json"; then
  echo "sim_parity: byte-identical ($(wc -c < "$tmp/current.json") bytes)"
  exit 0
fi
echo "sim_parity: output differs" >&2
diff -u "$tmp/parent.json" "$tmp/current.json" | head -200 >&2
exit 1
