#!/bin/bash
here=$(cd "$(dirname "$0")" && pwd)
parent=$(orca worktree current --json | jq -er '.result.worktree.id') || {
  echo "Run this from inside your own Orca workspace" >&2
  exit 1
}
state=$HOME/.local/state/orchestrate
mkdir -p "$state"
seen="$state/orca-$(printf '%s' "$parent" | tr -c 'A-Za-z0-9' '-').seen"
touch "$seen"
while true; do
  children=$(orca worktree show --worktree "id:$parent" --json 2>/dev/null | jq -c '.result.worktree.childWorktreeIds // empty')
  if [ -n "$children" ]; then
    new=$(orca agent list --json 2>/dev/null | jq -c --argjson children "$children" --rawfile seen "$seen" '
      ($seen | split("\n")) as $s
      | .result.agents[]
      | select(.worktreeId as $w | $children | index($w))
      | (.mainAgentState // .state) as $state
      | select($state == "waiting" or $state == "blocked" or $state == "done")
      | {key: "\(.paneKey):\($state):\(.updatedAt)", workspace, title, state: $state,
         orcaSessionId, path: (.worktreeId | sub("^[^:]*::"; "")), said: .lastAssistantMessage}
      | select(.key as $k | $s | index($k) | not)')
    if [ -n "$new" ]; then
      printf '%s\n' "$new" | jq -r .key >> "$seen"
      printf '%s\n' "$new" | jq -c 'del(.key)'
      printf '%s\n' "$new" | jq -r 'select(.state != "done") | .path' | sort -u | while read -r path; do
        "$here/orca-pending.sh" "$path" | jq -c --arg p "$path" '{path: $p, pending: .}'
      done
      exit 0
    fi
  fi
  sleep 3
done
