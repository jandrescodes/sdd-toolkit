# Plan 006 — Community files: `/sdd:docs community`

**Spec:** `specs/006-community-files/spec.md` · **Release:** 0.9.0 (shared with
the maintenance work listed in `docs/roadmap.md`, which has no plan of its own)

No contradiction with `docs/constitution.md` found. Principles that shape the
plan: 1 (all edits under `plugins/sdd/`), 2 (templates with blanks, English
toolkit text, content language chosen by the project), 4 (no new dependency),
6 (both gate commands), 7 (nothing beyond the spec).

## Modules

| Module                                                                                                                    | Responsibility                                                                                                   |
| ------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `plugins/sdd/skills/sdd-documents/templates/security.md` (new)                                                            | Blank security policy: reporting section, what to include, supported versions. Every unknown is a gap.           |
| `plugins/sdd/skills/sdd-documents/templates/pull-request.md` (new)                                                        | Blank pull request template: summary, verification line, one line asking for a spec.                             |
| `plugins/sdd/skills/sdd-documents/SKILL.md`                                                                               | Routing (nine names), the `community` rules in a new section, `lite` gate extended, "starter" kind in the table. |
| `plugins/sdd/commands/docs.md`                                                                                            | `description` and `argument-hint` list the new name; still no rules of its own.                                  |
| `plugins/sdd/skills/sdd-flow/scripts/lint-spec-ids.sh`                                                                    | Classifies `SECURITY.md` and `PULL_REQUEST_TEMPLATE.md` as whole-file checked.                                   |
| `plugins/sdd/skills/sdd-flow/SKILL.md`, `templates/AGENTS-sdd-section.md`                                                 | Usage line that enumerates the document names.                                                                   |
| `tests/validate.sh` and `tests/fixtures/spec-ids/`                                                                        | Gate checks, linter fixtures, mutations.                                                                         |
| Docs: `docs/ADOPTING.md`, `docs/artifacts.md`, `README.md`, `plugins/sdd/README.md`, `CHANGELOG.md`, `docs/smoke-test.md` | Reflect the new action; the adoption reminder; the real-session record.                                          |

No new script: the checks the action needs (GitHub signal, existing files)
are two lookups the skill describes and the agent performs.

## Data model

Stateless. The action writes at most two files and keeps nothing between
runs. A file's content becomes the project's own once written.

## Flow of the action (skill, new section)

1. **Route.** `community` is one of nine names (FR-1). It takes no second
   argument; anything after the name is ignored.
2. **Template check.** Both templates must exist in the skill's `templates/`
   folder; if one is missing, name it and generate nothing (same rule as every
   other document, before any gate).
3. **Profile gate.** Resolve the docs profile (section 2). Under `lite`, warn
   that community files are not part of the profile and ask for confirmation
   on every request; if declined, write nothing (FR-6). Under `formal`, no
   gate. Section 4 (closed features) and the `.gitignore` check do not apply:
   these files do not depend on specs and are meant to be tracked.
4. **Candidates.** The security policy is always a candidate. The pull
   request template is a candidate only with a GitHub signal: `.github/`
   exists, or `git remote -v` shows a github.com remote (FR-3, FR-4).
5. **Existing files.** A candidate is skipped and reported when its target
   exists. For the security policy the targets are `SECURITY.md` at the root,
   in `.github/`, and in `docs/`; for the template, `.github/PULL_REQUEST_TEMPLATE.md`
   (FR-5). If nothing is left, report it and stop.
6. **Draft** each remaining file from its template, in the content language
   (FR-7), applying the fill rules below. No header block, no `Sources:` line.
7. **Approval per file.** Show each draft; write only the approved ones
   (FR-2). Declined or unanswered means not written.
8. **Report** what was written, skipped (and why), and declined, then every
   remaining gap as one list (FR-14).

### Fill rules

- Security contact → gap `TODO: provide the private contact for vulnerability reports`
  (FR-8). Supported versions → gap `TODO: provide the supported versions` (FR-9).
  The agent never reads the `CHANGELOG`, `plugin.json`, or git history to
  guess either.
- Pull request template: one line asking for a spec when the change touches
  the data schema, permissions, or business rules (FR-10); no task blocks and
  no `FR-`/`Tn`/`CHG-` text, in the file or in the line itself (FR-12).
