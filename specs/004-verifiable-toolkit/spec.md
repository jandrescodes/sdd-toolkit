# Spec 004 — Verifiable toolkit: client smoke test, `/sdd:status`, and spec-ID lint

**Status:** implemented

## Context and goal

The toolkit claims support for Claude Code, opencode, and GitHub Copilot CLI,
but only Claude Code has ever been exercised; opencode and Copilot were never
run. It also gives no quick answer to "where am I in the flow?", and the rule
that spec identifiers (`FR-n`, `NFR-n`, `CHG-n`, `Tn`) must not leak into code
comments or operational docs is only text in a template, with nothing
enforcing it. This feature (0.7.0) adds a model-free smoke test per client, a
`/sdd:status` command backed by a bash script, and a spec-ID linter with an
opt-in Claude Code hook.

## Users / actors

- **Toolkit maintainer** publishing releases for three clients.
- **Developer** driving a project with SDD who wants to know the current
  phase and gaps.
- **Developer / CI** of a project that adopted the toolkit and wants the
  identifier rule enforced.
- **Coding agent** (Claude Code, opencode, Copilot CLI) running the commands
  and the hook.

## User stories

- U1: As a maintainer I want a script that checks the plugin in each installed
  client without spending model calls so that I can state what works.
- U2: As a developer I want one screen showing the active spec, current phase,
  pending tasks, and FRs without a task or verification.
- U3: As a developer I want identifiers like `FR-3` flagged when they appear
  in code comments or operational docs so that the rule is enforced, not
  remembered.
- U4: As a Copilot or opencode user I want the same status report even
  without slash commands or hooks.

## Terms

- **Closed feature**: as defined by the `sdd-documents` skill (fulfilled
  verdict and no `CHG-n` newer than its validation date).
- **Active spec**: the highest-numbered `specs/NNN-<slug>/` that is not a
  closed feature. Folders not named `NNN-<slug>` (three digits) are ignored.
- **Open clarification marker**: an occurrence of the clarification marker
  (the word `NEEDS CLARIFICATION` in square brackets) in a spec, outside
  fenced code blocks and inline code spans.
- **Task block**: a `- [ ] Tn.` or `- [x] Tn.` item in `tasks.md` and its
  continuation lines, up to the next such item or the next `## ` heading.
- **Closeout checkbox**: a `- [ ]` or `- [x]` item in `tasks.md` that carries
  no `Tn.` label, whatever the localized heading it sits under.
- **Spec identifier**: `FR-n`, `RF-n`, `NFR-n`, `CHG-n` with a number, and
  `Tn` in the forms of FR-25.

## Functional requirements (EARS acceptance criteria)

### Client smoke test

- FR-1: THE SYSTEM shall provide `tests/smoke-clients.sh`, which checks the
  plugin without any model session in each of Claude Code, opencode, and
  Copilot CLI found on `PATH`.
- FR-2: WHILE the smoke script runs, THE SYSTEM shall point `HOME`,
  `COPILOT_HOME`, and the `XDG_*` directories at a temporary directory, unset
  GitHub and Copilot tokens, delete that directory on exit, and run every
  client call with a 60-second timeout and no standard input.
- FR-3: IF the configuration path that `opencode debug paths` reports is
  outside the temporary directory, THEN THE SYSTEM shall abort the opencode
  checks before installing anything and report them as failed.
- FR-4: WHEN the smoke script finishes a client, THE SYSTEM shall fail that
  client if any file under the real `~/.claude`, `~/.copilot`, or
  `~/.config/opencode` is newer than a marker created at script start.
- FR-5: IF a client CLI is not installed, THEN THE SYSTEM shall report it as
  skipped without counting a failure.
- FR-6: WHEN Copilot CLI is present, THE SYSTEM shall install `./plugins/sdd`
  locally and fail unless the plugin list shows `sdd` at the manifest version
  and the skill list shows `sdd-flow`, `spec-generator`, and `sdd-documents`;
  a deprecation warning for direct installs shall be reported, not counted as
  a failure.
- FR-7: WHEN opencode is present, THE SYSTEM shall run
  `install.sh --target both` into the temporary home and fail unless
  `opencode debug skill` lists each of the three skills exactly once and the
  `sdd-*` command files exist in the configuration directory.
- FR-8: WHEN Claude Code is present, THE SYSTEM shall run
  `claude plugin validate ./plugins/sdd --strict`.
- FR-9: IF a client call times out or asks for authentication, THEN THE SYSTEM
  shall report that check as "needs manual check" and list it in the final
  summary without counting a failure.
