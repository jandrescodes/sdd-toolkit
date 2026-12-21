<div align="center">

<img src="assets/icon.png" alt="sdd-toolkit" width="96">

# sdd-toolkit

**The complete Spec-Driven Development (SDD) flow packaged as skills and
slash commands for [Claude Code](https://claude.com/claude-code) and
[opencode](https://opencode.ai), with portable skills for
[GitHub Copilot](https://github.com/features/copilot).**

[![validate](https://github.com/jandrescodes/sdd-toolkit/actions/workflows/validate.yml/badge.svg)](https://github.com/jandrescodes/sdd-toolkit/actions/workflows/validate.yml)
&nbsp;[![plugin](https://img.shields.io/badge/plugin-0.9.0-2f81f7)](./CHANGELOG.md)
&nbsp;![license](https://img.shields.io/badge/license-MIT%20%2B%20Apache--2.0-blue)

<em>The spec is the contract: if it isn't there, it isn't implemented.<br>
Every phase leaves a versioned artifact in the repo.</em>

</div>

---

## Why

An AI agent writes code fast and drifts from what you meant. SDD fixes the
order: the agreed spec comes first, and every phase leaves a versioned
artifact in the repo, so intent, plan, tasks and evidence stay reviewable.

- **Eight phases, one command each**, from the project's principles to a
  validated feature, plus a status report, a documents generator, and a skills inventory.
- **Verification first**: tasks are implemented one at a time, each with a
  "Done when" check, and `validate` walks every requirement against evidence.
- **One source, three clients**: the same skills and commands ship to Claude
  Code, opencode and GitHub Copilot CLI.
- **Checked, not assumed**: a quality gate and a smoke test against the real
  client CLIs back every release.

| Client                 | How it installs                   | What you get                          |
| ---------------------- | --------------------------------- | ------------------------------------- |
| Claude Code            | plugin (`/plugin install`)        | commands, skills, opt-in spec-ID hook |
| opencode               | `install.sh --target opencode`    | commands (`/sdd-<phase>`) and skills  |
| GitHub Copilot CLI     | plugin (`copilot plugin install`) | skills only (ask in natural language) |
| Claude Code, no plugin | `install.sh --target claude`      | commands (`/sdd-<phase>`) and skills  |

## See it work

Ask where the flow stands at any point: `/sdd:status` prints a short,
read-only report, and its last line says which command comes next. The
recording runs the script behind it at five points of one sample feature:

<div align="center">

<img src="assets/demo.gif" alt="Terminal recording: the status script reports the phase, the task and requirement counts and the next command, from specification to a closed feature" width="720">

</div>

Each phase leaves a versioned artifact in the repo.

## Installation

### Claude Code — plugin _(recommended)_

```
/plugin marketplace add jandrescodes/sdd-toolkit
/plugin install sdd@sdd-toolkit
```

Update with `/plugin update sdd`. Commands are `/sdd:<phase>`.

### GitHub Copilot CLI — plugin

```
copilot plugin marketplace add jandrescodes/sdd-toolkit
copilot plugin install sdd@sdd-toolkit
```

The plugin exposes the portable `sdd-flow`, `spec-generator`, and
`sdd-documents` skills.
Copilot discovers them from the Agent Plugins 1.0 manifest and the same
`plugins/sdd/skills/` source used by the other clients. Inspect them with
`copilot skill list`.

### opencode, or Claude Code without the plugin — script

```
git clone https://github.com/jandrescodes/sdd-toolkit
cd sdd-toolkit
./install.sh --target both        # claude | opencode | both
```

Copies to `~/.claude/{skills,commands}/` and/or
`~/.config/opencode/{skills,commands}/` (`$XDG_CONFIG_HOME/opencode/` when
that variable is set). Options: `--dry-run` (writes
nothing), `--force` (overwrites destinations that differ), `--prune` (deletes
installed toolkit files that no longer exist in the source; without it they
are only reported). Idempotent.

> **Pick one path.** Installing the plugin and also running
> `install.sh --target claude` duplicates every phase (`/sdd:spec` and
> `/sdd-spec`). On opencode, `install.sh --target opencode` is enough.

### Requirements

`bash` (the commands call the status and inventory scripts with it) and one of
the clients below. The client versions last checked are listed in
[`docs/smoke-test.md`](./docs/smoke-test.md).

### Uninstall

- **Claude Code plugin:** `/plugin uninstall sdd@sdd-toolkit` (or
  `claude plugin uninstall sdd@sdd-toolkit`).
- **Copilot CLI plugin:** `copilot plugin uninstall sdd`.
- **Script install:** delete the `sdd-flow`, `sdd-documents` and
  `spec-generator` folders and the `sdd-*.md` commands from the directories it
  copied to (`~/.claude/` and/or `~/.config/opencode/`). `--prune` only removes
  files that no longer exist in the source.

## Quick start

New project _(commands shown as the plugin form; with the script they're
`/sdd-<phase>`)_:

1. Copy the templates from `sdd-flow/templates/` — `constitution.md` and
   `roadmap.md` to `docs/`, `CLAUDE.md` and `AGENTS.md` to the root — and
   paste the `AGENTS-sdd-section.md` block into your `AGENTS.md`.
2. `/sdd:constitution` — agree on the project's principles.
3. `/sdd:spec <feature>` — guided interview → `spec.md`.
4. `/sdd:clarify` → `/sdd:plan` → `/sdd:tasks`.
5. `/sdd:implement 1`, `/sdd:implement 2`, … one task at a time.
6. `/sdd:validate` when done → `specs/NNN-<slug>/validation.md`.

**Repo with history** (existing MVP, scattered conventions)**?** Don't start
from scratch: [`docs/ADOPTING.md`](./docs/ADOPTING.md).

## The flow

Eight phases, each with its artifact and slash command, plus three
cross-cutting commands: `docs`, which builds project documents, `status`,
which reports where the flow stands, and `skills`, which inventories the
external skills your clients can see (all below).

| #   | Phase          | Artifact                                            | Command         |
| --- | -------------- | --------------------------------------------------- | --------------- |
| 1   | Constitution   | `docs/constitution.md`                              | `constitution`  |
| —   | Roadmap        | `docs/roadmap.md` <sub>(by hand or validate)</sub>  | _(template)_    |
| 2   | Specification  | `specs/NNN-<slug>/spec.md` <sub>(FRs in EARS)</sub> | `spec`          |
| 3   | Clarification  | `spec.md` § Clarifications                          | `clarify`       |
| 4   | Planning       | `specs/NNN-<slug>/plan.md`                          | `plan`          |
| 5   | Tasks          | `specs/NNN-<slug>/tasks.md`                         | `tasks`         |
| 6   | Implementation | code + verification <sub>(one task at a time)</sub> | `implement <n>` |
| 7   | Validation     | `specs/NNN-<slug>/validation.md`                    | `validate`      |
| 8   | Change         | updated spec <sub>(before code)</sub>               | `change <req>`  |

How you invoke each command depends on the install method:

- **Plugin** (Claude Code) — `/sdd:constitution`, `/sdd:spec`, …
- **Script** (flat directory) — `/sdd-constitution`, `/sdd-spec`, … <sub>(the
  script prefixes `sdd-` to avoid collisions)</sub>

The entry point is the **`sdd-flow`** skill (explains the flow and brings the
templates); phase 2 is driven by **`spec-generator`** (requirements
interview); documents are built by **`sdd-documents`**. Full map of
artifacts and paths: [`docs/artifacts.md`](./docs/artifacts.md).

## Beyond the phases

### Status

`/sdd:status [spec]` (`/sdd-status` with the script; on Copilot CLI just ask
"where are we in the SDD flow?") prints, in at most 25 lines, the active spec,
its phase, task counts, the FRs no task references, the verification state,
and the next command. It writes nothing.

### Skills inventory

`/sdd:skills` (`/sdd-skills` with the script; on Copilot CLI just ask for the
skills inventory) lists the external skills that Claude Code, opencode, and
Copilot CLI can see for this project, flags the ones disabled, and proposes
`use`, `on demand`, or `ignore` for each, with a reason taken from your
constitution, `AGENTS.md`, or the active spec. It only reads the clients' skill
folders and manifests; it never enables, disables, or installs a skill, and
writes `docs/skills.md` only after you approve the proposal.

### Spec identifiers stay out of code

`FR-n`, `NFR-n`, `CHG-n` and `Tn` belong in `specs/`, not in code comments or
in `AGENTS.md`, `CLAUDE.md`, `README.md` and `CHANGELOG.md`.
`plugins/sdd/skills/sdd-flow/scripts/lint-spec-ids.sh` checks it (copy it into
your CI), and the Claude Code plugin ships an opt-in hook that reports a leak
right after a Write or Edit (`Spec IDs check: warn` in `AGENTS.md`). Details in
[`docs/ADOPTING.md`](./docs/ADOPTING.md).

### Project documents

`/sdd:docs <prd|trd|acceptance|changes|delivery|schema|flow|ux|community> [feature]`
(`/sdd-docs` with the script; on Copilot CLI just ask for the document) derives
a PRD, a TRD, an acceptance record, a scope change log, a delivery package, a
schema document, an app flow, or a UX brief from the existing specs, plans, and
validations; `community` instead writes a security policy and a pull request
template from templates. It is a cross-cutting command, not a ninth phase, and nothing is
written until you approve the proposal.

- The client-facing documents (including `deliverables/delivery.md`) go to
  `deliverables/` (excluded from deploy and proposed for `.gitignore`). The
  internal ones go to `docs/schema.md`, `docs/app-flow.md`, and
  `docs/ux-brief.md`; `/sdd:validate` refreshes the schema when a feature
  closes.
- One line in the SDD section of `AGENTS.md` sets the **Docs profile**:
  `lite` (default) asks for confirmation on every client-facing document,
  `formal` enables them.
- Only closed features appear in them, and they are derived views: the specs
  prevail if they disagree. The exception is `community` (`SECURITY.md`,
  `.github/PULL_REQUEST_TEMPLATE.md`): starter files written once, never
  regenerated.

## Documentation

| Document                                         | What it covers                                              |
| ------------------------------------------------ | ----------------------------------------------------------- |
| [`docs/artifacts.md`](./docs/artifacts.md)       | where every artifact lives and who writes it                |
| [`docs/ADOPTING.md`](./docs/ADOPTING.md)         | adopting SDD in a repo with history, CI linter, hook opt-in |
| [`docs/smoke-test.md`](./docs/smoke-test.md)     | the client smoke test, manual checklist and results         |
| [`docs/constitution.md`](./docs/constitution.md) | the toolkit's own principles                                |
| [`docs/roadmap.md`](./docs/roadmap.md)           | shipped features and backlog                                |
| [`CHANGELOG.md`](./CHANGELOG.md)                 | per-version history                                         |

## Repo structure

```
plugins/sdd/                             single source of truth (skills + commands)
  skills/sdd-flow/templates/             artifact templates (MIT)
  skills/sdd-documents/templates/        document templates: prd, trd, acceptance, changes, delivery, schema, app-flow, ux-brief, security, pull-request (MIT)
  skills/spec-generator/spec-template.md spec template (Apache-2.0)
docs/constitution.md · docs/roadmap.md   the toolkit's own SDD artifacts (living example)
docs/app-flow.md · docs/ux-brief.md      the toolkit's own derived documents (generated by `/sdd:docs`)
docs/artifacts.md                        canonical map: where each artifact lives
docs/ADOPTING.md                         adopting SDD into a repo with history
specs/NNN-<slug>/                        the toolkit's own spec + plan + tasks + validation, one folder per feature
deliverables/                            the toolkit's own client-facing documents (PRD, TRD, acceptance record, delivery)
assets/icon.png                          README icon (not shipped with the plugin)
assets/symbol.svg · social-preview.png   logo master (SVG) and the GitHub social preview (1280×640)
assets/demo.gif · demo.tape              README recording and the VHS script that regenerates it (`vhs assets/demo.tape`)
install.sh                               distribution for opencode / Claude without the plugin
AGENTS.md · CLAUDE.md                    commands, conventions and release checklist for working on this repo
CONTRIBUTING.md · SECURITY.md             contribution rules and how to report a vulnerability
.github/                                 CI workflow, dependabot, issue and pull request templates
tests/validate.sh                        quality gate (JSON + frontmatter + version + template references + install.sh smoke test + status and linter fixtures + shellcheck over the scripts)
tests/smoke-clients.sh                   local check against the real Claude Code / Copilot CLI / opencode (see docs/smoke-test.md)
CHANGELOG.md                             per-version history
```

This repo is built with its own flow: the artifacts in `docs/` and
`specs/` are real.

## Contributing

Edits go under `plugins/sdd/`; both gate commands (`bash tests/validate.sh` and
`claude plugin validate ./plugins/sdd --strict`) must pass. Rules, commit
format and the release flow are in [`CONTRIBUTING.md`](./CONTRIBUTING.md);
per-version history is in [`CHANGELOG.md`](./CHANGELOG.md). Security reports:
[`SECURITY.md`](./SECURITY.md).

## License

Dual license:

- **MIT** — the repo's own work: `install.sh`, `tests/validate.sh`, the 11
  slash commands, the `sdd-flow` and `sdd-documents` skills with their templates
  (`roadmap.md`, `validation.md`, `CLAUDE.md`, `AGENTS-sdd-section.md`,
  `plan.md`, `tasks.md`, and the document templates), and the plugin
  manifests. See [`LICENSE`](./LICENSE).
- **Apache License 2.0** — files derived from MoureDev's course
  ([hello-sdd](https://github.com/mouredev/hello-sdd), Apache-2.0):
  `spec-generator/SKILL.md`, `spec-generator/spec-template.md`,
  `sdd-flow/templates/AGENTS.md`, and
  `sdd-flow/templates/constitution.md`. See
  [`LICENSE-APACHE`](./LICENSE-APACHE) and [`NOTICE`](./NOTICE).
  Both files are also kept inside `plugins/sdd/` (identical, checked by the
  gate) so plugin installs carry them, and `install.sh` copies them next to
  `spec-generator` and `sdd-flow` so the notices travel with the installed
  skills.

---

<div align="center">

**Credits** — The SDD method, EARS notation applied this way, the spec
template, and the idea for the `spec-generator` skill come from the free
Spec-Driven Development course by **[Brais Moure (MoureDev)](https://moure.dev)**
· [video](https://youtube.com/live/5HaOxAAA5qI)
· [hello-sdd](https://github.com/mouredev/hello-sdd)

This repository only **packages** that flow as a plugin and an install
script. All credit for the method goes to MoureDev.

</div>
