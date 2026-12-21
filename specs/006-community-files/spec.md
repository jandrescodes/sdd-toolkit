# Spec 006 — Community files: `/sdd:docs community`

**Status:** implemented ✅

## Context and goal

A project adopting SDD usually lacks the files GitHub looks for to receive
contributions and vulnerability reports: a security policy and a pull request
template. Writing them by hand tends to produce either empty boilerplate or
invented details (a security contact that does not exist). This feature
(0.9.0) adds a `community` document to `/sdd:docs` and to the `sdd-documents`
skill that proposes a security policy and a pull request template for the
target project, fills only what the project itself states, leaves every other
gap marked, and writes nothing without approval. Unlike the other documents of
`/sdd:docs`, these are not derived views: once written they belong to the
project.

## Users / actors

- **Developer** adopting SDD in a project that has no security policy or pull
  request template.
- **Coding agent** (Claude Code, opencode, Copilot CLI) running the action.
- **Toolkit maintainer** who needs the identifier rules enforced on these
  files and proof that nothing is invented.

## User stories

- U1: As a developer I want a starter security policy so that people know how
  to report a vulnerability.
- U2: As a developer I want a starter pull request template so that
  contributors are reminded to ask for a spec when a change needs one.
- U3: As a developer I want every detail the toolkit cannot know left marked
  as a gap so that nothing false is published.
- U4: As a developer I want existing files left alone so that my own wording
  is never overwritten.
- U5: As a maintainer I want these files checked for spec identifiers like
  the other project documents so that the rule holds in practice.

## Terms

- **Community files**: the security policy (`SECURITY.md` at the repository
  root) and the pull request template
  (`.github/PULL_REQUEST_TEMPLATE.md`).
- **Starter file**: a file written once and then owned by the project. It
  carries no derived-view header and is never regenerated or compared against
  the SDD artifacts.
- **Gap**: a detail the toolkit cannot know, written as
  `TODO: provide <what is missing>`.
- **GitHub signal**: the repository has a `.github/` folder, or one of its git
  remotes points to github.com.

## Functional requirements (EARS acceptance criteria)

- FR-1: THE SYSTEM shall accept `community` as a document name in
  `/sdd:docs` and in the `sdd-documents` skill.
- FR-2: WHEN `community` is requested, THE SYSTEM shall propose the files it
  would write and wait for approval of each file before writing it.
- FR-3: WHERE the repository has a GitHub signal, THE SYSTEM shall include the
  pull request template in the proposal.
- FR-4: IF the repository has no GitHub signal, THEN THE SYSTEM shall propose
  only the security policy.
- FR-5: IF a community file already exists, THEN THE SYSTEM shall leave it
  untouched and report that it was skipped; a security policy located in
  `.github/` or `docs/` counts as existing.
- FR-6: IF the project's docs profile is `lite`, THEN THE SYSTEM shall warn
  that community files are not part of that profile and ask for confirmation
  before proposing anything.
- FR-7: THE SYSTEM shall write each community file in the content language
  that the project's constitution declares, or in the user's language when it
  declares none.
- FR-8: THE SYSTEM shall leave the security contact in the security policy as
  a gap and shall not invent it.
- FR-9: THE SYSTEM shall leave the supported versions in the security policy
  as a gap.
- FR-10: THE SYSTEM shall write in the pull request template a single line
  that asks for a spec when the change touches the data schema, permissions,
  or business rules.
- FR-11: THE SYSTEM shall take the verification line of the pull request
  template from the `Commands` section of the project's `AGENTS.md`, and
  leave it as a gap when that section does not exist.
- FR-12: THE SYSTEM shall not include `FR-`, `Tn`, or `CHG-` identifiers or
  task blocks in any community file.
- FR-13: THE SYSTEM shall write community files without a derived-view
  header.
- FR-14: WHEN community files are written, THE SYSTEM shall list every
  remaining gap at the end of its reply.
- FR-15: WHEN the spec-identifier linter runs, THE SYSTEM shall check the
  full content of both community files for forbidden identifiers.
- FR-16: THE SYSTEM shall keep the output of `/sdd:status` unchanged.
- FR-17: THE SYSTEM shall mention in the adoption checklist that
  `/sdd:docs community` can propose the community files when the project
  lacks them.

## Non-functional requirements

- No runtime dependencies beyond `bash` and what the clients ship with.
- The action works in the three clients; where slash commands do not exist
  (Copilot CLI), the skill alone triggers it.
- No existing document name of `/sdd:docs` changes behavior.

## Edge cases

- The repository has no remotes and no `.github/`: only the security policy
  is proposed (FR-4).
- A security policy exists only in `.github/` or `docs/`: no second one is
  proposed at the root (FR-5).
- Only one of the two files already exists: the other is still proposed
  (FR-5 applies per file).
- The user approves one file and rejects the other: only the approved one is
  written.
- `AGENTS.md` does not exist: the verification line is a gap (FR-11).
- The project's constitution declares no content language and the user writes
  in a language other than English: that language is used (FR-7).
- A project already copies the identifier linter into its CI: after the
  change, those two files start being checked there too (FR-15).

## Out of scope

- Issue forms, an issue `config.yml`, `CONTRIBUTING.md`, and a code of
  conduct.
- Pull request or merge request templates for hosts other than GitHub.
- Updating, regenerating, or diffing a community file that already exists.
- Any mention of the community files in the output of `/sdd:status`.
- `plan` or `implement` reading `docs/skills.md`.
- Support for Cursor or other clients.
- The 0.9.0 maintenance work (derived counts in docs, `shellcheck` over the
  scripts): it changes no behavior and needs no spec.

## Completion criteria

- Every FR verified by `bash tests/validate.sh`, with fixtures for the linter
  and a mutation that proves it fails when an identifier is inserted.
- `claude plugin validate ./plugins/sdd --strict` passes.
- One real session per case — `formal` profile, `lite` profile, and an
  existing file — with `claude -p --plugin-dir ./plugins/sdd` in a temporary
  project.

## Open questions

None.