- FR-10: THE SYSTEM shall print each client's version and exit non-zero only
  if a present client failed.
- FR-11: THE SYSTEM shall document in `docs/smoke-test.md` the checks that
  need a model session, with a results table (date, client version, result),
  and the offline checks that were confirmed against the real CLIs.
- FR-12: THE SYSTEM shall make `tests/validate.sh` check the smoke script's
  syntax without running it, and shall keep the smoke script out of the CI
  workflow.

### `/sdd:status`

- FR-13: WHEN the user runs `/sdd:status` (`/sdd-status` with the install
  script), THE SYSTEM shall print a report of at most 25 lines and write no
  file.
- FR-14: THE SYSTEM shall take as active spec the highest-numbered
  `specs/NNN-<slug>/` that is not closed; WHERE an argument names a spec
  folder, THE SYSTEM shall use that folder; IF two folders share a number,
  THEN THE SYSTEM shall use the last by name and say so.
- FR-15: IF no feature is open, THEN THE SYSTEM shall say so, name the last
  closed feature, and suggest `spec`.
- FR-16: THE SYSTEM shall report as current phase the first unmet step in this
  order: constitution, spec, open clarification markers, plan, tasks,
  unchecked `Tn` tasks, validation file, fulfilled verdict (a verdict that
  does not start with `Spec fulfilled` reports phase 6, fix and re-validate),
  no `CHG-n` newer than the validation date.
- FR-17: THE SYSTEM shall report checked and unchecked `Tn` tasks, the next
  pending one, and the closeout checkboxes separately.
- FR-18: THE SYSTEM shall take the spec's FRs from its `- FR-n:` lines and
  list every FR that no task block references, accepting the forms
  `FR-a, FR-b`, `FR-a, b`, `FR-a..FR-b`, and `FR-a–b`.
- FR-19: WHERE `validation.md` exists, THE SYSTEM shall list the FRs missing
  from its table or marked `FAIL` or `NOT COVERED`; otherwise it shall state
  that verification is pending.
- FR-20: IF an artifact exists but yields no FRs, no `Tn` tasks, or no
  `## Verdict`, THEN THE SYSTEM shall say "could not parse" for that item
  instead of reporting zero.
- FR-21: WHEN a list would exceed the 25-line limit, THE SYSTEM shall print
  the first items followed by `+N more` and shall keep every count complete.
- FR-22: THE SYSTEM shall end the script's output with a neutral line
  `Next: <command name> [argument]`, and the command shall render it with the
  `/sdd:` or `/sdd-` prefix of the client.
- FR-23: THE SYSTEM shall implement the report as a bash script inside the
  `sdd-flow` skill, so it is distributed with the Claude Code plugin, the
  Copilot plugin, and `install.sh`.
- FR-24: WHEN the user asks, in any language, for the SDD status in a client
  without slash commands, THE SYSTEM shall produce the same report through
  the `sdd-flow` skill, running the script from the skill folder, or, if the
  script cannot be run, by applying the same rules to the files.
- FR-25: THE SYSTEM shall make `tests/validate.sh` run the status script
  against frozen copies of specs 001–003 in `tests/fixtures/status/` with
  recorded expected output, and against synthetic fixtures, one per phase
  step of FR-16; and shall fail when an FR reference is removed from a task
  in a copy.

### Spec-ID linter

- FR-26: THE SYSTEM shall ship inside the `sdd-flow` skill a bash linter that
  reports each spec identifier as `path:line: id`.
- FR-27: THE SYSTEM shall detect `Tn` only as `(Tn)`, as `Tn` followed by `.`
  or `:` and then whitespace or end of line, and after the word `task` or
  `tarea` and a space, and shall never match `FR-n` written with a letter,
  `FR-…`, or `Tn` without a number.
- FR-28: THE SYSTEM shall check code comments in files whose extension or
  name is in the list printed in the script's header (unknown extensions are
  skipped; extensionless files are read by shebang), and the whole of every
  `AGENTS.md`, `CLAUDE.md`, `README.md`, and `CHANGELOG.md`, and never files
  under `specs/`, `deliverables/`, `docs/`, or vendored and build paths
  (`vendor/`, `node_modules/`, `dist/`, `build/`, `*.min.*`).
- FR-29: THE SYSTEM shall skip any path matched by a glob in a
  `.sdd-ids-ignore` file at the repository root, and this repo shall ship one
  that covers `plugins/sdd/skills/*/templates/` and `tests/fixtures/`.
