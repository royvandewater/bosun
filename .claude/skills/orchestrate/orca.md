# Orchestrating in Orca

## Name the session

In a chat (`$ORCA_STRUCTURED_SESSION` is `1`):

```bash
orca chat rename --name "<app-name> orchestrator" --json
```

In a terminal, type `/rename` into your own terminal:

```bash
orca terminal send --terminal "$ORCA_TERMINAL_HANDLE" --text "/rename <app-name> orchestrator" --enter --json
```

## Place a stream

Orca has no groups or colors. Nest the stream under your own workspace: tell `new-workstream` to use `--parent-worktree active`. The relay only sees workspaces nested directly under yours. To nest one that already exists:

```bash
orca worktree set --worktree "path:<path>" --parent-worktree active --json
```

## Brief a stream

You can't answer a stream's Ask dialog from outside in Orca, so have questions sent to you instead. Add to the briefing: when it needs a decision from the user, don't use `AskUserQuestion`; send the question, with its options and a description of each, to the orchestrator with `SendMessage`, then end the turn. The orchestrator replies with the user's answer.

## Message a worker

Use `SendMessage` with the worker's name from `ListAgents`. Don't type into its terminal.

## List live streams

```bash
orca worktree current --json | jq '.result.worktree.childWorktreeIds'
orca agent list --json
```

## Mute the streams

Orca's CLI can't mute a workspace. Skip this step.

## Run the relay

Run `scripts/orca-relay.sh` from inside your own workspace. It prints a line for each nested agent that finished a turn (`done`) or needs a person (`waiting`, `blocked`), with the last thing it said. For agents that need a person it also prints `pending` lines: the tool calls that have no result yet, with their full input. `AskUserQuestion` there is an open dialog; when the state is `blocked`, another tool is the one waiting for permission.

On its first run it reports every nested agent that is already stopped. It shows only an agent's latest state, so read the chat for anything said in between:

```bash
orca agent read orca_session_id:<id> --json
```

## Questions from streams

- **Sent to you as a message:** after the user answers, reply with `SendMessage`, giving the user's answers word for word and saying they are the user's.
- **Shown as an Ask dialog anyway:** don't mirror it. Tell the user the questions and options, and that they must answer in that stream's own chat. Messages you send stay queued until the dialog is answered.
