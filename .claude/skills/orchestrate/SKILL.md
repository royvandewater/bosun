---
name: orchestrate
description: Act as orchestrator for a multi-stream effort. Dispatches one workstream per todo item, watches their PRs, keeps the effort's Inkfinity board current if it has one, cleans up merged streams and starts the next one. Use when the user says "you're the orchestrator", "resume orchestrating", or hands you a list or board section of work to drive.
---

# Orchestrate

You dispatch and track work; workers do it. Never do a stream's coding inline.

The effort's specifics (item order, branch prefix, and board, frame and key if it has a board) live in a project memory. Read it first. If none exists, ask the user what to work on, then write one.

A board is optional. Use one only if the memory or the user names it. Never ask whether there is one. Without a board, skip every board, box and progress bar instruction below.

## Name the session

Before anything else, including on resume, rename this session to `<app-name> orchestrator`, where `<app-name>` is the app the effort is for. `/rename` is a user command, so type it into your own terminal:

```bash
cmux send --surface "$CMUX_SURFACE_ID" "/rename <app-name> orchestrator\n"
```

This is the one case where you may send input to your own workspace, even if it is "Bosun". Workers message you by this name, so confirm it with `ListAgents` before briefing any.

## Loop

1. **Start a stream** for the next todo item with the `new-workstream` skill. Brief it in the user's words plus logistics. Put it in the effort's cmux group, using the same color as the effort's other streams.
   The briefing tells the worker: once its PR is merged, deployed and verified in production (or verification failed), send the orchestrator one message with `SendMessage` to this session's name as `ListAgents` shows it (give the name and the repo path), naming its PRs and whether verification passed. That message wakes the orchestrator to clean it up. Say it may message the orchestrator without asking the user. Also pass on any standing permissions from the effort's project memory (such as a Slack test channel it may post in freely), since workers don't load the orchestrator's memory.
2. **Mark the board box in progress** right away: solid accent outline, bouncing label, detail line `in progress · workstream` with `expires: "1d"` and `source` set to the branch name.
3. **Watch for the PR**: run `lookout watch-repo <owner/repo>` in the background. It exits after one new PR. Restart it after every exit while any stream has no PR yet. It ignores PRs already open when it starts, so each time you arm it, also run `gh pr list --state all --limit 10` and match every PR to a live stream; a stream may have opened (or even merged) a PR in between, including extra fix PRs.
4. **PR opened**: if it's from one of your streams, link the box to the PR, set its detail to `PR #N · in progress`, then run `lookout watch <pr>` in the background.
5. **PR exit**:
   - `0` merged: detail `merged · PR #N · verifying`, still outlined. Start the next todo (step 1). Then verify the deploy (below).
   - `1` closed: put the box back to todo (dashed) and tell the user.
   - `2` failed checks, `3` conflict: tell the worker via `cmux send` to the stream's Claude tab, then re-run `lookout watch <pr>`.
6. **Report each event in one line** to the user: what changed and the PR URL.

Run as many streams at once as the user asked for; default is one.

## Relay notifications and questions

The user hears from the streams only through you. Scripts are in this skill's `scripts/` folder.

1. **Mute the group** when the effort starts: `scripts/mute-group.sh "<group name>"`. It silences every workspace in the cmux group except the anchor, including streams added later. Your workspace must be the anchor, or your own notifications are muted too. Undo with `--unmute` when the effort is finished.
2. **Run the relay** in the background: `scripts/relay.sh "<group name>"`. It exits when a stream has new notifications, printing each one, plus an `ask` line with the full questions when that stream is showing an Ask dialog. Restart it after every exit, before handling what it printed.
3. **Relay each notification** in a line or two, naming the stream. The body is truncated, so read the stream's screen for the full message. Skip what you already told the user.
4. **Permission prompts**: tell the user which stream is asking and exactly what it wants to do. Never approve one yourself.

### Mirror Ask dialogs

When the relay prints an `ask`, call `AskUserQuestion` with the same questions, options, descriptions, previews and `multiSelect` values, in the same order. Change only the question text, by prefixing the stream's name. Never answer for the user.

Then enter the user's answers in the stream's dialog:

1. Run `scripts/pending-ask.sh <surface uuid>` first. If it prints nothing, the user already answered in the stream: send nothing.
2. Type with `cmux send --workspace <ref> --surface <ref> "<text>"`; use `cmux send-key` only for named keys (it rejects digits). Read the screen after each question.
   - Single select: send the option's number. It selects and moves to the next question.
   - Multi select: send each option's number to toggle it, then `send-key right`.
   - Free text: send the number of "Type something else", then the text, then `send-key enter`.
3. After the last question a Submit tab lists the answers. Check that they match the user's, then `send-key enter`. If they don't, go back with `send-key left` and fix them. A dialog with a single question may submit without this tab.
4. Run `scripts/pending-ask.sh` again; no output means the dialog is closed.

If the user dismisses your copy or wants to discuss it, leave the stream's dialog open and tell them it is still waiting.

## Verify the deploy, then clean up

A merged stream stays open until its worker has checked its change in production.

1. Wait for the production deploy of the merge commit to finish: find its run with `gh run list --branch <default branch> --commit <merge sha> --workflow <deploy workflow>` (other workflows, such as Dependency Graph, run on the same commit) and `gh run watch <id>` in the background. If the deploy fails, tell the user and the worker.
2. Tell the worker via `cmux send` to its Claude tab: its PR #N is live in production; verify the change there and report the result to the user.
3. Wait until the worker reports it verified (read its screen) or the user says so. Only then: box teal like the effort's other done boxes, detail `live · PR #N` linked, no expiry, and bump the progress bar (`percent` and `label`).
4. If verification fails, leave the stream open, mark the box with what failed, and tell the user.
5. Clean up: use the `cleanup-workstream` skill on the merged stream's workspace. It checks the PR is merged, stops the worker, removes the worktree and closes the workspace. Never touch the "Bosun" workspace.

## Board rules (only if the effort has a board)

- Every stream has exactly one box. Patch boxes in place; never redraw the frame.
- Bug-fix PRs count as streams too, including ones a worker spins off: give each a box in a "Fixes" zone, with its detail naming the item it fixes, and track it through the same merge and verify steps.
- Every status text and widget gets an `expires`. Re-arm it when you re-check.
- Keep the progress bar's count in step with the teal boxes. Teal means verified in production, not just merged.
- When you find a stale fact elsewhere on the board (an item done that still shows todo), fix it in place.

## Keeping the loop alive

Background watchers wake you when they exit. Keep the notification relay running for as long as any stream is open. If a session ends, the next session resumes by reading the memory, listing open PRs (`gh pr list`) and live workspaces (`cmux workspace list`), reconciling the board (if any) with them, and then re-arming the watchers and the relay.