- FR-30: IF a line contains `sdd-ids: allow`, THEN THE SYSTEM shall skip that
  line.
- FR-31: WHEN the linter runs with no path arguments inside a git repository,
  THE SYSTEM shall check the tracked and untracked-not-ignored files and exit
  1 on findings, 0 with none, and 2 on a usage error, including no arguments
  outside a git repository.
- FR-32: THE SYSTEM shall document in `docs/ADOPTING.md` and in the
  `AGENTS-sdd-section.md` template how to copy the linter into a project and
  run it in CI.
- FR-33: THE SYSTEM shall make `tests/validate.sh` run the linter with no
  arguments on this repo and require exit 0, and run it on good and bad
  fixtures, including a mutation of the rule.

### Claude Code hook

- FR-34: WHERE the plugin is installed in Claude Code and the project has the
  line `Spec IDs check: warn`, WHEN a Write, Edit, or MultiEdit finishes, THE
  SYSTEM shall lint the written file and return to the agent the findings that
  are not present in the file's `HEAD` version (all findings if the file is
  untracked), without undoing the edit.
- FR-35: THE SYSTEM shall look for that line in the `AGENTS.md` at
  `$CLAUDE_PROJECT_DIR`, or in its `CLAUDE.md` if there is no `AGENTS.md`;
  the line counts only when it is active (outside HTML comments), appears
  once, and has the value `warn` or `off`; any other value or absence means
  `off`.
- FR-36: THE SYSTEM shall include `Spec IDs check: warn | off` once, as an
  active line with value `warn`, in the `AGENTS-sdd-section.md` template, and
  `tests/validate.sh` shall check that.
- FR-37: THE SYSTEM shall implement the hook in bash without a JSON
  interpreter, taking only the written file's path from the payload.
- FR-38: IF the hook cannot read the path, the file is missing, outside the
  project, a symbolic link, or larger than 1 MB, or the project has the check
  `off`, THEN THE SYSTEM shall exit 0 without output.
- FR-39: THE SYSTEM shall declare the hook only in the Claude Code manifest,
  outside the default hooks locations, with a 10-second timeout, so Copilot
  CLI does not discover it; the smoke test shall check the installed Copilot
  copy has no `hooks.json` or `hooks/hooks.json` and that its manifest has no
  `hooks` key, and `docs/smoke-test.md` shall list a manual check that no hook
  fires in a Copilot session.
- FR-40: THE SYSTEM shall make `tests/validate.sh` run the hook against
  payloads captured from a real Claude Code session (one with findings, one
  clean), recording the Claude Code version in the fixtures folder, and fail
  if a mutation of the rule goes undetected.

### Packaging

- FR-41: THE SYSTEM shall update the `sdd-flow` skill, the
  `AGENTS-sdd-section.md` template, `README.md` (command count and version
  badge), `docs/artifacts.md`, `docs/roadmap.md`, and `CHANGELOG.md` for
  `status`, the linter, the hook, and the smoke test.
- FR-42: THE SYSTEM shall bump the four version strings to 0.7.0 with their
  `CHANGELOG.md` section.

## Non-functional requirements

- No runtime dependencies beyond `bash` and what the clients already ship
  (constitution, principle 4); the hook and the scripts use no JSON
  interpreter. `python3` or `node` stay confined to `tests/validate.sh`.
- Scripts run on bash 3.2 (macOS) with POSIX `grep`, `sed`, and `awk`: no
  associative arrays and no GNU-only flags. CRLF line endings are tolerated.
- Scripts are invoked as `bash <path>`, never relying on the executable bit
  after `install.sh`.
- The status report and linter output are in English with fixed tokens; only
  the command localizes its closing line.
- The smoke test must never touch the real `~/.claude`, `~/.copilot`, or
  `~/.config/opencode`.

## Edge cases

- Legacy specs with unusual formats: reported as "could not parse", never as
  zero.
- Out-of-order or ranged FR numbers (`FR-1–13`, FR-32 between FR-24 and
  FR-25).
- Several open specs: the highest number wins; an argument overrides.
- `validation.md` written while tasks were later unchecked: the unchecked
  tasks win, because they come first in the phase order.
- A spec that mentions the clarification marker inside code formatting (as
  this one does) is not counted as having open markers.
- Block comments are tracked across lines (`/* */`, `<!-- -->`); a comment
  marker inside a string may be misclassified, which is accepted, and
  `sdd-ids: allow` is the escape.
