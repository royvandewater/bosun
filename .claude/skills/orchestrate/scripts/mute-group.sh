#!/bin/bash
set -euo pipefail
group=${1:?usage: mute-group.sh <group name> [--unmute]}
file=$HOME/.config/cmux/muted-groups.json
[ -f "$file" ] || echo '[]' > "$file"
if [ "${2:-}" = "--unmute" ]; then
  filter='map(select(. != $g))'
else
  filter='(. + [$g]) | unique'
fi
updated=$(jq -c --arg g "$group" "$filter" "$file")
printf '%s\n' "$updated" | tee "$file"
