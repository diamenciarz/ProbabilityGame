#!/usr/bin/env bash
# Parses every project GDScript (outside addons/) with warnings-as-errors.
# Untyped declarations are errors (see [debug] in project.godot), so this fails
# on any missing static type. Usage: tools/check_scripts.sh [path/to/godot]
set -euo pipefail
GODOT="${1:-${GODOT:-godot}}"
cd "$(dirname "$0")/.."
status=0
while IFS= read -r -d '' file; do
  if ! out=$("$GODOT" --headless --check-only -s "$file" 2>&1); then
    echo "FAIL $file"
    echo "$out" | grep -E "ERROR|WARNING" || echo "$out"
    status=1
  elif echo "$out" | grep -qE "SCRIPT ERROR|WARNING:"; then
    echo "WARN $file"
    echo "$out" | grep -E "ERROR|WARNING"
    status=1
  else
    echo "ok   $file"
  fi
done < <(find . -name '*.gd' -not -path './addons/*' -not -path './.godot/*' -print0 | sort -z)
exit $status
