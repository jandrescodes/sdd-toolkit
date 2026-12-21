# sdd — Spec-Driven Development

Complete Spec-Driven Development flow for Claude Code, opencode, and GitHub
Copilot CLI: eight phases, from the project's principles to a validated
feature, each one leaving a versioned artifact in your repository.

## What it gives you

- **Eight phase commands**: `constitution`, `spec` (requirements in EARS
  notation), `clarify`, `plan`, `tasks`, `implement`, `validate`, and `change`.
- **Three cross-cutting commands**: `status` shows where the project stands and the
  next command; `docs` builds a PRD, technical doc, acceptance record,
  community files, and other documents from the artifacts, after you approve a proposal; `skills`
  (`/sdd:skills`) lists the external skills your clients can see and proposes which to use,
  keep on demand, or ignore.
- **Verification first**: tasks are implemented one at a time, each with a
  "Done when" check, and `validate` walks every requirement against evidence.
- **An opt-in hook** for Claude Code that flags spec identifiers leaking into
  code comments.

## Install

- **Claude Code**: `/plugin install sdd --marketplace jandrescodes/sdd-toolkit`
  (Claude Code 2.1.275 or later).
- **GitHub Copilot CLI**: install the plugin from the same repository; skills
  work, slash commands do not exist, so ask in plain language.
- **opencode**: run `install.sh --target opencode` from the repository.

Then say "start a project with SDD" and the `sdd-flow` skill takes it from
there.

## Licence

MIT, with Apache-2.0 for the bundled specification skill. See `LICENSE-APACHE`
and `NOTICE` in this folder, and `LICENSE` at the repository root.
