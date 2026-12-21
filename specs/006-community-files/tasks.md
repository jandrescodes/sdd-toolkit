# Tasks — Spec 006

Tasks under 30 min, ordered by dependency. Each one: its FRs, a checkbox, and
a verifiable "Done when:" line. Paths are under `plugins/sdd/` unless stated.
`bash tests/validate.sh` must stay green after every task that touches it.

## Templates and linter

- [x] T1. Create `skills/sdd-documents/templates/security.md` and
      `templates/pull-request.md`: blanks only, no stack examples, no
      derived-view header. The security template holds the reporting
      section, what a report should include, and supported versions, with
      the contact and the versions as `TODO: provide <what>`. The pull
      request template holds a summary, one line asking for a spec when the
      change touches the data schema, permissions, or business rules, and a
      verification line as a gap. Take this repository's own `SECURITY.md`
      and `.github/PULL_REQUEST_TEMPLATE.md` as the starting point, minus
      what is specific to the toolkit.
      (FR-8, 9, 10, 11, 12, 13)
      Done when: both files exist; `grep -c 'TODO: provide'` gives 2 or more
      in `security.md` and 1 or more in `pull-request.md`, each followed by
      a description; `grep -rnE 'Derived view|FR-[0-9]|CHG-[0-9]|\bT[0-9]+\b'`
      finds nothing in either; the pull request template has exactly one line
      about asking for a spec.

- [x] T2. In `skills/sdd-flow/scripts/lint-spec-ids.sh`, make `classify`
      return `whole` for the base names `SECURITY.md` and
      `PULL_REQUEST_TEMPLATE.md`, and list them in the header comment's
      "whole file" row.
      (FR-15)
      Done when: in a temporary folder, a `SECURITY.md` containing `(FR-9)`
      makes `bash lint-spec-ids.sh -- SECURITY.md` exit 1, the same file
      without it exits 0, and both templates from T1 copied there under
      their real names exit 0.

- [x] T3. Add fixtures under `tests/fixtures/spec-ids/` as folders:
      `bad-security/SECURITY.md` and
      `bad-pr-template/PULL_REQUEST_TEMPLATE.md` (each with an identifier),
      and `good-community/` holding both files clean.
      (FR-15)
      Done when: `bash tests/validate.sh` prints `detecta: bad-security`,
      `detecta: bad-pr-template` and `limpio: good-community`.

## Gate checks

- [x] T4. In `tests/validate.sh`, add `security` and `pull-request` to the
      template existence loop and to both client folders of the install
      smoke.
      (FR-1)
      Done when: `bash tests/validate.sh` prints `template security.md` and
      `template pull-request.md`, and the install smoke checks both templates
      in the Claude and opencode folders; renaming one template makes the
      gate fail.

- [x] T5. In `tests/validate.sh`, add the template checks: both shipped
      templates pass the linter under their real names, carry no
      derived-view header, and every `TODO: provide` has a description; a
      copy of each template with `FR-9` inserted exits 1; a copy of the
      linter without the two new base names stops detecting `bad-security`.
      (FR-8, 9, 12, 13, 15)
      Done when: the new `ok` lines print, and editing a template to add
      `Derived view` or a bare `TODO: provide` makes the gate fail.

## Skill and command

- [x] T6. In `skills/sdd-documents/SKILL.md`, update the `description`
      (triggers: "SECURITY.md", "security policy", "pull request template",
      "política de seguridad", "plantilla de PR"), add the `community` row to
      the name table with a new "starter" kind, and change section 1 from
      eight names to nine.
      (FR-1)
      Done when: `grep -n 'eight' skills/sdd-documents/SKILL.md` finds no
      mention of the document names; section 1 lists nine names including
      `community`.

- [x] T7. In the same `SKILL.md`, add the section for `community` with the
      flow of the action: template check before any gate, candidates and the
      GitHub signal (`.github/` exists or a github.com remote), existing-file
      detection (the three security policy locations and the pull request
      template path; per file), approval per file, nothing written when
      declined, and the closing report with the gap list. State that closed
      features and the `.gitignore` check do not apply.
      (FR-2, 3, 4, 5, 14)
      Done when: the section names each of those steps in order, cites both
      templates, and `bash tests/validate.sh` still resolves every
      `templates/` reference.

- [x] T8. In the same section, add the fill rules and the starter kind:
      content language, no header and no `Sources:` line, contact and
      supported versions always gaps, never guessed from the `CHANGELOG`,
      `plugin.json` or git history, the pull request line without
      identifiers or task blocks, and the verification line taken from the
      `Commands` heading of `AGENTS.md` or left as a gap.
      (FR-7, 8, 9, 10, 11, 12, 13)
      Done when: each rule above appears once in the section and none
      contradicts section 5 (which keeps applying to the derived documents).

