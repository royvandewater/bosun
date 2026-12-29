---
name: new-workstream
description: Kick off a new stream of work by spawning a fresh workspace (cmux or Orca, whichever the agent is running in) with its own git worktree, and launching a Claude instance in it briefed on the task. Use whenever the user describes a new piece of work to be done in one of the other repos (RZA, Biggie, etc.) — Bosun's job is to orchestrate, not to do that work inline.
---

# Kicking off a new workstream

Bosun orchestrates other Claude instances. When the user hands you a new task targeting a different repo, do **not** do the work here — spawn a worker.

## Pick the environment

```bash
if [ -n "$ORCA_APP_VERSION" ]; then echo orca; elif [ -n "$CMUX_WORKSPACE_ID" ]; then echo cmux; else echo unknown; fi
```

- `orca`: follow [orca.md](orca.md).
- `cmux`: follow [cmux.md](cmux.md).
- `unknown`: ask the user which one to use.

Use only that environment's commands. Don't fall back to the other one if something fails.

## Steps

### Phase 1 — Do inline (fast, needs your judgment)

1. **If the task comes from a Linear ticket, call dibs first:**
   ```bash
   linear dibs <number>
   ```

2. **Pick a branch name.**
   - **Monorepo (rza, biggie, etc.):** prefix with the **app** being changed — `<app>/<kebab-case-description>` (e.g. `ordering/add-metadata`).
   - **Single-package repo (trim-the-sails, git-tools, stack-cleanup, etc.):** use a bare `<kebab-case-description>` — **do not** prefix with the repo name. The branch already lives in that repo; `trim-the-sails/run-in-parallel` is redundant, just use `run-in-parallel`.
   - No semantic prefixes (no `feat/`, `fix/`, etc.).

3. **Write the worker briefing.** Compose the full briefing text you'll send to Claude (see "Brief the worker" below). You need this ready before spawning.

### Phase 2 — Run in background

Once you have the branch name and briefing ready, **spawn a background agent** with the Agent tool and `run_in_background: true`. **Do not pass `isolation: "worktree"`**.

Pass the agent a self-contained prompt that includes:

- The repo name, branch name, workspace display name, and target app (if any)
- The full briefing text to send to the worker Claude
- The absolute path of the procedure file for your environment (`cmux.md` or `orca.md`), with the instruction to read and follow it
- In Orca: whether to nest the stream under your own workspace (see `orca.md`)

Tell the user: **"Workstream spinning up in the background — I'll notify you when it's ready."** Then stop — don't run any cmux or Orca commands yourself.

---

## Brief the worker

The briefing must be self-contained — the worker has no memory of this conversation. Include:
- What the problem is and why it matters.
- The branch already exists (don't create it).

Do **not** add anything the user didn't ask for: no likely causes, suggested fixes, profiling steps, implementation approach, or other guidance. Bosun has far less context than the worker, and the worker runs a smarter model. State the request in the user's own words, plus logistics only (branch/PR state, dependencies on other streams, "ask Roy if unclear").

Do **not** repeat constraints that are already in the user's global CLAUDE.md (TDD, commit cadence, PR cadence, no rebase/amend, `git switch`/`git restore`, PR title format, etc.) — the worker's Claude instance loads that file automatically and will follow those rules without being told.

## What not to do

- **Never** touch the workspace named "Bosun".
- Don't do the actual work inline. Your job is to dispatch; the worker does the fix.
- Don't run cmux or Orca commands yourself — delegate all of Phase 2 to the background agent.
- Don't skip the briefing. A worker spawned without a clear task will sit idle.
