# Technical plan — Spec 004

Unlike specs 002 and 003, this feature ships real code: three bash scripts
under `plugins/sdd/` (status, linter, hook) and one under `tests/` (smoke).
Everything the user receives still lives under `plugins/sdd/` (constitution
principle 1); `tests/` and `docs/` are maintainer-only. No file needs a JSON
interpreter at runtime (principle 4): `python3`/`node` stay inside
`tests/validate.sh`, where they already are. New files under `plugins/sdd/`
and `docs/` are in English (principle 2); additions to `tests/validate.sh`
keep that file's existing message language.

## Module structure

- `plugins/sdd/skills/sdd-flow/scripts/sdd-status.sh` → the status report
  (FR-13–22, 23). Lives in the skill so the plugin, the Copilot plugin, and
  `install.sh` all carry it (the installer's `copy_tree` already copies any
  file in a skill folder; `--prune` already covers it).
- `plugins/sdd/commands/status.md` → runs the script and renders the `Next:`
  line with the client's prefix (FR-13, 22). `allowed-tools: Bash, Read,
Glob, Grep`. Plugin form calls `${CLAUDE_PLUGIN_ROOT}/skills/sdd-flow/scripts/sdd-status.sh`;
  the installed form lists the candidate paths `~/.claude/skills/sdd-flow/scripts/`
  and `~/.config/opencode/skills/sdd-flow/scripts/`, as `sdd-flow/SKILL.md`
  already does for templates.
- `plugins/sdd/skills/sdd-flow/SKILL.md` → new "Status" section (for clients
  without slash commands, including the "script can't run" fallback) and new
  "Spec-ID lint" section (FR-24, 32, 41).
- `plugins/sdd/skills/sdd-flow/scripts/lint-spec-ids.sh` → the linter
  (FR-26–31).
- `.sdd-ids-ignore` (repo root) → globs for `plugins/sdd/skills/*/templates/`
  and `tests/fixtures/` (FR-29).
- `plugins/sdd/claude-hooks/hooks.json` and
  `plugins/sdd/claude-hooks/spec-ids-hook.sh` → the hook (FR-34–39). The
  folder name keeps it out of Copilot's default discovery.
- `plugins/sdd/.claude-plugin/plugin.json` → `"hooks":
"./claude-hooks/hooks.json"` and the `0.7.0` version (FR-39, 42).
- `plugins/sdd/skills/sdd-flow/templates/AGENTS-sdd-section.md` → one active
  `Spec IDs check: warn | off` line with its explanatory comment, status in
  the cross-cutting line, linter/CI note (FR-32, 36).
- `tests/smoke-clients.sh` → the smoke test (FR-1–10). Never invoked by
  `validate.sh` or CI.
- `docs/smoke-test.md` → offline checks confirmed, manual checklist per
  client, results table (FR-11, 39).
- `docs/ADOPTING.md` → how to copy the linter into a project and run it in
  CI; how to opt in or out of the hook (FR-32).
- `tests/validate.sh` → new sections: smoke syntax, status fixtures, linter
  fixtures and repo run, hook payloads, template line check, manifest `hooks`
  key (FR-12, 25, 33, 36, 40).
- `tests/fixtures/status/`, `tests/fixtures/spec-ids/`,
  `tests/fixtures/hooks/` → frozen specs, synthetic cases, captured payloads.
- `README.md`, `docs/artifacts.md`, `docs/roadmap.md`, `CHANGELOG.md`, the
  three manifests (`plugins/sdd/plugin.json`, `.github/plugin/marketplace.json`,
  plus the Claude one above) → command count (9→10, also in the license
  paragraph), badge, new entries, `0.7.0` (FR-41, 42).

Not touched: `install.sh` (verified: copies and prunes scripts without
changes; the hook is not installed by it, because hooks need
`settings.json`; this goes into `docs/ADOPTING.md`), `spec-generator/*`,
`sdd-documents/*`, `NOTICE`, the CI workflow (FR-12).

## Data model

No storage. Formats the scripts read, all already fixed by earlier phases:

- **Spec:** lines `- FR-n: …`; `## Changes` entries `### CHG-n — YYYY-MM-DD —
  <title>`; the clarification marker (outside code spans and fences).
- **Tasks:** `- [ ] Tn.` / `- [x] Tn.` items (format fixed by `tasks.md`'s
  command); other `- [ ]`/`- [x]` items are closeout checkboxes.
- **Validation:** `**Date:** YYYY-MM-DD`; `## Verdict` first non-empty line;
  table rows `| FR-n | … | … | PASS/FAIL/NOT COVERED |`.
- **Roadmap:** `## Next` entries (for "no open feature").
- **Hook payload (Claude Code):** JSON on stdin with `tool_input.file_path`;
  environment `CLAUDE_PROJECT_DIR` and `CLAUDE_PLUGIN_ROOT`. Exact field
  names and the output channel are confirmed against captured payloads (T1
  of the tasks), not assumed.
- **`.sdd-ids-ignore`:** one glob per line, `#` comments, relative to the
  repo root.

Status report shape (≤25 lines, English fixed tokens):

```
Spec: specs/004-verifiable-toolkit (3 of 5 phases done)
Phase: 6 Implementation
Tasks: 7 done, 5 pending (next: T8) · closeout: 0 of 4
FRs without a task (2): FR-12, FR-30
Verification: pending (no validation.md)
Next: implement 8
```

## Algorithms / non-trivial logic

### Status script

1. Enumerate `specs/[0-9][0-9][0-9]-*/`, ignore other names; classify each as
   closed or not using the rule of `sdd-documents/SKILL.md` § 4, reimplemented
   in bash: fulfilled iff the first non-empty line under `## Verdict`, with
   `*`/`_` removed and lowercased, starts with `spec fulfilled`; stale iff
   the latest `### CHG-n — date` is later than `**Date:**` (or a `CHG-n`
   exists and there is no date). ISO dates compare as strings.
