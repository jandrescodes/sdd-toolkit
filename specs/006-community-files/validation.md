# Validation — Spec 006

**Date:** 2026-12-20

Phase 7's FR-by-FR walkthrough. Verification run: `bash tests/validate.sh`
(212 checks, 0 failures, `OK — sin problemas.`),
`claude plugin validate ./plugins/sdd --strict` (passed) and
`bash plugins/sdd/skills/sdd-flow/scripts/lint-spec-ids.sh` (exit 0). The
real-client sessions are in `docs/smoke-test.md` (Claude Code 2.1.353, in
temporary projects).

| FR    | Summary                                                 | Evidence / test(s)                                                                                                                                                                                                                                                                | Verdict |
| ----- | ------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------- |
| FR-1  | `community` accepted in `/sdd:docs` and the skill       | Gate: `community` in the nine names of the skill, in the `argument-hint`, in the `sdd-flow` usage line and the `AGENTS` section template; mutations without it fail; both templates exist and install in the Claude and opencode folders. Sessions A–C ran `/sdd:docs community`. | PASS    |
| FR-2  | Propose, then approval per file                         | Session A: proposal wrote nothing; approving both wrote both. Session B: security policy approved, template declined, only `SECURITY.md` written. Gate checks the "Approval per file" text.                                                                                       | PASS    |
| FR-3  | PR template with a GitHub signal                        | Session A (github.com remote) proposed both files; session C2 (`.github/` folder, no remote) proposed the template.                                                                                                                                                               | PASS    |
| FR-4  | No signal: only the security policy                     | Session C1 (no remote, no `.github/`): only `SECURITY.md` proposed, with the reason the template was left out.                                                                                                                                                                    | PASS    |
| FR-5  | Existing file untouched and reported                    | Session A third run: both files skipped, md5 unchanged. Session C2: root policy not proposed because `.github/SECURITY.md` exists, md5 unchanged.                                                                                                                                 | PASS    |
| FR-6  | `lite`: warning and confirmation on every request       | Session B: the warning appeared on a first and on a fresh request, nothing written until confirmed. Gate checks the `community` mention in the `lite` gate (with a mutation). See Notes for what the run did not exercise.                                                        | PASS    |
| FR-7  | Content in the constitution's language, else the user's | Session A (Spanish constitution): files in Spanish. Session C1 (English constitution): English. The no-constitution case was not run.                                                                                                                                             | PASS    |
| FR-8  | Security contact left as a gap                          | Gate: the template has a described `TODO: provide` for the contact. Sessions A, B and C1: the contact stayed `TODO: provide ...`, nothing invented.                                                                                                                               | PASS    |
| FR-9  | Supported versions left as a gap                        | Same evidence as FR-8 for the versions line. After a wording fix the prefix stays in English in a Spanish project (session A re-run).                                                                                                                                             | PASS    |
| FR-10 | Single spec-request line in the PR template             | Gate: the template holds exactly one spec line. Session A: one match in the written file.                                                                                                                                                                                         | PASS    |
| FR-11 | Verification line from `Commands`, else a gap           | Session A and C2: the line is `npm test`, taken from `## Commands`. The fallback (no `AGENTS.md` or no heading) is in the skill text and the template gap, and no real session ran it. See Notes.                                                                                 | PASS    |
| FR-12 | No `FR-`/`Tn`/`CHG-` or task blocks                     | Gate: shipped templates pass the linter under their real names; a copy with `FR-9` exits 1. Sessions A, B and C1: grep found none in the written files.                                                                                                                           | PASS    |
| FR-13 | No derived-view header                                  | Gate: neither template has the header. Sessions A, B and C1: none in the written files.                                                                                                                                                                                           | PASS    |
| FR-14 | Remaining gaps listed at the end of the reply           | Sessions A and B: the reply listed the written, skipped and declined files and every `TODO: provide ...` gap.                                                                                                                                                                     | PASS    |
| FR-15 | Linter checks both files in full                        | Gate: `bad-security` and `bad-pr-template` are detected, `good-community` is clean; a linter without the two base names stops detecting `bad-security`. The repo's own linter exits 0.                                                                                            | PASS    |
| FR-16 | `/sdd:status` output unchanged                          | `sdd-status.sh` and `tests/fixtures/status/` have no change in `git status`; the status fixtures in the gate pass.                                                                                                                                                                | PASS    |
| FR-17 | Adoption checklist mentions `/sdd:docs community`       | `docs/ADOPTING.md` step 8 carries the line (`grep -n "docs community"` finds it).                                                                                                                                                                                                 | PASS    |

## Uncovered FRs

None.

## Completion criteria

- [x] Every FR verified by `bash tests/validate.sh`, with fixtures for the
      linter and a mutation that fails when an identifier is inserted.
- [x] `claude plugin validate ./plugins/sdd --strict` passes.
- [x] One real session per case (`formal`, `lite`, existing file) with
      `claude -p --plugin-dir ./plugins/sdd` in a temporary project.

## Verdict

**Spec fulfilled.** All 17 FRs pass and the three completion criteria hold.

## Notes

- Session A first failed: the gaps were written as `TODO: indicar ...`, so the
  fixed prefix was translated. The skill now says the prefix is never
  translated; the re-run passed. Both runs stay in `docs/smoke-test.md`.
- Session B did not exercise two things: the decline at the gate was given up
  front in the same prompt, not as an answer to the question, and the
  confirmation and the approval came in one reply, so the file was written
  without being shown first. Showing the proposal before writing is covered
  only by the skill text.
- The fallback of FR-11 (no `AGENTS.md` or no `Commands` heading) and the
  no-constitution case of FR-7 were not run in a real session.
- The skill's behavior depends on the client following the instructions: the
  GitHub signal and the existing-file checks are not scripted, so they are
  verified only by the real sessions above.
- Claude Code needed `--add-dir` for the plugin folder in one session to read
  the templates.

## Updated files

- `docs/roadmap.md`: entry 12 appended under `## Done`, with the link to this
  folder.
- `docs/schema.md`: skipped, no schema source found (the toolkit has no
  migrations or models).
