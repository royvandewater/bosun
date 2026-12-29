# Cleaning up a workstream in Orca

## Identify the workstream

The user will name a workspace by display name, branch, or repo. Find it with:

```bash
orca worktree ps --json | jq '.result.worktrees[] | {worktreeId, repoId, displayName, path, branch, isMainWorktree, status}'
```

If `.result.truncated` is true, rerun with a higher `--limit`. If several rows match, ask the user which one.

Never clean up a row with `isMainWorktree: true`, or the workspace you are running in (`orca worktree current --json`).

## Cleanup steps

Run these inline.

1. **Get the repo path** (needed after the worktree is gone):
   ```bash
   orca repo show --repo id:<repoId> --json | jq -r .result.repo.path
   ```

2. **Remove the workspace.** This stops its agents and terminals and deletes the worktree:
   ```bash
   orca worktree rm --worktree "id:<worktreeId>" --delete-branch --json
   ```
   If it refuses (e.g. uncommitted changes), surface the error; don't retry with `--force`.

3. **Delete the branch if Orca kept it.** Orca can't recognize every squash merge, so `branchDeleteOutcome` may be `preserved`. The PR check already established that the branch can go:
   ```bash
   git -C <repo-path> branch -D <branch>
   ```

4. **Report back:** "Cleaned up <name> — worktree removed, branch deleted, PR #X merged" (or whatever applied).
