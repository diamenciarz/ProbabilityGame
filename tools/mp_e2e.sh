#!/usr/bin/env bash
# End-to-end multiplayer check on 127.0.0.1: a host and N clients join through the
# lobby, walk their Roads at Dusk in parallel, auto-play a whole Night, compare
# state hashes at every fight end, save, reload and rejoin.
# Usage: tools/mp_e2e.sh [path/to/godot] [client counts...]
# Default counts: 2 3 4. CI runs "tools/mp_e2e.sh godot 2".
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:-${GODOT:-godot}}"
shift || true
COUNTS=("$@")
[[ ${#COUNTS[@]} -eq 0 ]] && COUNTS=(2 3 4)
status=0
port=36500
for n in "${COUNTS[@]}"; do
  echo "== $n clients =="
  if ! timeout 900 "$GODOT" --headless -s tools/mp_e2e.gd -- --clients "$n" --port "$port"; then
    echo "mp_e2e: $n clients FAILED"
    status=1
  fi
  port=$((port + 10))
done
exit $status