- Residual false positives such as `T1:` followed by text are accepted.
- A client CLI that prompts for login or hangs: that check becomes "needs
  manual check", not a failure.
- opencode listing a skill under both `~/.claude/skills` and its own
  directory: confirmed offline that it lists each skill once; the smoke test
  fails if that changes.
- Copilot deprecates direct plugin installs: the smoke test reports the
  warning; installing from the marketplace stays a manual check after
  publishing.
- Binary files, files outside the allow-list, and files over 1 MB are never
  scanned by the hook.

## Out of scope

- Hook support for Copilot CLI or opencode (backlog until a Copilot session
  shows how it resolves the plugin root).
- Making the smoke test a release gate in the constitution; it is a closeout
  checkbox of the release.
- Running the smoke test or `claude plugin validate --strict` in CI: the
  constitution's gate asks for both, the CI covers only `validate.sh`, and
  that gap is accepted and recorded in the release checklist.
- Changing the definition of "most recent active spec" used by other commands.
- Checks that need a model session (documented, not automated).

## Completion criteria

- All FRs verified; `bash tests/validate.sh` and
  `claude plugin validate ./plugins/sdd --strict` pass.
- `bash tests/smoke-clients.sh` run locally with its output recorded in
  `validation.md`.
- Manual checklist of `docs/smoke-test.md` run once per client.
- The pending change to `AGENTS-sdd-section.md` and `[Unreleased]` committed
  before this feature starts.

## Open questions

None open.

## Clarifications

Review of 2026-11-28; each finding resolved with the maintainer's delegated
judgment. Offline checks were run against the real CLIs in a temporary HOME.

- Phase for a not-fulfilled verdict → phase 6 (fix, then re-validate), as
  `/sdd:validate` sends fixes back to implementation. Touches FR-16.
- Closeout checkboxes, FR extraction, and reference scope → defined in Terms
  and FR-18. Touches FR-17, FR-18.
- Who adds the command prefix → the script prints a neutral `Next:` line; the
  command adds the prefix. Touches FR-22.
- Isolation guard → only opencode exposes its paths (`debug paths` honors
  `HOME` and `XDG_*`, verified); Claude and Copilot are guarded by the
  after-run check against the real directories. Touches FR-3, FR-4.
- `Tn` forms → bounded in FR-27; `T1.2` no longer matches.
- Scope of the linter → extension list in the script header, whole-file scan
  of the four operational docs, vendored paths excluded, plus
  `.sdd-ids-ignore` so this repo's templates and fixtures do not trip the
  default scan. Touches FR-28, FR-29, FR-33.
- Untracked files and no-git runs → included, and exit 2. Touches FR-31.
- Hook input and location of the opt-in line → `$CLAUDE_PROJECT_DIR`,
  `AGENTS.md` then `CLAUDE.md`, same activeness rules as `Docs profile:`.
  Touches FR-35, FR-36. `CLAUDE_PROJECT_DIR` must be confirmed when the hook
  payloads are captured.
- Status skill path in Copilot → run from the skill folder, with a fallback
  of applying the rules to the files. Touches FR-24.
- Clarification marker matched by status in its own spec → the marker is
  defined as outside code formatting, and FR-16 no longer quotes it. Touches
  FR-16.
- 25-line limit vs. full lists → truncation with `+N more`, counts complete.
  Touches FR-13, FR-21.
- Status tests against mutable specs → frozen fixture copies with recorded
  output. Touches FR-25.
- Smoke assumptions about the CLIs → confirmed offline: `copilot plugin
install ./plugins/sdd`, `plugin list`, and `skill list` work without login
  (with a direct-install deprecation warning); `opencode debug skill` lists
  each skill once after `install.sh --target both`; `claude plugin validate
--strict` passes without login. Touches FR-6, FR-7, FR-8.
- Constitution, principle 4 → rather than extend the JSON-validation
  allowance, the hook takes only the file path from the payload in plain bash
  and compares findings against `HEAD`. Touches FR-34, FR-37. The constitution
  stays unchanged.
- Constitution, principle 6 → the CI gap for `claude plugin validate --strict`
  is accepted and listed under Out of scope. Touches FR-8.
- Platform and robustness gaps → bash 3.2/POSIX, CRLF, timeouts, symlinks,
  large files, duplicate spec numbers. Touches NFR, FR-2, FR-9, FR-14, FR-38.
- Copilot hook discovery → no CLI lists hooks, so the smoke test inspects the
  installed copy and a manual check covers a live session. Touches FR-39.