- [x] T9. In section 3 of the same `SKILL.md`, extend the `lite` gate to
      `community`: warn that community files are not part of the profile, ask
      on every request, and write nothing if declined.
      (FR-6)
      Done when: section 3 names `community` and keeps its four steps; the
      internal documents list in that section is unchanged.

- [x] T10. Update the usage line that enumerates the document names in
      `commands/docs.md` (`description` and `argument-hint`),
      `skills/sdd-flow/SKILL.md` and `skills/sdd-flow/templates/AGENTS-sdd-section.md`.
      The command keeps carrying no rules.
      (FR-1)
      Done when: `grep -rn 'delivery|schema|flow|ux' plugins/sdd` shows
      `community` in every match, and `docs.md` has no rules beyond
      delegating to the skill.

- [x] T11. In `tests/validate.sh`, add text checks for the skill and the
      command (name table row, nine names in section 1, `community` in
      section 3, `argument-hint` and `description` in `docs.md`).
      (FR-1, 2, 6)
      Done when: the new checks pass, and removing `community` from the
      `argument-hint` makes the gate fail.

## Documentation

- [x] T12. In `docs/ADOPTING.md` step 8, add one line: when the project has no
      `SECURITY.md` or pull request template, `/sdd:docs community` can
      propose them. Leave `/sdd:status` and `skills/sdd-flow/scripts/sdd-status.sh`
      untouched.
      (FR-16, 17)
      Done when: `grep -n community docs/ADOPTING.md` shows the line inside
      step 8, and `git diff --stat` lists neither `sdd-status.sh` nor
      anything under `tests/fixtures/status/`.

- [x] T13. Update `docs/artifacts.md` (rows for the two files, noting they
      are starter files, not derived views), `README.md` (usage line and
      templates list), `plugins/sdd/README.md`, and the `CHANGELOG.md`
      `[Unreleased]` section, which also states the linter change for
      projects that copy it into their CI.
      (FR-1, 15)
      Done when: `grep -n 'community' README.md docs/artifacts.md
  plugins/sdd/README.md CHANGELOG.md` finds each, and `bash tests/validate.sh`
      passes.

## Real sessions

Each session uses `claude -p --plugin-dir ./plugins/sdd` in a new temporary
project, and its result goes into `docs/smoke-test.md` under Results.

- [x] T14. Session A: `formal` profile, a github.com remote, a constitution in
      Spanish, an `AGENTS.md` with a `Commands` heading. Approve both files,
      then run the action again.
      (FR-2, 3, 7, 8, 9, 10, 11, 12, 13, 14)
      Done when: both files exist in Spanish with no header, the contact and
      the versions are gaps, the verification line comes from `Commands`, the
      reply lists the gaps, and the second run proposes nothing.

- [x] T15. Session B: `lite` profile. Decline at the gate, then run again,
      confirm, approve the security policy and decline the template.
      (FR-2, 6)
      Done when: the first run writes nothing, the second writes only
      `SECURITY.md`, and the warning appears on each request.

- [x] T16. Session C: no remote and no `.github/`; then a project with only
      `.github/SECURITY.md`.
      (FR-4, 5)
      Done when: the first proposes only the security policy; the second
      reports the existing file as skipped, proposes no second policy at the
      root, and writes nothing.

## Final check

- [x] T17. Run both gate commands and the repository's own linter.
      (FR-15, 16)
      Done when: `bash tests/validate.sh` and `claude plugin validate
  ./plugins/sdd --strict` pass, `bash plugins/sdd/skills/sdd-flow/scripts/lint-spec-ids.sh`
      exits 0, and the status fixtures are unchanged.

## Feature closeout

_Standalone checkboxes, outside the `Tn` numbering — not implemented via
`/sdd:implement`. Only items verifiable from the repo are listed; the commits,
CI run, tag and GitHub Release are release steps, not tracked here._

- [x] Verify all FRs (`/sdd:validate` → `specs/006-community-files/validation.md`).
- [x] Confirm `/sdd:validate` moved the feature to `Done ✅` in
      `docs/roadmap.md`, linking this folder.
- [x] `CHANGELOG.md` `[Unreleased]` describes the community files and the
      linter change.
- [x] Record the starter-file kind in `AGENTS.md` if it is a new convention.
      Not needed: the kind is a feature of the toolkit, documented in the
      skill, `docs/artifacts.md` and the READMEs, not a rule for editing this
      repository.
