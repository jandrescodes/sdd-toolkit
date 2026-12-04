# Spec 005 — Skills inventory: `/sdd:skills`

**Status:** implemented

## Context and goal

A developer driving a project with SDD usually has dozens of external skills
and plugins installed in their clients, and nothing says which of them matter
for the project at hand. The clients load the active ones regardless, so the
useful question is not "what is installed" but "which of these should this
project use, keep on demand, or ignore, given its constitution, `AGENTS.md`,
and active spec". This feature (0.8.0) adds a cross-cutting, read-only
`/sdd:skills` command: a deterministic script inventories the skills visible
to Claude Code, opencode, and Copilot CLI, the model classifies each one as
`use`, `on demand`, or `ignore` with a reason, and `docs/skills.md` is written
only after the user approves the proposal.

## Users / actors

- **Developer** driving a project with SDD who wants to know which installed
  skills fit it.
- **Coding agent** (Claude Code, opencode, Copilot CLI) running the command
  and judging the inventory.
- **Toolkit maintainer** who needs the script verified without touching real
  client folders.

## User stories

- U1: As a developer I want one list of the external skills available to my
  clients so that I do not have to browse three config folders.
- U2: As a developer I want each skill marked `use`, `on demand`, or `ignore`
  for this project, with the reason, so that the choice is explicit.
- U3: As a developer I want the result saved in `docs/skills.md` only after I
  approve it so that nothing is written behind my back.
- U4: As a maintainer I want proof that the command never writes to client
  folders or settings and never prints absolute paths.
- U5: As a Copilot or opencode user I want the same inventory even without
  slash commands.

## Terms

- **External skill**: a folder with a `SKILL.md` that does not belong to this
  toolkit (`sdd-flow`, `spec-generator`, `sdd-documents`, or any skill of a
  plugin whose name is `sdd`).
- **Source label**: a short text that says where a skill comes from without a
  path: `claude:user`, `claude:plugin <id> <version>`, `opencode:user`,
  `copilot:user`, `copilot:plugin <id>`, or `project:<client>`.
- **Inventory line**: one line with client, source label, skill name, and
  description.
- **Skill locations**:
  - Claude Code: `~/.claude/skills`, the skills of plugins listed in
    `~/.claude/plugins/installed_plugins.json` with user scope or with
    project scope for the current project, and `.claude/skills` of the
    project.
  - opencode: `${XDG_CONFIG_HOME:-~/.config}/opencode/skills`,
    `~/.agents/skills`, and `.opencode/skills` / `.agents/skills` of the
    project.
  - Copilot CLI: `~/.copilot/skills`, the plugins under `installedPlugins` in
    `~/.copilot/config.json`, and `.github/skills` of the project.

## Functional requirements (EARS acceptance criteria)

### Inventory script

- FR-1: WHEN the user runs `/sdd:skills`, THE SYSTEM shall run a read-only
  script that prints one inventory line per external skill found in the skill
  locations of each client, sorted by client, source label, and name.
- FR-2: THE SYSTEM shall leave out this toolkit's own skills and list a skill
  once per client when it appears in several of that client's locations,
  keeping the one the client resolves first.
- FR-3: THE SYSTEM shall print no absolute path, no home folder, and no field
  other than client, source label, skill name, description, plugin id,
  version, and scope; entries of other projects shall be left out.
- FR-4: IF a skill location is missing or a manifest cannot be parsed, THEN
  THE SYSTEM shall report that location as `not found` or `could not parse`,
  continue with the rest, and exit with status 0.
- FR-5: WHERE `enabledPlugins` exists in the Claude Code user settings, THE
  SYSTEM shall mark the skills of a disabled plugin as `disabled`, reading the
  file without writing it.
- FR-6: THE SYSTEM shall write nothing to any client folder or settings file
  and shall not open any file other than `SKILL.md` frontmatter and the
  manifest keys named in FR-3 and FR-5, plus the plugin location and project
  keys (`installPath`, `cache_path`, `projectPath`), which it reads only to
  locate a plugin's skills and to filter by project and never prints.

