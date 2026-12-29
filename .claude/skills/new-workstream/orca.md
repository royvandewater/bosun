# Starting a workstream in Orca

An Orca workspace is a git worktree plus its agents. `scripts/orca-worktree.sh` creates it through Orca, because Orca hides worktrees made by `git new-worktree` from its sidebar.

There are no colors or groups in Orca, so skip those. A stream can be nested under another workspace instead:

- Part of an effort you are orchestrating: `--parent-worktree active`.
- Anything else: `--no-parent`.

## Procedure for the background agent

1. **Create the worktree and run setup.** The script is in this skill's directory. Setup can take minutes, so give the command a 10 minute timeout:
   ```bash
   <skill-dir>/scripts/orca-worktree.sh <repo> <branch> <--no-parent|--parent-worktree active>
   ```
   It finds the repo in the same places as `git new-worktree`, adds it to Orca if needed, starts from the latest default branch (or checks out `<branch>` if it already exists, e.g. to resume an open PR), and runs the repo's `setup.sh`.

   The last line is `Worktree ready: <path>`, or `Worktree ready (setup failed): <path>`. If only setup failed, continue and include the error in your report. On any other failure, stop and report it.

2. **Name the workspace:**
   ```bash
   orca worktree set --worktree "path:<path>" --display-name "<app>: <short title>" --json
   ```

3. **Launch Claude with the briefing.** Launch only after setup is done. Write the briefing to a temporary file first, so quotes and backticks survive:
   ```bash
   orca agent launch --agent claude --worktree "path:<path>" --prompt "$(cat <briefing-file>)" --json
   ```
   - The agent starts in the worktree root. If the task targets a specific app, the briefing must name its directory (`apps/<app>`).
   - **CVE fix streams:** add `--model claude-opus-5-5`. All other streams use the default model.
   - Don't pass `--surface` or `--focus`.

4. **Check the result.** `result.prompt.outcome` must be `journaled` or `handed-to-terminal`. If the reply is lost, rerun the same command with `--retry-launch <operationId>` from the error. Never launch a second time without it, since that can start two agents.

   If the agent is stopped at a trust or permission prompt, report it. Don't answer it.

5. **Report back** with the worktree path, `result.outcome.handle`, `result.outcome.sessionId` if present, and a one-line summary of what was dispatched.

## Checking in on workers

- `orca worktree ps --json` — see all active streams and their agents.
- `orca agent list --worktree "path:<path>" --json` — get a worker's `orcaSessionId` and state.
- `orca agent read orca_session_id:<id> --json` — read what a worker said.
- `orca agent send orca_session_id:<id> '<followup>' --json` — answer questions or redirect a chat agent.
- `orca orchestration send --to <handle> --type question --subject '<topic>' --body '<followup>' --json` — the same for a terminal agent, which `agent send` refuses.
