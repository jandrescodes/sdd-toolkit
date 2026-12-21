# Changelog

Format based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Semantic versioning. The canonical version lives in
`plugins/sdd/.claude-plugin/plugin.json`; every release carries a git tag
**without the `v` prefix** (`0.1.0`, `0.2.0`, …); annotated from 0.7.1 on.

## [Unreleased]

## [0.9.0] - 2026-12-20

Community files, plus a gate that derives its counts and lints the scripts.

### Added

- `/sdd:docs community` writes a security policy (`SECURITY.md`) and a pull
  request template (`.github/PULL_REQUEST_TEMPLATE.md`) from templates. They
  are starter files: written once, with no derived-view header, and never
  regenerated, so they belong to the project from then on.

### Changed

- The spec-ID linter now also checks whole `SECURITY.md` and
  `PULL_REQUEST_TEMPLATE.md` files, since they ship in the repository. Projects
  that copy the linter into their CI should refresh their copy.
- The quality gate derives the command count, the document-name count and the
  README version badge from the files instead of pinning the old numbers, and
  runs `shellcheck` over every script when it is installed (required in CI).
  The few findings it reported were fixed.
- `README.md` no longer names client versions or a range of spec folders; it
  points to `docs/smoke-test.md` and to `specs/NNN-<slug>/`.

## [0.8.1] - 2026-12-15

Repository presentation and community files. Nothing under `plugins/sdd/`
changes except the version number, so installed plugins behave exactly as in
0.8.0.

### Added

- Logo: a spec page whose cut corner holds a check as negative space. `assets/`
  carries the README icon (`icon.png`), the vector master (`symbol.svg`) and
  the GitHub social preview (`social-preview.png`, 1280×640).
- README recording (`assets/demo.gif`) of the status script at five points of
  one sample feature, with the VHS script that regenerates it
  (`assets/demo.tape`).
- `CONTRIBUTING.md` (ground rules, checks, commit format, releases) and
  `SECURITY.md` (private vulnerability reporting through GitHub).
- Issue forms for bugs, feature requests and documentation, a pull request
  template, and issue-template contact links to the security report and the
  README.

### Changed

- README order: what it is, a short recording, installation (with requirements
  and uninstall), quick start, then the flow and its details. The versioning and
  development sections moved to `CONTRIBUTING.md`, leaving a short Contributing
  section.
- README repo structure lists the spec folders up to 005, `deliverables/`,
  `assets/`, `.github/`, `CONTRIBUTING.md` and `SECURITY.md`.

## [0.8.0] - 2026-12-04

The toolkit can now inventory the external skills your clients can see and
propose which ones this project should use.

### Added

- `/sdd:skills` (`/sdd-skills` with the script): read-only inventory of the
  skills visible to Claude Code, opencode and Copilot CLI (user, project and
  plugin skills), with `disabled` flags for Claude plugins. It proposes `use`,
  `on demand` or `ignore` for each one, citing the constitution, `AGENTS.md` or
  the active spec, and writes `docs/skills.md` only after an explicit yes. The
  hand-written notes section is kept on refresh, and an unchanged proposal is
  reported as up to date.
- `scripts/sdd-skills.sh` in the `sdd-flow` skill (bash 3.2 and POSIX `awk`):
  reads only skill frontmatter and the plugin manifests of each client, prints
  no absolute path and no settings, and never fails the run: what it cannot
  read is reported as a notice.
- `plugins/sdd/README.md`: README for the marketplace listing, with the install
  line for each client.
- `tests/validate.sh` checks the inventory against fake homes in
  `tests/fixtures/skills/` (full, empty and broken), with no-leak and no-write
  checks and mutation checks of the script.

### Changed

- `sdd-flow` gains a "Skills inventory" section and the AGENTS template names
  `/sdd:skills` as the third cross-cutting command. The root README and
  `docs/artifacts.md` count 11 commands.
- `docs/smoke-test.md` records the opencode 2.4.2 manual checks, the
  `/sdd:skills` runs on the three clients and a full gate run in a bash 3.2
  container.

## [0.7.1] - 2026-11-29

Patch: the plugin installs now carry the Apache-2.0 notices, plus fixes from a
review of the whole repo.

### Fixed

- `plugins/sdd/` now contains `LICENSE-APACHE` and `NOTICE`. Claude Code and
  Copilot CLI install only the plugin folder, so they redistributed four
  Apache-2.0 files without the notice. `tests/validate.sh` fails if the copies
  differ from the root ones.
- `install.sh` prints in English, as the rest of the toolkit does, and writes
  opencode files under `$XDG_CONFIG_HOME/opencode` when that variable is set.
  `/sdd:status` and the `sdd-flow` skill list that location.