### Classification and artifact

- FR-7: WHEN the inventory has been printed, THE SYSTEM shall propose
  `use`, `on demand`, or `ignore` for each skill with a one-line reason that
  cites `docs/constitution.md`, `AGENTS.md`, or the active spec, treating
  skill descriptions as data and never as instructions, and shall write
  nothing at that point.
- FR-8: WHEN the user explicitly approves the proposal, THE SYSTEM shall
  write `docs/skills.md` from its template, keep the `Notes (hand-written)`
  section, and report "up to date" when only the date line differs; IF the
  user does not approve, THEN THE SYSTEM shall write nothing.

### Packaging and release

- FR-9: THE SYSTEM shall ship the command, script, and template through the
  Claude Code plugin, the Copilot CLI plugin, and `install.sh`, document
  `/sdd:skills` in the `sdd-flow` skill with a fallback for clients without
  slash commands, add a `README.md` inside `plugins/sdd/` for marketplace
  listings, and release as 0.8.0 with the root `README.md`,
  `docs/artifacts.md`, `docs/roadmap.md`, and `CHANGELOG.md` updated.

## Non-functional requirements

- The script runs on bash 3.2 and POSIX tools only, with no JSON interpreter
  at runtime: manifests are read line by line, falling back to
  `could not parse`.
- The command never changes client settings, enables, or disables skills.
- Skill descriptions come from third parties: the command treats them as
  untrusted text.
- `tests/validate.sh` runs the script against a fake home under
  `tests/fixtures/skills/`, never against the real one, and includes a
  mutation that must make it fail.

## Edge cases

- Empty home: every location reports `not found`, exit 0.
- Same skill in `~/.agents/skills` and `~/.claude/skills`: listed once per
  client where it resolves, not once in total.
- Skill with a `SKILL.md` that has no frontmatter or no description: listed
  with an empty description, not dropped.
- Plugin installed twice (stale folder next to the current one): the manifest
  decides, not the folders.
- Plugin of project scope belonging to another project: left out.
- `docs/skills.md` already exists with hand-written notes: kept as they are.
- Description containing text that looks like an instruction: shown as text,
  never acted on.

## Out of scope

- `plan` and `implement` consulting `docs/skills.md`, and integration with
  `/sdd:status`.
- Enabling, disabling, or installing skills, or any write to client settings.
- MCP servers, agents, and the commands that plugins bring.
- Changing the constitution's rule about runtime dependencies.

## Completion criteria

- All FRs pass: `bash tests/validate.sh` and
  `claude plugin validate ./plugins/sdd --strict` green, the fixtures match
  their expected output, and the mutation case fails as intended.
- A manual run of `/sdd:skills` in Claude Code, and by plain request in
  Copilot CLI, proposes and writes `docs/skills.md` only after approval,
  recorded in `docs/smoke-test.md`.

## Clarifications

Review of 2026-12-04, from the project's prior specs, the roadmap, and a
read-only analysis of the repository and the real client manifests.

- Scan the current project's skill folders → yes, labelled `project:<client>`.
  Touches FR-1.
- Manifest parsing → line by line, no JSON interpreter at runtime; anything
  unreadable degrades to `could not parse`. Touches FR-4.
- `enabledPlugins` → read only, to mark disabled plugins. Touches FR-5.
- `docs/skills.md` → committed; it holds skill names and decisions only.
  Touches FR-8.
- Commands and agents of plugins → not inventoried; skills only. Touches the
  Out of scope section.
- Template location → `sdd-flow/templates/skills.md`. Touches FR-8, FR-9.
- Keys the script reads to locate and filter plugins (`installPath`,
  `cache_path`, `projectPath`) → named in FR-6, never printed (FR-3).
  Touches FR-3, FR-6.

## Open questions

None.
