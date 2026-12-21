# Roadmap — sdd-toolkit

Cross-feature view of the toolkit itself. Project-level artifact (alongside
`docs/constitution.md`). Maintained by hand or by `/sdd:validate`.

Each Done / Next entry links the feature's folder.

## Done ✅

1. **SDD toolkit packaged** — the 8 phases as a Claude Code plugin +
   `install.sh` for opencode / Claude without the plugin; `sdd-flow` and
   `spec-generator` skills; `tests/validate.sh` as the quality gate.
   → `specs/001-sdd-toolkit/`
2. **0.2.0 flow improvements** — roadmap as an artifact, `AGENTS.md` rule,
   `CLAUDE.md` / `validation.md` / `roadmap.md` / `AGENTS-sdd-section.md`
   templates, `validation.md` as phase 7's output, verification as a gate
   for projects without a suite, `docs/ADOPTING.md`, `docs/artifacts.md`, CI.
   → `specs/001-sdd-toolkit/spec.md § Later changes` + `CHANGELOG.md`
3. **English toolkit, user-chosen spec language** — the toolkit's own
   prompts, commands, skills, and docs translated to English (the ecosystem
   convention for Claude Code plugins); `FR-` replaces `RF-`, EARS keywords
   canonical in English; spec/plan/tasks/validation **content** language now
   follows the target project's constitution (or the user's language if
   unset) instead of being hardcoded to Spanish; every prompt made tolerant
   of whatever language it's addressed in.
   → `specs/001-sdd-toolkit/spec.md § Later changes` + `CHANGELOG.md`
4. **GitHub Copilot CLI distribution** — Agent Plugins 1.0 manifests
   (`plugins/sdd/plugin.json`, `.github/plugin/marketplace.json`); Copilot
   exposes the skills only (no slash commands).
   → `specs/001-sdd-toolkit/spec.md § Later changes` + `CHANGELOG.md`
5. **Documentation profiles (0.5.0)** — `Docs profile: lite | formal`;
   `/sdd:docs` and the `sdd-documents` skill generate PRD, TRD, acceptance
   record, and scope change log into `deliverables/`; `/sdd:validate` now
   moves the feature to Done and refreshes `docs/schema.md`; `/sdd:change`
   records `CHG-n` entries.
   → `specs/002-docs-profiles/`
6. **Derived app-flow, UX brief, and delivery (0.6.0)** — `/sdd:docs` now
   generates `flow` (`docs/app-flow.md`), `ux` (`docs/ux-brief.md`), and
   `delivery` (`deliverables/delivery.md`); `Known limits` section in
   `validation.md`; template-reference check in `tests/validate.sh`.
   → `specs/003-derived-docs/`
7. **Hardening and quality (0.6.1)** — CI with `contents: read` and a pinned
   checkout, Dependabot, `install.sh --prune`, `tests/lint-docs.sh` with
   fixtures, signature tables, and a real-session test of `/sdd:docs`.
   → `CHANGELOG.md`
8. **Verifiable toolkit (0.7.0)** — `/sdd:status`, the spec-identifier
   linter with an opt-in Claude Code hook, and a local smoke test against the
   real clients.
   → `specs/004-verifiable-toolkit/`

9. **Patch 0.7.1** — Apache notices inside the plugin folder, English
   `install.sh` with `XDG_CONFIG_HOME`, root `AGENTS.md` with the release
   checklist, a real `Edit` payload for the hook tests.
   → `CHANGELOG.md`

10. **Skills inventory (0.8.0)** — `/sdd:skills`: a read-only inventory of the
    external skills visible to Claude Code, opencode, and Copilot CLI, classified
    `use` / `on demand` / `ignore` for the project and saved to `docs/skills.md`
    after approval; adds a README for the plugin folder.
    → [`specs/005-skills-inventory/`](../specs/005-skills-inventory/)

11. **Repository presentation (0.8.1)** — logo and social preview, a README
    recording of the status script, contribution and security guides, issue
    forms and a pull request template. Plugin contents unchanged.
    → `CHANGELOG.md`

12. **Community files** — `/sdd:docs community` proposes a security policy and,
    on GitHub projects, a pull request template; they are starter files,
    written once with every unknown left as a gap, and the spec-ID linter
    checks both.
    → [`specs/006-community-files/`](../specs/006-community-files/)

13. **Maintenance (0.9.0)** — the gate derives the command count, the
    document-name count and the README version badge from the files, runs
    `shellcheck` over the scripts when it is installed (required in CI), and
    the README no longer names client versions. No behavior change.
    → `CHANGELOG.md`

## Next 🔜

Nothing planned: pick the next feature from the backlog.

## Backlog · ideas 💡

_Every idea must respect `docs/constitution.md`._

- **`CONTRIBUTING.md` as a starter file** — the one community file left out of
  `/sdd:docs community`. It would need its own spec: its content (checks,
  commit format, release rules) depends on each project's conventions, so the
  toolkit would have to read `AGENTS.md` and leave most of it as gaps.
- **`plan` / `implement` reading `docs/skills.md`** — decide after using
  `/sdd:skills` in one or two real projects; at most one short FR in `plan`.
- **Support for Cursor or other agents** — today Claude Code, opencode, and
  GitHub Copilot CLI (skills only). Deferred until someone asks for it. Before
  any work, check whether Cursor already reads `AGENTS.md` and skills; it may
  only need documenting. Each new client adds surface to `install.sh`,
  `tests/smoke-clients.sh`, and the test matrix, and client CLIs change
  between versions.

## Discarded ✖

- **Automated semantic versioning (release-please or similar)** — the release
  is a checklist that keeps four versions in step, runs a local smoke test
  against the real clients (not automatable in CI), and uses annotated tags
  without `v`; release-please assumes `v` tags and a commit-message format
  the repo's conventions do not follow. It saves little and breaks several
  conventions. Reopen only if the release process changes.
