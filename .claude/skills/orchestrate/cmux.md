# Orchestrating in cmux

## Name the session

`/rename` is a user command, so type it into your own terminal:

```bash
cmux send --surface "$CMUX_SURFACE_ID" "/rename <app-name> orchestrator\n"
```

This is the one case where you may send input to your own workspace, even if it is "Bosun".

## Place a stream

Put it in the effort's cmux group, using the same color as the effort's other streams.

## Brief a stream

Nothing extra.

## Message a worker

`cmux send` to the stream's Claude tab.

## List live streams

`cmux workspace list`

## Mute the streams

`scripts/mute-group.sh "<group name>"` silences every workspace in the cmux group except the anchor, including streams added later. Your workspace must be the anchor, or your own notifications are muted too. Undo with `--unmute` when the effort is finished.

## Run the relay

`scripts/relay.sh "<group name>"` prints each new notification, plus an `ask` line with the full questions when that stream is showing an Ask dialog. Notification bodies are truncated; read the stream's screen for the full message.

## Questions from streams

Once the user has answered your copy of an `ask`, enter the answers in the stream's dialog:

1. Run `scripts/pending-ask.sh <surface uuid>` first. If it prints nothing, the user already answered in the stream: send nothing.
2. Type with `cmux send --workspace <ref> --surface <ref> "<text>"`; use `cmux send-key` only for named keys (it rejects digits). Read the screen after each question.
   - Single select: send the option's number. It selects and moves to the next question.
   - Multi select: send each option's number to toggle it, then `send-key right`.
   - Free text: send the number of "Type something else", then the text, then `send-key enter`.
3. After the last question a Submit tab lists the answers. Check that they match the user's, then `send-key enter`. If they don't, go back with `send-key left` and fix them. A dialog with a single question may submit without this tab.
4. Run `scripts/pending-ask.sh` again; no output means the dialog is closed.

If the user dismisses your copy or wants to discuss it, leave the stream's dialog open and tell them it is still waiting.
