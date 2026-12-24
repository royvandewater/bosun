#!/bin/bash
group=${1:?usage: relay.sh <group name>}
here=$(cd "$(dirname "$0")" && pwd)
state=$HOME/.local/state/orchestrate
mkdir -p "$state"
seen="$state/$(printf '%s' "$group" | tr -c 'A-Za-z0-9\n' '-').seen"
touch "$seen"
while true; do
  members=$(cmux workspace-group list --json --id-format uuids 2>/dev/null |
    jq -c --arg g "$group" '[.groups[] | select(.name == $g) | .anchor_workspace_id as $a | .member_workspace_ids[] | select(. != $a)]')
  if [ -n "$members" ]; then
    new=$(cmux list-notifications --json 2>/dev/null | jq -c --argjson m "$members" --rawfile seen "$seen" '
      ($seen | split("\n")) as $s
      | (if type == "array" then . else .notifications end)[]
      | select(.workspace_id as $w | $m | index($w))
      | select(.id as $i | $s | index($i) | not)
      | {id, created_at, title, body, workspace_id, surface_id}')
    if [ -n "$new" ]; then
      printf '%s\n' "$new" | jq -r .id >> "$seen"
      printf '%s\n' "$new"
      printf '%s\n' "$new" | jq -r .surface_id | sort -u | while read -r surface; do
        "$here/pending-ask.sh" "$surface" | jq -c --arg s "$surface" '{surface_id: $s} + .'
      done
      exit 0
    fi
  fi
  sleep 3
done
