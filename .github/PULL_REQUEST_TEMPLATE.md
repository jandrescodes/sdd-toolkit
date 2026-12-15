## What and why

<!-- What changes and the reason, in a few sentences. Link the issue: "Closes #123". -->

## Type

- [ ] Fix
- [ ] Feature (command, phase, document or template)
- [ ] Docs only
- [ ] Tests or CI
- [ ] Release (version bump)

## How I checked it

<!-- The command you ran and what you saw. For a change in a command or skill, also how you exercised it in a client. -->

- [ ] `bash tests/validate.sh` passes
- [ ] `claude plugin validate ./plugins/sdd --strict` passes
- [ ] `bash tests/smoke-clients.sh` passes (only if client behavior changed; local only)

## Checklist

- [ ] Source edits are under `plugins/sdd/`; the rest is a copy or an example
- [ ] User-facing change has its `CHANGELOG.md` entry
- [ ] README or `docs/` updated if commands, install or artifacts changed
- [ ] No spec or task identifiers in code comments or in `AGENTS.md`, `README.md`, `CHANGELOG.md`
- [ ] Commits follow `type(scope): descripción` (see `CONTRIBUTING.md`)
