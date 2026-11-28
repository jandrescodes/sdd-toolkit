# Tasks — Spec 004

Tasks under 30 min, ordered by dependency. Each one: its FRs, a checkbox, and
a verifiable "Done when:" line. Paths are under `plugins/sdd/` unless stated.
Paths below use full skill paths. Scripts must run on bash 3.2 with POSIX tools.

## Hook payload capture

- [x] T1. Capture real Claude Code hook payloads: a throwaway plugin with a
      logging `PostToolUse` hook (`Write|Edit|MultiEdit`), run with
      `claude -p --plugin-dir` against a temp project to write one file with
      an identifier and one clean file. Save both payloads and the Claude
      Code version under `tests/fixtures/hooks/`; note whether
      `CLAUDE_PROJECT_DIR` is set and which output shape reaches the agent.
      (FR-34, 40)
      Done when: `tests/fixtures/hooks/` holds two `.json` payloads and a
      `VERSION` file, and `tests/fixtures/hooks/NOTES.md` states the
      `file_path` field name, the `CLAUDE_PROJECT_DIR` finding, and the
      output channel observed.

## Spec-ID linter

- [x] T2. Create `skills/sdd-flow/scripts/lint-spec-ids.sh` skeleton: argument handling,
      file selection (`git ls-files -co --exclude-standard` with no args,
      exit 2 outside git), path exclusions, binary skip, and
      `.sdd-ids-ignore` globs; add `.sdd-ids-ignore` at the repo root.
      (FR-28, 29, 31)
      Done when: with a stub matcher, the script lists exactly the selected
      files in a temp git repo, excludes `specs/`, `docs/`, `vendor/` and an
      ignored glob, and exits 2 without args outside git.
- [x] T3. Linter detection: comment extraction per family (hash, slash with
      block state, dash, markup, blade, shebang files), whole-file scan of the
      four operational docs, the identifier and `Tn` regexes, the
      `sdd-ids: allow` skip, `path:line: id` output, and exit 0/1. The
      header lists the extensions. (FR-26, 27, 28, 30)
      Done when: a scratch file per family with one identifier in a comment
      and one in code reports only the comment one, and `T1.2`, `FR-n`,
      `FR-…`, `2026-11-28T10` produce no finding.
- [x] T4. Linter fixtures and gate: `tests/fixtures/spec-ids/{good,bad}-*`,
      a validate.sh section that runs them, the no-argument repo run, and the
      mutation check. (FR-33)
      Done when: `bash tests/validate.sh` passes the section, and inserting
      `(FR-9)` into a copy of a clean fixture makes it fail.

## Claude Code hook

- [x] T5. Create `claude-hooks/spec-ids-hook.sh`: read the file path from the
      payload with sed, apply the project-root, symlink, size and opt-in
      checks, run the linter, and keep only findings absent from the `HEAD`
      version; print in the channel recorded in T1; always exit 0.
      (FR-34, 35, 37, 38)
      Done when: fed the T1 payloads in a temp git project with the opt-in
      line, the identifier payload prints a finding and the clean one prints
      nothing; with `off`, no line, a symlink, or a file over 1 MB it prints
      nothing.
- [x] T6. Create `claude-hooks/hooks.json` (PostToolUse, `Write|Edit|MultiEdit`,
      10-second timeout) and add the `hooks` key to
      `.claude-plugin/plugin.json`; add both to the JSON checks of
      `tests/validate.sh`. (FR-39)
      Done when: `claude plugin validate ./plugins/sdd --strict` passes and
      `validate.sh` fails if the `hooks` path points to a missing file.
- [x] T7. Hook tests in `tests/validate.sh` using the T1 payloads and a
      temp project: finding, clean, `off`, symlink, oversize, and a mutation
      that disables the regex in a copy. (FR-40)
      Done when: the section passes, and the mutation case makes the finding
      check fail.
- [x] T8. Template: add the active `Spec IDs check: warn | off` line with its
      comment and the linter/CI note to
      `skills/sdd-flow/templates/AGENTS-sdd-section.md`, and the "one active line"
      check to `tests/validate.sh`. (FR-32, 36)
      Done when: `validate.sh` reports one active `Spec IDs check:` line and
      fails on a copy with two.

## Status

- [x] T9. Create `skills/sdd-flow/scripts/sdd-status.sh` part 1: argument, spec folder
      enumeration, the closed-feature rule (verdict and `CHG-n` staleness),
      active-spec choice, duplicate numbers, and the "no feature open" report.
      (FR-14, 15, 23)
      Done when: run on a temp tree with closed, stale, in-progress and
      duplicate-number folders it names the expected active spec each time,
      and prints the last closed feature when none is open.
- [x] T10. Status part 2: phase inference in the FR-16 order, clarification
      markers outside code, `Tn` and closeout counts, next pending task.
      (FR-16, 17)
      Done when: a synthetic tree for each of the nine steps and the closed
      state prints the expected phase line, and a spec quoting the marker in
      backticks is not reported as phase 3.
