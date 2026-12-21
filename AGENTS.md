# AGENTS.md — sdd-toolkit

Spec-Driven Development toolkit: one source of truth in `plugins/sdd/`, shipped
as a Claude Code plugin, a Copilot CLI plugin and an `install.sh` for opencode.
Principles live in `docs/constitution.md`; the map of artifacts in
`docs/artifacts.md`.

## Commands

- `bash tests/validate.sh` — quality gate (JSON, frontmatter, versions, fixtures, install smoke, shellcheck).
  `shellcheck` runs over every script when it is installed and is required in CI.
- `claude plugin validate ./plugins/sdd --strict` — Claude manifest. Also a gate.
- `bash tests/smoke-clients.sh` — real clients, local only; never in CI or in the gate.

Both gate commands must pass before a task counts as closed.

## Conventions

- Edit only under `plugins/sdd/`; everything else is a copy or an example.
  `LICENSE-APACHE` and `NOTICE` exist at the root and inside `plugins/sdd/`
  and must stay identical (the gate compares them).
- Prompts, commands, skills, docs and script output are in English; generated
  spec content follows the target project's language.
- No spec, task or ticket identifiers in code comments or in this file.
- `assets/` holds the repo's own brand (README icon, vector master, GitHub
  social preview) and the README recording. `assets/demo.gif` is generated:
  after changing what `sdd-status.sh` prints, run `vhs assets/demo.tape` from
  the root and look at the result. The social preview and the repository
  description are set by hand on GitHub; the image does not travel with a push.
- Contribution rules live in `CONTRIBUTING.md`, vulnerability reporting in
  `SECURITY.md`, and the forms in `.github/`; keep them in step with the
  commands above.
- Fixtures that hold absolute paths (client manifests) write `__HOME__` and
  `__PROJECT__`; the gate copies them to a temporary directory and substitutes
  the real paths there. The `.gitignore` keeps `tests/fixtures/skills/**/.claude/`
  tracked even though `.claude/` is ignored elsewhere.

## Release

1. Bump the version in the five places the gate checks (both `plugin.json`
   files, both entries of `.github/plugin/marketplace.json` and the version
   badge in `README.md`).
2. Add the `CHANGELOG.md` section (move what sits under `[Unreleased]`) and the
   `docs/roadmap.md` entry.
3. Run both gate commands, then `bash tests/smoke-clients.sh`.
4. Push `main` and wait for green CI.
5. Annotated tag without `v`: `git tag -a X.Y.Z -m "X.Y.Z — <topic>"`, then push it.
6. GitHub Release titled `X.Y.Z — <topic>` with What's new / Changed / Update.