- `/sdd:validate` states that an FR marked `NOT COVERED` or `FAIL` means the
  spec is not fulfilled, unless the user accepts the gap and the verdict names
  it.
- `sdd-flow` no longer calls `/sdd:docs` the ninth command and mentions
  `/sdd:status` in its description. README: the `assets/` line sits in the
  repo tree and the self-hosting note no longer cites only one spec.
- `tests/validate.sh` validates the status output with `node` when `python3` is
  missing, and ignores an inherited `XDG_CONFIG_HOME` in the install smoke.
- `tests/smoke-clients.sh` reports the opencode skill listing as "needs manual
  check" when `opencode debug skill` does not exist (opencode 2.x removed it)
  instead of failing the run.

### Added

- `AGENTS.md` and `CLAUDE.md` at the repo root, with the commands and the
  release checklist (including `claude plugin validate --strict`, the smoke
  test and an annotated tag).
- A real `Edit` payload for the hook tests (`post-edit-with-id.json`), with a
  mutation check.

### Changed

- Spec 004: the timeout and login paths of `tests/smoke-clients.sh` were
  exercised with fake clients; the validation report now covers every FR.

## [0.7.0] - 2026-11-28

The toolkit can now report where a feature stands, keep spec identifiers out of
code, and be checked against the real client CLIs.

### Added

- `/sdd:status [spec]` (`/sdd-status` with the script): read-only report of the
  active spec, its phase, task counts, FRs no task references and the
  verification state, in at most 25 lines with a final `Next:` command. It is
  backed by `scripts/sdd-status.sh` in the `sdd-flow` skill, so it reaches the
  plugin, `install.sh` and Copilot CLI installs.
- `scripts/lint-spec-ids.sh`: reports spec identifiers in code comments and in
  `AGENTS.md`, `CLAUDE.md`, `README.md` and `CHANGELOG.md`; supports
  `.sdd-ids-ignore` and an `sdd-ids: allow` line marker. Usable as a CI step.
- Claude Code hook (plugin only, opt-in with `Spec IDs check: warn`) that runs
  the linter after each Write or Edit and reports findings new against `HEAD`.
  Declared only in the Claude manifest, so Copilot CLI does not load it.
- `tests/smoke-clients.sh` and `docs/smoke-test.md`: local check of the plugin
  against the real Claude Code, Copilot CLI and opencode, in a temporary home.
  It is outside the gate and CI.
- `tests/validate.sh` checks status output against frozen specs and synthetic
  cases, the linter and the hook against real payloads, with mutation checks.

### Changed

- `tasks` template and command: the feature-closeout block lists only what can be
  checked from the repo before the commit, not commits, CI runs, tags or
  releases, so nothing is left to tick afterwards.
- `AGENTS-sdd-section.md` template: new rule that `FR-n`/`NFR-n`/`Tn`/`CHG-n`
  identifiers stay in `specs/` and never appear in code comments or operational
  docs.

## [0.6.2] - 2026-11-10

Licensing patch: the manifests now declare the dual license and the installer
ships the Apache-2.0 notices with the skills that need them.

### Changed

- The plugin manifests (Claude Code and Copilot) declare
  `MIT AND Apache-2.0` instead of only `MIT`, matching `LICENSE`,
  `LICENSE-APACHE` and `NOTICE`.

### Fixed

- `install.sh` copies `LICENSE-APACHE` and `NOTICE` next to `spec-generator`
  and `sdd-flow` (the skills with files derived from hello-sdd) for both the
  Claude Code and opencode targets. `--prune` does not treat them as orphans,
  and `tests/validate.sh` checks that they are installed.

## [0.6.1] - 2026-10-16

Hardening and quality patch: CI security, a linter for generated documents,
and `install.sh --prune`. `/sdd:docs flow|ux|delivery` was also exercised in
real sessions (Spanish and English): flow and ux regenerate identically.

### Changed

- `flow` and `ux` are described as having no `lite` gate, not "no confirmation":
  the proposal always needs approval before anything is written.
- `/sdd:validate` shows the verification command declared by the project and
  waits for the user's go-ahead before running it.
- The hand-off and sign-off blocks of the `delivery` and `acceptance`
  templates are now a two-column table with empty cells, which the Markdown
  formatter no longer breaks.

### Added

- `install.sh --prune` removes installed toolkit files (skill folders and
  `sdd-*` commands) that no longer exist in the source; without it they are
  reported. Skills and commands that are not the toolkit's are never touched.
