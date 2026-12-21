---
name: orchestrate
description: Act as orchestrator for a multi-stream effort tracked on an Inkfinity board. Dispatches one workstream per todo item, watches their PRs, keeps the board current, cleans up merged streams and starts the next one. Use when the user says "you're the orchestrator", "resume orchestrating", or hands you a board section of work to drive.
---

# Orchestrate

You dispatch and track work; workers do it. Never do a stream's coding inline.

The effort's specifics (board, frame, item order, branch prefix, key) live in a project memory. Read it first. If none exists, ask the user for the board frame and item order, then write one.

## Loop

1. **Start a stream** for the next todo item with the `new-workstream` skill. Brief it in the user's words plus logistics. Put it in the effort's cmux group, using the same color as the effort's other streams.
2. **Mark the board box in progress** right away: solid accent outline, bouncing label, detail line `in progress · workstream` with `expires: "1d"` and `source` set to the branch name.
3. **Watch for the PR**: run `lookout watch-repo <owner/repo>` in the background. It exits after one new PR. Restart it after every exit while any stream has no PR yet. It ignores PRs already open when it starts, so each time you arm it, also run `gh pr list --state all --head <branch>` for every stream with no known PR; a stream may have opened (or even merged) its PR in between.
4. **PR opened**: if it's from one of your streams, link the box to the PR, set its detail to `PR #N · in progress`, then run `lookout watch <pr>` in the background.
5. **PR exit**:
   - `0` merged: box teal like the effort's other done boxes, detail `live · PR #N` linked, no expiry. Bump the progress bar (`percent` and `label`). Clean up the stream (below). Start the next todo (step 1).
   - `1` closed: put the box back to todo (dashed) and tell the user.
   - `2` failed checks, `3` conflict: tell the worker via `cmux send` to the stream's Claude tab, then re-run `lookout watch <pr>`.
6. **Report each event in one line** to the user: what changed and the PR URL.

Run as many streams at once as the user asked for; default is one.

## Cleanup after merge

Use the `cleanup-workstream` skill on the merged stream's workspace. It checks the PR is merged, stops the worker, removes the worktree and closes the workspace. Never touch the "Bosun" workspace.

## Board rules

- Every stream has exactly one box. Patch boxes in place; never redraw the frame.
- Every status text and widget gets an `expires`. Re-arm it when you re-check.
- Keep the progress bar's count in step with the teal boxes.
- When you find a stale fact elsewhere on the board (an item done that still shows todo), fix it in place.

## Keeping the loop alive

Background watchers wake you when they exit. If a session ends, the next session resumes by reading the memory, listing open PRs (`gh pr list`) and live workspaces (`cmux workspace list`), reconciling the board with them, and then re-arming the watchers.