- Verification line: the command(s) listed under the heading `Commands` of the
  project's `AGENTS.md`; if the file or the heading is missing, a gap
  `TODO: provide the verification command` (FR-11).
- Every gap has the form `TODO: provide <what>` with a description, so the
  final list (FR-14) can be built by searching for that prefix.

## Algorithms and edge cases

- **GitHub signal** (FR-3/4): two independent checks, either suffices. No
  remote and no `.github/` → security policy only. A non-git folder → no
  remote, same outcome.
- **Per-file existence** (FR-5): one file existing never blocks the other.
  A policy in `.github/` or `docs/` blocks the root one.
- **Partial approval**: approving one file and declining the other writes
  only the approved one.
- **No `AGENTS.md`**: the profile is `lite` (section 2 rule), so the gate
  asks first; the verification line is a gap.
- **Language**: constitution language, else the user's language; the
  skill's English wording stays only in the toolkit's own text (FR-7).
- **Linter** (FR-15): `classify` returns `whole` for the base names
  `SECURITY.md` and `PULL_REQUEST_TEMPLATE.md`, anywhere in the tree except
  the folders the linter already skips (`docs/`, `specs/`, `deliverables/`…).
  A policy that sits in `docs/` is therefore not checked: accepted, it is the
  project's own and `docs/` is already outside the linter's scope.

## Technical decisions

| #   | Decision                                                                          | Discarded alternative and why                                                                                                                                                       |
| --- | --------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D1  | One name, `community`, proposing both files with approval per file.               | Two names (`security`, `pr-template`): two requests for one adoption step, two more names to learn, and the template needs the GitHub signal anyway.                                |
| D2  | A new "starter" kind: no header, written once, never regenerated.                 | Reuse the derived-view header: false for a file with gaps a person must fill, and GitHub shows `SECURITY.md` on the Security tab.                                                   |
| D3  | Templates as files in `sdd-documents/templates/`.                                 | Inline text in `SKILL.md`: the gate already checks that cited templates exist, and every other document works this way.                                                             |
| D4  | The GitHub signal and the existing-file checks are instructions, not a script.    | A script like `/sdd:skills`: two lookups do not justify a script, and constitution 4 favours no new moving parts. Cost: these paths are verified by real sessions, not by fixtures. |
| D5  | Lint by base name, adding two names to the `whole` list.                          | Lint by path (`.github/…` only): the classifier looks at the base name today, and a path rule would be a second mechanism for two files.                                            |
| D6  | Extend the existing `lite` gate (section 3) with `community`.                     | A separate gate: a third behaviour for the same question.                                                                                                                           |
| D7  | Never touch an existing file; no diff, no overwrite.                              | Show a diff like the derived documents: once written the file belongs to the project, and a diff would invite overwriting wording the toolkit does not own.                         |
| D8  | Leave `tests/lint-docs.sh` unchanged.                                             | A new branch for starter files: that script checks the derived-view header, which these files do not carry; the identifier linter covers what can be checked.                       |
| D9  | The pull request template is detected only at `.github/PULL_REQUEST_TEMPLATE.md`. | Also the root, `docs/`, and lowercase variants: the spec extends existing-file detection only for the security policy; widening it is a spec change.                                |

## Interface contract

- Command: `/sdd:docs community`. Without slash commands (Copilot CLI), the
  `sdd-documents` skill is triggered by phrases such as "SECURITY.md",
  "security policy", "pull request template", and their Spanish equivalents
  ("política de seguridad", "plantilla de PR").
- Valid names: `prd|trd|acceptance|changes|delivery|schema|flow|ux|community`;
  a missing or unknown name lists the nine and generates nothing.
- Outputs: `SECURITY.md` and `.github/PULL_REQUEST_TEMPLATE.md` at the
  project root.
- The linter keeps its interface; exit codes unchanged (0 clean, 1 findings,
  2 usage).
- No error codes of its own: refusals (missing template, declined gate,
  nothing to propose) end the action in the reply with nothing written.

## Risks