- `tests/lint-docs.sh` checks the shape of a generated document (header
  block, notes section, no `FR-` outside tables, no broken escapes, `TODO:
provide` with a description), with good and bad fixtures in the quality gate.
- `Dependabot` keeps the GitHub Actions up to date.
- `sdd-documents` documents how to mark "Screens or views" as not applicable
  by hand.

### Security

- CI: the workflow runs with `contents: read`, `actions/checkout` is pinned
  to a commit SHA (v7.0.1) and no longer persists credentials.

## [0.6.0] - 2026-10-14

`/sdd:docs` now generates the app flow, the UX brief, and a delivery package,
which 0.5.0 only shipped as hand-written templates or did not have.

### Added

- `/sdd:docs delivery` writes `deliverables/delivery.md`: one project-level
  document with what each closed feature delivered, its known limits, and
  the scope changes. It follows the `lite` / `formal` gate.
- `/sdd:docs flow` and `/sdd:docs ux` derive `docs/app-flow.md` and
  `docs/ux-brief.md` from the constitution and the closed features, with no
  confirmation gate. Gaps are left as `TODO: provide <what>`, never invented,
  and the `## Notes (hand-written)` section is kept.
- Optional `## Known limits` section in the validation template; `delivery`
  reads limits only from it, and verification gaps go to the review list.
- `tests/validate.sh` checks that every `templates/<file>.md` referenced by a
  skill or command exists, and that the new templates reach every install
  target.

### Changed

- `acceptance` and `delivery` show a result with a qualifier as "verified
  with limits"; `ux-brief.md` gains a "Platforms and constraints" section;
  `delivery` is titled by project only, so a repeat run can be "up to date".
- Regenerating a file reuses the wording of the existing one for items whose
  source did not change, so an unchanged run does not rephrase the document.
- `docs/artifacts.md`, `README.md`, and the flow skill describe `flow` and
  `ux` as generated and list `delivery` with its path.

## [0.5.0] - 2026-10-14

Documentation layer on top of the eight phases: a per-project `Docs profile`,
a living schema document, and client-facing documents derived from the
existing specs, plans, and validations. The flow stays at eight phases;
`/sdd:docs` is a cross-cutting ninth command, not a phase.

### Added

- `/sdd:docs <prd|trd|acceptance|changes|schema> [feature]` and the
  `sdd-documents` skill behind it, which also answers plain-language requests
  (Copilot CLI has no slash commands). Nothing is written before the user
  approves a proposal; client-facing documents go to `deliverables/` and the
  schema to `docs/schema.md`.
- `Docs profile: lite | formal` line in the SDD section of `AGENTS.md`
  (`lite` when absent): with `lite`, each client-facing document needs a
  confirmation.
- Seven original MIT templates inside the skill: `prd`, `trd`, `acceptance`,
  `changes`, `schema`, and the hand-written `app-flow` and `ux-brief`.
- `/sdd:change` records each approved change as a `CHG-n` entry under
  `## Changes` in the spec; a spec changed after its validation is no longer
  treated as closed until re-validated.
- `validation.md` carries a `**Date:**` line and an `## Updated files`
  section.
- `tests/validate.sh` checks for the documents layer, the new install paths,
  and that the four manifest versions and the `CHANGELOG.md` heading agree.

### Changed

- `/sdd:validate` now moves the feature to `Done ✅` in `docs/roadmap.md`
  (or adds it) and refreshes `docs/schema.md` when the verdict is fulfilled,
  without asking, and lists both in `validation.md`.
- `docs/constitution.md` principle 3: the roadmap is maintained by hand or by
  `/sdd:validate`. The same wording is updated in the README, the flow skill,
  and the templates.
- `deliverables/` joins `docs/` and `specs/` in the deploy exclusion (flow
  skill, SDD section template, adoption guide).
- Docs: `docs/artifacts.md`, `README.md`, and `docs/ADOPTING.md` describe the
  new command, the profile, and the nine commands.

## [0.4.0] - 2026-09-17

GitHub Copilot CLI distribution through the Agent Plugins 1.0 format.

### Added

- Copilot marketplace manifest at `.github/plugin/marketplace.json`.
- Portable Copilot plugin manifest at `plugins/sdd/plugin.json`.
- README installation and local verification instructions for Copilot CLI.

## [0.3.0] - 2026-09-04

The toolkit's own prompts, commands, skills, and docs translated from
Spanish to English — the ecosystem convention for Claude Code plugins, and
more reliable for the model to follow. Generated spec/plan/tasks/validation
**content** is no longer hardcoded to Spanish: it now follows the target
project's constitution (or the user's language if none is declared).

### Changed