2. Active spec = argument, else the highest not-closed; duplicates by number
   → last by name, with a note (FR-14).
3. Phase = first unmet step of the FR-16 order. Each check is a small
   function over one file; any file that exists but parses to nothing prints
   `could not parse` for its line (FR-20).
4. FRs of the spec = `- FR-n:` lines. Referenced FRs = identifiers in each
   task block, expanded: `FR-a, FR-b`, `FR-a, b`, `FR-a..FR-b`, `FR-a–b`
   (en dash), also `FR-a-b` with a plain hyphen between two numbers is **not**
   a range (it reads as an identifier suffix). Expansion is done in awk with
   numeric loops; an inverted range (`FR-9..FR-3`) is ignored and noted.
5. Verification rows: FRs missing from the validation table or marked
   `FAIL`/`NOT COVERED`.
6. Output builder keeps a line budget of 25: counts first, then lists
   truncated with `+N more`.

Edge cases handled: no `specs/` folder; no `docs/constitution.md` (phase 1);
CRLF (strip `\r`); the clarification marker inside backticks or fences
(awk state machine over fences, `sed` for inline spans).

### Linter

1. File selection: explicit args, else `git ls-files -co --exclude-standard`;
   outside git without args → exit 2. Drop paths under `specs/`,
   `deliverables/`, `docs/`, vendored/build paths, `*.min.*`, binary files
   (`grep -I`), and `.sdd-ids-ignore` globs (matched with `case` patterns).
2. Classification by basename/extension into: hash-comment, slash-comment
   (`//`, `/* */`, `*`), dash-comment (`--`), markup-comment (`<!-- -->`),
   blade (`{{-- --}}`), and `whole` (the four operational docs). Shebang
   decides extensionless files. Unknown → skipped. The list is printed in the
   script header and documented once in `ADOPTING.md`.
3. awk reads each file with a small state machine for block comments and
   emits only comment text per line; the identifier match runs on that text
   (`whole` files: on every line).
4. Identifier regexes (ERE, no `\b`, no `-P`, for bash 3.2/BSD):
   - `(^|[^A-Za-z0-9_])(FR|RF|NFR|CHG)-[0-9]+([^0-9]|$)`
   - `Tn`: `\(T[0-9]+\)`, `(^|[^A-Za-z0-9_])T[0-9]+[.:]([[:space:]]|$)`,
     and `[Tt]ask[[:space:]]+T[0-9]+` / `[Tt]area[[:space:]]+T[0-9]+`.
5. A line containing `sdd-ids: allow` is dropped. Output `path:line: id`;
   exit 0/1/2.

Edge cases: `T1.2` (no match: `.` followed by a digit), `FR-n` with a letter,
`…28T10` timestamps (the left-boundary class), CRLF, comment markers inside
strings (accepted misclassification).

### Hook

1. Read stdin fully; extract `file_path` with `sed` (the value of the
   `"file_path"` key, unescaping only `\\` and `\/`); empty → exit 0.
2. Resolve the project root from `CLAUDE_PROJECT_DIR`; require the file to be
   inside it, a regular file (not a symlink), ≤1 MB; else exit 0.