| Risk                                                                                | Mitigation or why accepted                                                                                                             |
| ----------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| The model invents a contact or supported versions.                                  | Explicit fill rule, templates with only gaps, the closing gap list, and a gate check that every `TODO: provide` carries a description. |
| Projects that copied the linter to their CI start failing on these two files.       | Called out in the `CHANGELOG` and in `docs/ADOPTING.md`; the linter's ignore file already lets a project opt out.                      |
| GitHub-signal and existing-file behaviour has no automated check (D4).              | Three real sessions recorded in `docs/smoke-test.md` (formal, `lite`, existing file) plus text checks that the skill states each rule. |
| A pull request template at the root, `docs/`, or in lowercase is not detected (D9). | Accepted for this release; GitHub then uses its own precedence. Revisit if reported.                                                   |
| The toolkit's own derived documents still say "eight names".                        | Refreshed with `/sdd:docs flow` and `/sdd:docs ux` after validation; approval as always.                                               |
| `.github/PULL_REQUEST_TEMPLATE.md` means nothing outside GitHub.                    | The GitHub signal keeps it from being proposed elsewhere (FR-4).                                                                       |

## Verification strategy

The project has a suite, so everything runs in `bash tests/validate.sh` and
`claude plugin validate ./plugins/sdd --strict`, plus real sessions.

1. **Templates present** in the existing template loop and in the install
   smoke (both client folders), so `install.sh` ships them.
2. **Skill text checks** (same style as the existing `grep -qF` checks): the
   name table has `community`, § 1 lists nine names and no longer says
   "eight", § 3 mentions the gate for `community`, `docs.md` has the name in
   `argument-hint` and `description`.
3. **Shipped templates are clean**: both pass the linter under their real
   names, carry no derived-view header, and every `TODO: provide` has a
   description.
4. **Linter fixtures** (picked up by the existing `good-*`/`bad-*` loops, as
   folders so the real file names survive): `bad-security/SECURITY.md`,
   `bad-pr-template/PULL_REQUEST_TEMPLATE.md`, `good-community/` with both.
5. **Mutations** (global rule: break it on purpose): inserting an identifier
   into a copy of each shipped template must exit 1; a copy of the linter
   without the new base names must stop detecting `bad-security`.
6. **Real sessions** with `claude -p --plugin-dir ./plugins/sdd` in temporary
   projects, recorded in `docs/smoke-test.md`: `formal` with a GitHub remote
   (both files, gaps listed); `lite` (warning, confirmation, decline writes
   nothing); a project with an existing `.github/SECURITY.md` (skipped,
   reported). Each run must be repeatable: a second run finds the files and
   proposes nothing.
7. **The repo passes its own linter** with the new rule, since its own
   `SECURITY.md` and `.github/PULL_REQUEST_TEMPLATE.md` already exist.
8. After commit, run the gate again on a clean clone (lesson of 0.7.1).

## Coverage: FR → part → check

| FR    | Where                                                            | Check                                     |
| ----- | ---------------------------------------------------------------- | ----------------------------------------- |
| FR-1  | `SKILL.md` table and § 1; `docs.md`; flow and AGENTS usage lines | Text checks (2)                           |
| FR-2  | New section, step 7                                              | Text check (2); real session              |
| FR-3  | New section, step 4                                              | Real session (formal)                     |
| FR-4  | New section, step 4                                              | Real session without remote               |
| FR-5  | New section, step 5                                              | Real session (existing file)              |
| FR-6  | § 3 extended                                                     | Text check (2); real session              |
| FR-7  | New section, step 6                                              | Real session in Spanish                   |
| FR-8  | Template `security.md`; fill rules                               | Checks (3); real session                  |
| FR-9  | Template `security.md`; fill rules                               | Checks (3); real session                  |
| FR-10 | Template `pull-request.md`                                       | Check (3)                                 |
| FR-11 | Fill rules; template `pull-request.md`                           | Real session with and without `AGENTS.md` |
| FR-12 | Both templates; fill rules                                       | Checks (3), (5)                           |
| FR-13 | Both templates; "starter" kind                                   | Check (3)                                 |
| FR-14 | New section, step 8                                              | Real session                              |
| FR-15 | `lint-spec-ids.sh` `classify` and header comment                 | Fixtures (4), mutations (5), (7)          |
| FR-16 | No change to `/sdd:status` or its fixtures                       | Existing status fixtures stay green       |
| FR-17 | `docs/ADOPTING.md`, step 8                                       | Text check (2)                            |
