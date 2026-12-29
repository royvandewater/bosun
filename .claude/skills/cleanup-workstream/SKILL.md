---
name: cleanup-workstream
description: Tear down a finished workstream — halt the Claude session, remove the git worktree, and close the workspace, in cmux or Orca (whichever the agent is running in). Use when the user asks to clean up, close, tear down, or remove a workstream/workspace. Verifies the PR is merged before destructive cleanup and asks for confirmation otherwise.
---

# Cleaning up a workstream

When a workstream is done, this is how to take it down safely. The destructive parts (deleting the worktree, deleting the branch, closing the workspace) are not reversible, so verify the PR is merged or get explicit confirmation first.

## Pick the environment

```bash
if [ -n "$ORCA_APP_VERSION" ]; then echo orca; elif [ -n "$CMUX_WORKSPACE_ID" ]; then echo cmux; else echo unknown; fi
```

- `orca`: follow [orca.md](orca.md).
- `cmux`: follow [cmux.md](cmux.md).
- `unknown`: ask the user which one to use.

Use only that environment's commands. If the workstream isn't listed there, tell the user; it may live in the other one.

## Identify the workstream

Follow "Identify the workstream" in the environment's file to get the worktree path and branch name.

## Check the PR

The branch name is the lookup key. Use `gh` from inside the worktree (it picks up the repo):

```bash
gh -R <owner>/<repo> pr list --state all --head <branch> --json number,state,url,mergedAt
```

Or, simpler — if there's a PR currently associated:
```bash
cd <worktree-path> && gh pr view --json number,state,url,mergedAt
```

Three outcomes:

### A. PR is MERGED → proceed to cleanup, no confirmation needed
The work shipped; the branch and worktree are dead weight. Tell the user "PR #N is merged, cleaning up" and continue to the cleanup section.

### B. PR exists but is OPEN / DRAFT / CLOSED-unmerged → ask the user
Use AskUserQuestion. Make the PR state clear in the question. Two decisions to surface:
1. Proceed with cleanup anyway?
2. If yes, what to do with the PR — leave it open, or close it?

Options to offer:
- "Leave PR open and skip cleanup" (default safe)
- "Close PR and cleanup workstream" — runs `gh pr close <num>` then proceeds
- "Cleanup workstream but leave PR open" — for cases where the user wants to keep the diff but is done with the worktree

### C. No PR found → ask the user
Cleanup deletes the branch too. If there's no PR, the work either never got pushed or got pushed without a PR. Ask:
- "Cancel cleanup" (default safe)
- "Cleanup anyway (deletes local branch — anything not pushed is gone)"

Before asking, run `git -C <worktree-path> log @{u}..HEAD --oneline 2>/dev/null` to see if there are unpushed commits. Mention them in the question if so.

## Cleanup steps

Once you've decided to proceed, follow "Cleanup steps" in the environment's file.

## What not to do

- Don't skip the PR check. The user may genuinely have lost track of whether something shipped.
- Don't force-remove a worktree (`git delete-worktree --force`, `orca worktree rm --force`) unless the user explicitly approves it.
- Never close the workspace named "Bosun".
