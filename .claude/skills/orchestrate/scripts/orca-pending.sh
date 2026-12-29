#!/bin/bash
path=${1:?usage: orca-pending.sh <worktree path>}
for file in "$HOME"/.claude/sessions/*.json; do
  IFS=$'\t' read -r pid session name < <(jq -r --arg p "$path" '
    select(.cwd == $p or (.cwd | startswith($p + "/"))) | [.pid, .sessionId, .name // ""] | @tsv' "$file" 2>/dev/null)
  [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null || continue
  cat "$HOME"/.claude/projects/*/"$session".jsonl 2>/dev/null | jq -cs --arg name "$name" '
    [.[] | .message?.content? | arrays | .[]] as $c
    | [$c[] | select(.type == "tool_result") | .tool_use_id] as $answered
    | $c[] | select(.type == "tool_use")
    | select(.id as $i | $answered | index($i) | not)
    | {session: $name, tool: .name, input}'
done