- **Breaking**: `RF-` requirement numbering renamed to `FR-` throughout
  commands, skills, and templates. Existing specs written under `RF-` are
  unaffected (historical artifacts, not rewritten) but new specs use `FR-`.
- EARS keywords now canonical in English (`WHEN`, `THE SYSTEM SHALL`,
  `IF...THEN`, `WHILE`, `WHERE`) instead of Spanish (`CUANDO`, `EL SISTEMA`,
  `SI...ENTONCES`, `MIENTRAS`, `DONDE`).
- Coupled section headers translated together to keep commands and
  templates in sync: `Hecho cuando:` → `Done when:`, `## Cierre de la
feature` → `## Feature closeout`, `PASA/FALLA/SIN COBERTURA` →
  `PASS/FAIL/NOT COVERED`, `Hecho ✅`/`Siguiente 🔜` → `Done ✅`/`Next 🔜`,
  `[NECESITA ACLARACIÓN]` → `[NEEDS CLARIFICATION]`, `**Estado:**` →
  `**Status:**`.
- `docs/constitution.md` principle 2 rewritten: the toolkit itself (prompts,
  commands, docs) is English; generated artifact **content** language is
  chosen by the target project's constitution, defaulting to the user's
  language. Every prompt must stay tolerant of whatever language it's
  addressed in.
- `sdd-flow` skill's `description` kept bilingual (English + Spanish trigger
  phrases) so it still activates regardless of the language the user writes
  in.
- `implement.md` made tolerant of the feature-closeout block's language for
  repos that adopted the toolkit before this change (e.g. a Spanish `##
Cierre de la feature` header).
- `docs/artefactos.md` renamed to `docs/artifacts.md`.
- `README.md`, `docs/ADOPTING.md`, `docs/roadmap.md`, `NOTICE`,
  `plugin.json`, and `marketplace.json` descriptions translated to English.