- [x] T11. Status part 3: FRs from `- FR-n:` lines, reference expansion
      (`FR-a, FR-b`, `FR-a, b`, `FR-a..FR-b`, `FR-a–b`) over whole task
      blocks, and the verification list from `validation.md`. (FR-18, 19)
      Done when: on a copy of spec 003 every FR is referenced, and removing
      one reference from the copy lists that FR as without a task.
- [x] T12. Status part 4: the 25-line budget with `+N more`, "could not
      parse" lines, CRLF tolerance, and the final `Next:` line. (FR-20, 21, 22)
      Done when: a tree with 30 unreferenced FRs prints at most 25 lines with
      a complete count, an empty `tasks.md` prints "could not parse", and the
      last line starts with `Next: `.
- [x] T13. Status fixtures in `tests/fixtures/status/`: frozen copies of
      specs 001–003 with recorded expected output, the synthetic cases, and
      the mutation, wired into `tests/validate.sh`. (FR-25)
      Done when: the section passes, and the mutation makes it fail.
- [x] T14. Create `commands/status.md` and the "Status" section of
      `skills/sdd-flow/SKILL.md` (script path candidates, any-language trigger, the
      fallback of applying the rules to the files). (FR-13, 22, 24)
      Done when: `validate.sh` passes with the new command's frontmatter, the
      section cites the script and the fallback, and `status.md` lists the
      plugin and installed script paths.

## Client smoke test

- [x] T15. Create `tests/smoke-clients.sh` skeleton: temp-dir environment,
      token unset, trap cleanup, 60-second `run()` wrapper, marker file and
      the real-directories check, summary with "needs manual check" and exit
      code; add the syntax check to `tests/validate.sh` and confirm the CI
      workflow is unchanged. (FR-1, 2, 4, 5, 9, 10, 12)
      Done when: with no clients on `PATH` it prints three skips and exits 0,
      and `validate.sh` reports the syntax check.
- [x] T16. Smoke client checks: Copilot (install, plugin list version, three
      skills, no hooks file or manifest key in the installed copy), opencode
      (`debug paths` guard, `install.sh --target both`, `debug skill` count,
      command files), and Claude (`plugin validate --strict`). (FR-3, 6, 7, 8, 39)
      Done when: `bash tests/smoke-clients.sh` exits 0 on this machine with
      all three clients present, and printing each version.
- [x] T17. Negative test and docs: force `XDG_CONFIG_HOME` outside the temp
      dir in a copy to see the opencode guard abort, then write
      `docs/smoke-test.md` (offline checks confirmed, manual checklist, results
      table with today's run). (FR-3, 11)
      Done when: the negative run exits non-zero before installing anything,
      and the doc has the three sections and one filled results row.

## Documentation and release

- [x] T18. Linter docs: the "Spec-ID lint" section in `skills/sdd-flow/SKILL.md`, the
      CI copy steps and the hook opt-in/opt-out in `docs/ADOPTING.md`, and
      `status` and the linter in `docs/artifacts.md`. (FR-32, 41)
      Done when: each file mentions `lint-spec-ids.sh`, and `ADOPTING.md`
      states that `install.sh` does not install the hook.
- [x] T19. `README.md` (command count 9 to 10 in both places, badge, usage,
      development line), `docs/roadmap.md` (entry for this feature),
      `CHANGELOG.md` section `[0.7.0]` replacing `[Unreleased]`, and the four
      version strings to `0.7.0`. (FR-41, 42)
      Done when: `validate.sh` reports the four strings matching `0.7.0` and
      the CHANGELOG heading, and `grep -c '9 ' README.md` finds no stale
      command count.
- [x] T20. Run the gate: `bash tests/validate.sh` and
      `claude plugin validate ./plugins/sdd --strict`. (FR-12, 25, 33, 40)
      Done when: both exit 0 with no failures.

## Verification by scenario

- [x] T21. Manual client checks from `docs/smoke-test.md`: `sdd-flow` trigger
      and `status` in Claude Code, opencode (`/sdd-status`), and Copilot
      (natural language); the hook in a live Claude session with `warn` and
      `off`; a Copilot session confirming no hook fires. (FR-13, 24, 34, 39)
      Done when: every row of the results table is filled with date, client
      version, and result, and failures are copied as known limits.
      Recorded: opencode points 5 and 6 are "needs manual check" (expired
      model key; no install in the real config), kept as a known limit.

## Feature closeout

_Standalone checkboxes, outside the `Tn` numbering — not implemented via
`/sdd:implement`. Only items verifiable from the repo are listed; the commits,
CI run, tag and GitHub Release are release steps, not tracked here._

- [x] Verify all FRs (`/sdd:validate` → `specs/004-verifiable-toolkit/validation.md`).
- [x] Confirm `/sdd:validate` moved the feature to `Done ✅` in
      `docs/roadmap.md`, linking this folder.
- [x] Record the `bash tests/smoke-clients.sh` output in `validation.md`.
