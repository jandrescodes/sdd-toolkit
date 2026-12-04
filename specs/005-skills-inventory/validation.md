# Validation — Spec 005

**Date:** 2026-12-04

Phase 7's FR-by-FR walkthrough. Verification run: `bash tests/validate.sh`
(180 checks, 0 failures, `OK — sin problemas.`) and
`claude plugin validate ./plugins/sdd --strict` (passed). The same gate also
passed inside the `bash:3.2` container (bash 3.2.57, Alpine, with `python3` and
`git` added). The client runs are in `docs/smoke-test.md`.

| FR   | Summary                                                  | Evidence / test(s)                                                                                                                                                                                                                          | Verdict |
| ---- | -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------- |
| FR-1 | Read-only script, one sorted line per external skill     | Gate: the full-home output matches `tests/fixtures/skills/expected.txt` line by line (user, project and plugin skills of the three clients); exit 0. Real runs of `/sdd:skills` on three clients printed the inventory.                     | PASS    |
| FR-2 | Toolkit skills left out; one line per client and name    | Gate: `expected.txt` has no `sdd-flow`, `spec-generator`, `sdd-documents` or `sdd` plugin; clash fixtures keep the first-resolved copy; mutation "without the toolkit exclusion" makes the output differ.                                   | PASS    |
| FR-3 | No absolute path, home, other field or other project     | Gate: no line starts with `/`; the output has no temporary home, `other-app`, `projectPath`, `installPath`, `cache_path`, `FAKE-SECRET` or `fixture-user`; mutation "without the scope filter" makes the output differ.                     | PASS    |
| FR-4 | `not found` / `could not parse` notices, exit 0          | Gate: `home-empty` matches `expected-empty.txt` (only `not found`), `home-broken` matches `expected-broken.txt` (`could not parse` plus the rest of the inventory); both exit 0.                                                            | PASS    |
| FR-5 | `disabled` flag from `enabledPlugins`, read only         | Gate: the disabled plugin's skills carry the `disabled` flag in `expected.txt`; the no-write check shows the settings file unchanged.                                                                                                       | PASS    |
| FR-6 | Writes nothing; opens only the named files and keys      | Gate: file listing and checksums of the fake home identical before and after, snapshot taken before the first run; a script that writes is detected; the decoy `opencode.json` with `FAKE-SECRET-DO-NOT-READ` never reaches the output.     | PASS    |
| FR-7 | Proposal with reasons, descriptions as data, no write    | Gate checks `commands/skills.md` and the `sdd-flow` section (with a mutation). Claude Code, Copilot CLI and opencode each proposed `use` / `on demand` / `ignore` with reasons and wrote nothing at that point (`docs/smoke-test.md`).      | PASS    |
| FR-8 | Write only after an explicit yes; notes kept; up to date | Claude Code, Copilot CLI and opencode: "yes" wrote only `docs/skills.md` with an empty notes section, "no" left `git status` clean (6 rows in `docs/smoke-test.md`). The template has the notes heading once. See Notes for the refresh.    | PASS    |
| FR-9 | Packaging, skill section, plugin README, 0.8.0 release   | Gate: install smoke lists `scripts/sdd-skills.sh` for `.claude` and `.config/opencode`; READMEs and `docs/artifacts.md` mention the command and the 11 commands; four version places and `CHANGELOG.md` `[0.8.0]` agree; `--strict` passes. | PASS    |

## Uncovered FRs

None.

## Completion criteria

- [x] All FRs pass: the gate and `claude plugin validate --strict` are green,
      the fixtures match their expected output, and the mutation checks fail
      as intended (three on the script, one on the skill section).
- [x] A manual run of `/sdd:skills` in Claude Code, and by plain request in
      Copilot CLI, proposes and writes `docs/skills.md` only after approval,
      recorded in `docs/smoke-test.md` (opencode was run too).

## Verdict

**Spec fulfilled.** Every FR has a passing verification and both completion
criteria are met, with no accepted deviation.

## Updated files

- `docs/roadmap.md` — moved the feature from Next to Done.
- `docs/schema.md` — schema: skipped, no schema source found.

## Known limits

- The inventory covers the locations named in the spec. opencode also reads
  `~/.claude/skills` and `.claude/skills`, and Copilot CLI reads
  `.agents/skills` and `.claude/skills` in added directories; those are not
  listed.
- "Project before global" for opencode, and the order of Copilot plugins, are
  the script's own rule: those clients document locations but no order. The
  script header states it.
- Plugins that are installed in a client but whose folder is gone are
  reported as `not found`, not listed.

## Notes

- The "up to date" refresh (second run over an existing `docs/skills.md`) is
  covered by the command's wording and the gate's text checks; no client run
  exercised it.
- The 200-character cut of a description uses the system `awk`; with `mawk` it
  counts bytes and could split a multibyte character. The spec does not ask
  for more.
- Copilot CLI needs `--add-dir` for the plugin folder and `--allow-all-tools`
  to run the script non-interactively; otherwise it falls back to the by-hand
  rules.
- opencode: `--continue` hung in non-interactive runs; answering with
  `-s <id> --fork` worked.
