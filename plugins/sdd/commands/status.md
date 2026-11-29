---
description: Shows where the SDD project stands — active spec, current phase, tasks, FRs without a task, verification, and the next command. Read-only.
argument-hint: "[spec path or number, if there are several]"
allowed-tools: Bash, Read, Glob, Grep
---

Report the SDD status of this project. Read-only: write nothing.

Spec: $ARGUMENTS (if empty, the script picks the highest-numbered spec that
is not closed).

1. Find `sdd-status.sh` and run it **from the project root** with
   `bash <path> $ARGUMENTS`. Use the first path that exists:
   - `${CLAUDE_PLUGIN_ROOT}/skills/sdd-flow/scripts/sdd-status.sh` (plugin)
   - `~/.claude/skills/sdd-flow/scripts/sdd-status.sh` (script install)
   - `~/.config/opencode/skills/sdd-flow/scripts/sdd-status.sh` (script install;
     under `$XDG_CONFIG_HOME/opencode/` if that variable is set)

   Always call it as `bash <path>`: the executable bit is not kept when the
   install script copies it.

2. Show the output as is. Its last line is `Next: <command> [argument]`:
   render it with this client's prefix, `/sdd:` if you were invoked as
   `/sdd:status` or `/sdd-` if as `/sdd-status` (for example `Next: implement 3`
   becomes `/sdd:implement 3` or `/sdd-implement 3`). Never run that command
   yourself.
3. If the script can't run (no `bash`, no path found), apply the rules in the
   "Status" section of the `sdd-flow` skill to the files and say you did it by
   hand.
4. Don't add analysis beyond the report. If the user asks what a line means,
   answer from the same section.
