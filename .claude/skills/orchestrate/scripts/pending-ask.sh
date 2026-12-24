#!/bin/bash
surface=${1:?usage: pending-ask.sh <surface uuid>}
tty=$(cmux tree --all --json --id-format uuids 2>/dev/null |
  jq -r --arg s "$surface" '[.. | objects | select((.id? // "" | tostring | ascii_downcase) == ($s | ascii_downcase)) | .tty? // empty][0] // empty')
[ -n "$tty" ] || exit 0
for file in "$HOME"/.claude/sessions/*.json; do
  pid=$(jq -r .pid "$file")
  [ "$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')" = "$tty" ] || continue
  session=$(jq -r .sessionId "$file")
  cat "$HOME"/.claude/projects/*/"$session".jsonl 2>/dev/null | jq -cs '
    [.[] | .message?.content? | arrays | .[]] as $c
    | [$c[] | select(.type == "tool_result") | .tool_use_id] as $answered
    | [$c[] | select(.type == "tool_use" and .name == "AskUserQuestion")
       | select(.id as $i | $answered | index($i) | not)] | last
    | select(. != null) | {ask: .input.questions}'
done
