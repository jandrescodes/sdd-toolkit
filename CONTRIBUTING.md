# Contributing to sdd-toolkit

Thanks for helping. The toolkit has one source of truth, `plugins/sdd/`; the
plugin for Claude Code, the Copilot CLI plugin and `install.sh` all ship from it.

## Ground rules

- Edit only under `plugins/sdd/`. Everything else is a copy or an example.
  `LICENSE-APACHE` and `NOTICE` exist at the root and inside `plugins/sdd/`
  and must stay identical (the gate compares them).
- Prompts, commands, skills, docs and script output are in English. Generated
  spec content follows the target project's language.
- Spec, task and ticket identifiers (`FR-n`, `NFR-n`, `CHG-n`, `Tn`) stay in
  `specs/`; they do not appear in code comments, `AGENTS.md`, `CLAUDE.md`,
  `README.md` or `CHANGELOG.md`.
- Comments explain why (a business rule, an invariant, a workaround), never what.

## Checks

Both commands must pass before a change counts as done:

```
bash tests/validate.sh                          # quality gate (shellcheck when installed)
claude plugin validate ./plugins/sdd --strict   # Claude plugin manifest
```

Other checks:

```
bash tests/lint-docs.sh docs/app-flow.md                    # shape of a generated document
bash plugins/sdd/skills/sdd-flow/scripts/lint-spec-ids.sh   # spec identifiers in comments
bash tests/smoke-clients.sh                                 # real clients, local only
```

The smoke test needs the client CLIs, so it never runs in CI. Its checklist
and results are in [`docs/smoke-test.md`](./docs/smoke-test.md).

## Commits and pull requests

- Conventional commits, one line: `type(scope): description`. Type and scope
  in English, description in Spanish, imperative (`feat(sdd): agregar …`).
- Group related changes into one commit by area; tests travel with their fix.
- Describe in the pull request what changed and how you checked it.

## Versioning and releases

Semantic versioning. The canonical version lives in
`plugins/sdd/.claude-plugin/plugin.json`, and every release carries a git tag
**without the `v` prefix** (`0.8.0`) on the matching `main` commit; tags from
0.7.1 on are annotated. The release checklist is in
[`AGENTS.md`](./AGENTS.md) and the history in [`CHANGELOG.md`](./CHANGELOG.md).

## Licensing

Contributions to the repo's own work are MIT. Files derived from MoureDev's
course stay Apache-2.0 (see the License section of the README).
