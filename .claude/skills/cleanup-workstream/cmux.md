# Cleaning up a workstream in cmux

## Identify the workstream

The user will name a workspace by ref (`workspace:17`), by cmux name ("the henchman one"), or by branch. Resolve to:
- The **workspace ref** (e.g. `workspace:17`).
- The **worktree path** (the cwd of the setup tab — grab it with `cmux read-screen` on tab 2, or `cmux list-pane-surfaces --workspace workspace:N` and infer).
- The **branch name** (`git -C <worktree-path> branch --show-current`).

```bash
cmux workspace list                                   # find the workspace
cmux list-pane-surfaces --workspace workspace:N       # see the tabs
git -C <worktree-path> branch --show-current          # confirm branch
```

## Cleanup steps

Once you've decided to proceed:

### Resolve surfaces inline (fast)

Run `cmux list-pane-surfaces --workspace workspace:N` to identify:
- The **Claude surface** (tab 1) — look for the one with a `✳` or whose title matches the task.
- The **setup surface** (tab 2) — the terminal showing the worktree path.

### Then background the destructive work

**Spawn a background agent** (Agent tool, `run_in_background: true`) with the workspace ref, both surface refs, and these steps. Tell the user: **"Cleaning up in the background — I'll notify you when it's done."**

The background agent should:

1. **Halt Claude in tab 1:**
   ```bash
   cmux send --workspace workspace:N --surface surface:CLAUDE "/exit"
   cmux send-key --workspace workspace:N --surface surface:CLAUDE Enter
   sleep 2
   ```

2. **Delete the worktree** from the setup tab (`git delete-worktree` removes the worktree AND the local branch):
   ```bash
   cmux send --workspace workspace:N --surface surface:SETUP "git delete-worktree"
   cmux send-key --workspace workspace:N --surface surface:SETUP Enter
   ```
   Poll `cmux read-screen` until it prints "Worktree removed" and "Deleting branch". RZA is large — allow up to ~60s. If it refused (e.g. uncommitted changes), surface the error; don't retry with `--force`.

3. **Close the workspace:**
   ```bash
   cmux close-workspace --workspace workspace:N
   ```

4. **Report back:** "Cleaned up workspace:N — worktree removed, branch deleted, PR #X merged" (or whatever applied).

## What not to do

- Don't `cmux close-workspace` before deleting the worktree — once the workspace is gone you can't run commands in it.
