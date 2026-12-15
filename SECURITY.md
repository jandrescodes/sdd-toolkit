# Security policy

## Supported versions

Only the latest release receives fixes.

## Reporting a vulnerability

Please do not open a public issue. Use GitHub's private reporting: open the
repository's **Security** tab and choose **Report a vulnerability**. Include
the affected file or command, the steps to reproduce, and the impact you see.

## Scope

The toolkit is Markdown prompts plus a few shell scripts, so the relevant
surface is:

- `install.sh`, which writes into `~/.claude/` and `~/.config/opencode/`.
- The scripts under `plugins/sdd/skills/sdd-flow/scripts/` and the opt-in
  Claude Code hook that runs after a Write or Edit.
- Anything that makes a command read or write outside the project it runs in.
