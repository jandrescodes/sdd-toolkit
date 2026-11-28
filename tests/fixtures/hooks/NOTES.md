# Captured PostToolUse payloads

Real payloads of Claude Code (see `VERSION`), captured with
`claude -p --plugin-dir <throwaway plugin>` whose `PostToolUse` hook
(matcher `Write|Edit|MultiEdit`) wrote its stdin and environment to disk.
Machine-specific values are replaced by placeholders: `__PROJECT__` (project
root, substitute the temp project in tests), `__TRANSCRIPT__`, `__SESSION__`,
`__PROMPT__`, `__TOOL_USE__`.

- `post-write-with-id.json`: `Write` of `src/a.php` with a spec identifier in
  a comment.
- `post-write-clean.json`: `Write` of `src/b.php` with no identifier.

## Findings

- **File path field:** `tool_input.file_path`, an absolute path. The same value
  is repeated in `tool_response.filePath`. For `Write`, `tool_input.content`
  also carries the full new text (the hook does not use it).
- **`CLAUDE_PROJECT_DIR`:** set in the hook environment to the project root
  (same as `cwd` in the payload and the hook's working directory).
  `CLAUDE_PLUGIN_ROOT` is also set.
- **Output channel:** stdout JSON
  `{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"..."}}`
  with exit 0 reaches the agent as additional context (it quoted the probe
  text back verbatim). Plain stderr with exit 0 was not observed reaching the
  agent, so the hook must use this JSON channel.
- Only `Write` was exercised. `Edit` and `MultiEdit` were not captured, so
  their `tool_input.file_path` is an assumption the hook tests do not cover.