3. Read the opt-in: first `AGENTS.md` in the root, else `CLAUDE.md`; strip
   HTML comments (same awk as `validate.sh`'s `Docs profile:` check); exactly
   one `Spec IDs check:` line with value `warn`; anything else → exit 0.
4. Run the linter on the file. If the file is tracked, run it too on the
   `HEAD` version copied to a temp file with the same name, and keep only
   findings whose line text is not in the `HEAD` findings.
5. If findings remain, print the result in the PostToolUse channel (format
   confirmed by capture) with the message `rewrite in domain terms; spec
identifiers stay in specs/`; always exit 0 so a failure never blocks the
   edit.

### Smoke test

Per client: a function, run only if the binary is on `PATH`. A temp dir
`$T` is created and exported (`HOME`, `COPILOT_HOME`, `XDG_*`); the real
home is saved first for the FR-4 check (`find <real dirs> -newer marker`,
the marker created before any client runs). Calls go through a `run()`
wrapper: `timeout 60 "$@" </dev/null`, mapping exit 124 or a
login-prompt pattern to "needs manual check". Asserts grep for skill names
and the manifest version only, never for formatting.

## Technical decisions

- Status as **bash script + thin command** → counting FRs through ranges and
  checking closure is mechanical and testable in `validate.sh`; a model-only
  prompt cannot be gated. Discarded: prompt-only (unreliable counts, untestable);
  `bin/` executable on `PATH` (Claude-only, and not installable in
  claude.ai/Cowork); `!`-injection in the command (the path differs per
  installation and substitution order was not verified).
- Scripts under `skills/sdd-flow/scripts/` → they reach all three
  distribution paths with no installer change. Discarded: `plugins/sdd/scripts/`
  (not copied by `install.sh`, which only reads `skills/` and `commands/`).
- Invoke as `bash <path>` → `cp` keeps the destination's mode, so the exec
  bit is not reliable after `install.sh`. Discarded: relying on `chmod +x`.
- Linter by **allow-list of places** (comments + four docs) → everything else
  is out by construction, so derived documents, templates, and specs, which
  carry identifiers on purpose, need no exceptions. Discarded: deny-list of
  paths (`docs/constitution.md` quotes `FR-1`, templates carry IDs, new
  folders would leak in).
- `.sdd-ids-ignore` for the toolkit's own repo → the default no-argument run
  would otherwise flag its templates and `bad-*` fixtures, and FR-33 wants the
  default run to pass. Discarded: hard-coding those paths in the linter (a
  user project would inherit toolkit-specific exceptions).
- Hook is **PostToolUse**, reporting findings new against `HEAD` → it reads
  the file from disk, so comment detection sees the whole file, and a false
  positive costs a message, not a blocked edit. Discarded: PreToolUse deny
  (sees only the fragment of an Edit, blocks on false positives, and fails
  closed in Copilot); parsing `new_string`/`content` from the JSON (needs a
  JSON interpreter at runtime, against principle 4).
- Hook declared in `plugin.json` pointing to `claude-hooks/hooks.json` →
  Copilot discovers `hooks.json` and `hooks/hooks.json` in the plugin root
  and its `preToolUse` fails closed. Discarded: the default `hooks/hooks.json`.
- Opt-in through a line in `AGENTS.md` → same pattern as `Docs profile:`
  (validated by the same awk), no new config file, and existing projects,
  which lack the line, see no change. Discarded: always on; a separate
  `.sdd-ids.conf`.
- Smoke test outside the gate and the CI → the gate must stay offline and
  deterministic, and installing three CLIs in the runner was already rejected
  for reliability. Discarded: smoke in `validate.sh`/CI; `--plugin-dir` runs
  with a prompt (spend model calls).
- Frozen fixture copies of specs 001–003 for status tests → live specs
  change (004 is open now and closes later). Discarded: testing against
  `specs/`.
- Bash 3.2 / POSIX → the scripts run on users' machines, macOS included.
  Discarded: `mapfile`, associative arrays, `grep -P`, GNU `sed -i`.

## Interface contract

```
sdd-status.sh [specs/NNN-<slug>]      exit 0 report printed, 2 bad usage
lint-spec-ids.sh [path...]            exit 0 clean, 1 findings, 2 usage
                                      output: path:line: id
spec-ids-hook.sh                      stdin: Claude Code payload; exit 0 always
smoke-clients.sh                      exit 0 unless a present client failed
```

`/sdd:status [spec path]` and `/sdd-status [spec path]`: no side effects.
Hook declaration:

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Write|Edit|MultiEdit",
        "hooks": [
          {
            "type": "command",
            "timeout": 10,
            "command": "bash \"${CLAUDE_PLUGIN_ROOT}/claude-hooks/spec-ids-hook.sh\""
          }
        ]
      }
    ]
  }
}
```

Opt-in line in a project's `AGENTS.md`: `- Spec IDs check: warn` (or `off`).

## Verification strategy

Everything runs under `bash tests/validate.sh` (the gate) except the smoke
test, which runs locally and is recorded in `validation.md`. Fixtures follow
the repo rule: captured from the real tool, then break the rule on purpose.

- **Status:** frozen copies of 001–003 with recorded expected output (003
  closed; counts match the real specs); one synthetic fixture per phase step
  of FR-16 (nine steps plus the closed state), and cases for no feature,
  duplicate number, unparseable file, and truncation. **Mutation:** a script copies a fixture, removes one FR
  reference from a task, and the check requires that FR to appear as
  "without a task".
- **Linter:** `good-*` and `bad-*` fixtures per comment family, `Tn` forms
  both ways, `allow` marker, ignore file; the repo run with no arguments must
  exit 0 (dogfooding). **Mutation:** insert `(FR-9)` into a copy of a clean
  file; the linter must flag it.
- **Hook:** payloads captured from a real `claude -p --plugin-dir` session
  using a temporary logging hook (one writing an identifier, one clean), kept
  with the Claude Code version; run against a temp project with the opt-in
  line, without it, with `off`, with a symlink, with an oversize file.
  **Mutation:** disable the regex in a copy; the findings case must fail.
- **Template and manifests:** exactly one active `Spec IDs check:` line;
  `plugin.json` `hooks` key points to an existing JSON file; the four version
  strings equal `0.7.0`; `CHANGELOG.md` has its header.
- **Smoke:** syntax in the gate; real run recorded; negative test forcing
  `XDG_CONFIG_HOME` outside the temp dir to see the opencode guard abort.
- **Plugin manifest:** `claude plugin validate ./plugins/sdd --strict`.
- **Manual (in `docs/smoke-test.md`):** trigger `sdd-flow` in each client;
  `/sdd-spec` in opencode; `status` in all three; the hook in a live Claude
  session; a Copilot session confirming no hook fires.

## Risks

- Hook output channel or payload fields differ from the docs → capture real
  payloads first (task T1) and build the script from them; the FR-40
  mutation proves the check can fail.
- Copilot reads `hooks` from `.claude-plugin/plugin.json` → unverified; the
  smoke inspects the installed copy and the manual checklist runs a live
  Copilot session; if it fires, the hook moves to an opt-in install step
  documented in `ADOPTING.md` (Out of scope in the spec covers Copilot hook
  support, not this).
- Status and the `sdd-documents` closure rule diverge → the rule exists in
  prose and in bash; mitigated by testing the three real specs, and by a note
  in `sdd-status.sh`'s header pointing to the skill section. Accepted:
  unifying them is the "most recent active spec" cleanup, Out of scope.
- Linter false positives from comment misclassification → `sdd-ids: allow`,
  `.sdd-ids-ignore`, and the hook only warns. Accepted.
- Copilot direct-install deprecation breaks `plugin install ./plugins/sdd`
  later → the smoke reports the warning now; the failure would surface as the
  FR-6 check failing, and the replacement is the marketplace flow, already in
  the manual list.
- opencode's `debug skill` output format changes → asserts only on skill
  names and count.
- macOS differences in `sed`/`awk`/`find -newer` → only POSIX constructs; the
  fixtures run on the maintainer's Linux, so macOS stays unverified and is
  documented as such in `docs/smoke-test.md`. Accepted.
- Hook runs on every Write/Edit for all plugin users → it exits at the
  opt-in check before any lint; reading the first lines of one file costs
  milliseconds. Accepted.

## Which FR each part covers

| Part                                            | FR                   |
| ----------------------------------------------- | -------------------- |
| `tests/smoke-clients.sh` isolation and guards   | FR-2, 3, 4, 5, 9, 10 |
| Smoke per client (Copilot, opencode, Claude)    | FR-6, 7, 8           |
| `docs/smoke-test.md`                            | FR-11, 39            |
| `validate.sh`: smoke syntax, CI untouched       | FR-12                |
| `sdd-status.sh` selection, phase, tasks, FRs    | FR-14–21             |
| `commands/status.md`, `Next:` line              | FR-13, 22            |
| Script location in the skill, SKILL.md fallback | FR-23, 24            |
| Status fixtures and mutation                    | FR-25                |
| `lint-spec-ids.sh` detection and scope          | FR-26–28, 30, 31     |
| `.sdd-ids-ignore`                               | FR-29                |
| Linter fixtures, repo dogfood                   | FR-33                |
| `ADOPTING.md`, template notes                   | FR-32                |
| Hook script, opt-in parsing, limits             | FR-34, 35, 37, 38    |
| Template `Spec IDs check:` line + check         | FR-36                |
| Hook declaration outside default locations      | FR-39                |
| Hook fixtures and mutation                      | FR-40                |
| Docs, roadmap, CHANGELOG, README, skill         | FR-41                |
| Version bump to 0.7.0                           | FR-42                |