- Dogfood: `docs/constitution.md`, `docs/roadmap.md`, and
  `specs/001-sdd-toolkit/{spec,plan,tasks,validation}.md` (this repo's own
  artifacts, not a third-party adopter's) translated to English, including
  `RF-` → `FR-` and EARS keywords. This CHANGELOG's own past entries
  (0.1.0, 0.2.0) translated too, for the same reason.

## [0.2.0] - 2026-09-01

Flow improvements after applying the toolkit to a real repo with history.
The `0.2.0` tag sits on the merge commit into `main`.

### Added

- CI workflow (`.github/workflows/validate.yml`): runs `tests/validate.sh`
  on every push to `main` and every PR.
- Phase 7 (`/sdd:validate`) leaves an artifact: writes
  `specs/NNN-<slug>/validation.md` with the FR-by-FR table and the verdict.
  `allowed-tools` gains `Write` and `Skill`.
- New templates in `sdd-flow/templates/` (MIT): `roadmap.md`,
  `validation.md`, `CLAUDE.md`, and `AGENTS-sdd-section.md` (block to paste
  into the project's `AGENTS.md`: artifact tree, phase table, numbering /
  verification / precedence / no-deploy rules).
- `templates/plan.md`: `## Risks` section.
- `templates/tasks.md`: `## Feature closeout` block (checkboxes outside the
  `Tn` numbering: validation, roadmap, CHANGELOG, deploy, conventions).
- `spec-generator`: `specs/NNN` numbering rule (own counter, monotonic,
  never reused, not tied to the roadmap or historical FRs) and a
  `**Status:**` field under the spec's title (see `NOTICE`).
- `docs/roadmap.md` as a project-level artifact: `/sdd:spec` reads it when
  picking a number, `/sdd:validate` moves the feature to `Done ✅` when it
  closes.
- `docs/ADOPTING.md`: 8-step checklist for adopting SDD into a repo with
  history, with a worked example. Linked from `README` and
  `sdd-flow/SKILL.md`.
- `docs/artefactos.md`: canonical map of where each SDD artifact lives
  (path, who touches it, phase, source template) + numbering and
  precedence rules.

### Changed

- **Verification as a gate** (previously "tests as a gate"): admits a
  documented manual checklist with evidence when the project has no
  automated suite. Affects `commands/constitution.md`,
  `templates/constitution.md` (see `NOTICE`), `/sdd:implement`,
  `/sdd:validate`, and `sdd-flow/SKILL.md`.
- Phase 3 (`/sdd:clarify`): resolved clarifications are recorded in
  `spec.md § Clarifications`, not in `plan.md`. Reflected in the phase
  table.
- `/sdd:tasks`: always appends the "Feature closeout" block when
  generating `tasks.md`. `/sdd:implement` clarifies it doesn't implement
  it.
- `/sdd:plan`: also generates `## Risks`; "Test strategy" becomes
  "Verification strategy" (automated suite or manual checklist).
- `/sdd:change`: also updates `validation.md` if it already existed.
- `/sdd:constitution`: asks for a "product scope" principle; notes that
  the constitution and roadmap are the two project-level artifacts.
- `sdd-flow/SKILL.md`: new sections "Adopting into a repo with history" and
  "About `AGENTS.md`" (a content rule, not a length one); "Golden rules"
  gains precedence and the no-deploy rule for `docs/`/`specs/`.
- `sdd-flow`'s `description`: no longer claims it "installs" the
  templates; the body states where `templates/` lives depending on the
  install method, and that `spec-generator` brings the `spec.md` template.
- `docs/constitution.md` (the toolkit's own): principle 3 lists all four
  feature artifacts plus the roadmap; principle 6 becomes "verification as
  a gate" and includes `claude plugin validate --strict`.
- Dogfood: `specs/001-sdd-toolkit/` updated (`**Status:**` field,
  `## Risks`, `## Feature closeout`, "Later changes" section).
- `README`: rewritten — centered header and footer, badges (CI, version,
  license), up-to-date sections, dual-license note reordered.

## [0.1.0] - 2026-09-01

First version of the toolkit. Tag on `64ebc84`.

### Added

- SDD toolkit as a Claude Code plugin (`marketplace.json` + `plugin.json`),
  `sdd-flow` and `spec-generator` skills, 8 slash commands, base templates.
- `install.sh` for opencode / Claude Code without the plugin (`--target`,
  `--dry-run`, `--force`, idempotent).
- `tests/validate.sh` with a real `install.sh` smoke test (paths, prefix,
  idempotence, `--dry-run`, `--force`, error exits) against a temporary
  `HOME`.
- `allowed-tools` on the read-only commands: `clarify` (Read/Grep/Glob) and
  `validate` (+ Bash).
- `CHANGELOG.md`.

### Fixed

- **License**: material derived from MoureDev's course
  ([hello-sdd](https://github.com/mouredev/hello-sdd), Apache-2.0) was
  being redistributed as MIT. Now there's a dual license: MIT for the
  toolkit's own work and Apache-2.0 (`LICENSE-APACHE`, `NOTICE`) for the 4
  derived files.
- **Command names in the plugin**: `sdd-constitution.md`, etc. →
  `/sdd:sdd-constitution`. Renamed to the bare phase name
  (`constitution.md` → `/sdd:constitution`). `install.sh` now prefixes
  `sdd-` only when installing into a flat directory.
- **`install.sh --target` with no value** (`./install.sh --target`) used
  to abort with no message due to `set -e`; now it prints usage and exits 1.
- **opencode's commands path**: `~/.config/opencode/command/` →
  `~/.config/opencode/commands/` (the documented one).
- **Flow skill's name**: `sdd` → `sdd-flow` (`sdd` alone collides easily
  with other global skills).
- **README**: claimed the plugin leaves commands as `/sdd-*`; fixed to
  `/sdd:<phase>`. Added a warning against mixing plugin + script.

[Unreleased]: https://github.com/jandrescodes/sdd-toolkit/compare/0.9.0...HEAD
[0.9.0]: https://github.com/jandrescodes/sdd-toolkit/compare/0.8.1...0.9.0
[0.8.1]: https://github.com/jandrescodes/sdd-toolkit/compare/0.8.0...0.8.1
[0.8.0]: https://github.com/jandrescodes/sdd-toolkit/compare/0.7.1...0.8.0
[0.7.1]: https://github.com/jandrescodes/sdd-toolkit/compare/0.7.0...0.7.1
[0.7.0]: https://github.com/jandrescodes/sdd-toolkit/compare/0.6.2...0.7.0
[0.6.2]: https://github.com/jandrescodes/sdd-toolkit/compare/0.6.1...0.6.2
[0.6.1]: https://github.com/jandrescodes/sdd-toolkit/compare/0.6.0...0.6.1
[0.6.0]: https://github.com/jandrescodes/sdd-toolkit/compare/0.5.0...0.6.0
[0.5.0]: https://github.com/jandrescodes/sdd-toolkit/compare/0.4.0...0.5.0
[0.4.0]: https://github.com/jandrescodes/sdd-toolkit/compare/0.3.0...0.4.0
[0.3.0]: https://github.com/jandrescodes/sdd-toolkit/compare/0.2.0...0.3.0
[0.2.0]: https://github.com/jandrescodes/sdd-toolkit/compare/0.1.0...0.2.0
[0.1.0]: https://github.com/jandrescodes/sdd-toolkit/releases/tag/0.1.0
