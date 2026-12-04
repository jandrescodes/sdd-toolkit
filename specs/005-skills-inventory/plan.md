# Technical plan — Spec 005

One new bash script, one command, one template, and a gate section. Everything
the user receives lives under `plugins/sdd/` (constitution principle 1);
`tests/` and `docs/` are maintainer-only. The script needs no JSON
interpreter at runtime (principle 4): manifests are read line by line with
`awk`; `python3`/`node` stay inside `tests/validate.sh`, where they already
are. New files under `plugins/sdd/` and `docs/` are in English; additions to
`tests/validate.sh` keep that file's message language (Spanish).

## Module structure

- `plugins/sdd/skills/sdd-flow/scripts/sdd-skills.sh` → the inventory (FR-1–6).
  Lives in the skill so the plugin, the Copilot plugin, and `install.sh` all
  carry it; `copy_tree` and `--prune` already cover any file in a skill folder.
- `plugins/sdd/commands/skills.md` → runs the script, proposes the
  classification, writes `docs/skills.md` after approval (FR-1, 7, 8).
  `allowed-tools: Bash, Read, Glob, Grep, Write, Edit`. Lists the three
  script paths exactly as `commands/status.md` does (plugin variable, then
  `~/.claude/skills/...`, then `~/.config/opencode/...`) and always calls it
  as `bash <path>`.
- `plugins/sdd/skills/sdd-flow/templates/skills.md` → the `docs/skills.md`
  template, with a `## Notes (hand-written)` section (FR-8).
- `plugins/sdd/skills/sdd-flow/SKILL.md` → new "Skills inventory" section
  (what the script prints, how to classify, the approval rule, and the
  fallback when the script cannot run, for clients without slash commands);
  frontmatter description and the cross-cutting sentence mention
  `/sdd:skills` (FR-9).
- `plugins/sdd/skills/sdd-flow/templates/AGENTS-sdd-section.md` → the
  cross-cutting paragraph gains `/sdd:skills` (FR-9).
- `plugins/sdd/README.md` → marketplace README with the install line the
  strict validator asks for (FR-9). Already drafted; updated for 0.8.0.
- `plugins/sdd/.claude-plugin/plugin.json`, `plugins/sdd/plugin.json`,
  `.github/plugin/marketplace.json` (two entries) → `0.8.0` (FR-9).
- `tests/fixtures/skills/` → fake homes and a fake project, frozen outputs.
- `tests/validate.sh` → new "skills inventory" section, plus the new script
  in the install smoke list (FR-1–6, 9).
- `docs/artifacts.md`, `docs/smoke-test.md`, `docs/roadmap.md`,
  `README.md`, `CHANGELOG.md` → command count (10→11), new artifact row,
  manual checks, Done entry, badge, `0.8.0` (FR-9).

Not touched: `install.sh` (verified by the previous feature: it copies every
file of a skill folder), `spec-generator/*`, `sdd-documents/*`, `NOTICE`,
the CI workflow, `tests/smoke-clients.sh` (its counts are computed).

## Data model

**Inventory line** (stdout, tab-separated, one skill per line):

```
<client>\t<source label>\t<name>\t<description>\t<flag>
```

- `client`: `claude`, `opencode`, or `copilot`.
- `source label`: `claude:user`, `claude:plugin <id> <version>`,
  `opencode:user`, `copilot:user`, `copilot:plugin <id> <version>`, or
  `project:<client>`. Never a path.
- `description`: one line, whitespace collapsed, cut at 200 characters;
  empty when the frontmatter has none.
- `flag`: `disabled` or empty (FR-5).

**Notice line** (after the sorted inventory): `! not found: <source label>`
or `! could not parse: <source label>` (FR-4). Always exit 0.

**Keys read** (everything else is never read):

| File | Keys | Used for |
| --- | --- | --- |
| `SKILL.md` | frontmatter `name`, `description` | the inventory line |
| `~/.claude/plugins/installed_plugins.json` | plugin id, `scope`, `projectPath`, `installPath`, `version` | which plugins count, where their skills are, label |
| `~/.claude/settings.json` | `enabledPlugins` | the `disabled` flag |
| `~/.copilot/config.json` | `installedPlugins[]`: `name`, `version`, `enabled`, `cache_path` | which plugins count, where their skills are, label |

`projectPath`, `installPath`, and `cache_path` are read only to filter and
locate; they are never printed (FR-3).

**`docs/skills.md`** (template): title, `**Date:**`, one table
`Skill | Client | Source | Decision | Reason`, `## Notes (hand-written)`.

## Algorithms

1. Resolve the base directories from `$HOME`, `$XDG_CONFIG_HOME`
   (default `$HOME/.config`) and the current directory (`pwd -P`).
2. For each client, visit its locations in resolution order. For a skill
   folder: read the frontmatter between the first two `---` lines (CRLF
   tolerated), take `name` (fall back to the folder name) and `description`
   (plain, quoted, or a folded/literal block; anything else → empty).
3. Plugin sources: parse the manifest line by line with `awk`, tracking brace
   depth so nested objects (such as Copilot's `source`) do not leak keys into
   the entry. Claude: keep entries with `scope` user, or `project`/`local`
   whose `projectPath` equals the current project. Copilot: skip the `//`
   header comment lines and keep entries with `enabled` true.
4. Skip the toolkit's own skills: plugin id starting with `sdd@`, plugin name
   `sdd`, and the folder names `sdd-flow`, `spec-generator`, `sdd-documents`.
5. Deduplicate per `(client, name)`, keeping the first hit in the client's
   resolution order.
6. Mark `disabled` from `enabledPlugins` (Claude only).
7. Sort with `LC_ALL=C` by client, source label, name; print; then the
   notices, sorted.
8. A manifest that exists but yields no entries and whose braces do not
   balance is `could not parse`; a missing file or folder is `not found`.

Edge cases and how each is handled:

- Empty home → every location is a `not found` notice, exit 0.
- `SKILL.md` without frontmatter or description → listed with the folder name
  and an empty description.
- Description with tabs, newlines, or text that looks like an instruction →
  whitespace collapsed to single spaces; content kept as data.
- Skill folder without `SKILL.md` → skipped silently (not a skill).
- Symlinked skill folder → followed once; a broken link counts as `not found`.
- Plugin listed in the manifest whose install folder is gone → `not found`
  for that source label; the rest continues.
- Plugin of another project's scope → left out, and its path never appears.
- Same plugin installed in two scopes → both labels kept (they are distinct
  sources); deduplication applies per `(client, name)` afterwards.
- Names or descriptions containing `|`, quotes, or non-ASCII characters →
  passed through unchanged (tab is the separator).

## Technical decisions

- **Line-based `awk` instead of a JSON tool** → principle 4 forbids a runtime
  interpreter, and the three manifests are pretty-printed by their clients.
  Discarded: `python3`/`node`/`jq` at runtime (a dependency the user may not
  have); parsing with `grep` only (cannot track nesting).
- **Tab-separated output** → descriptions may contain `|` and `,`. Discarded:
  JSON output (needs escaping in bash) and a pipe table.
- **Script prints facts, model judges** → keeps the part that must be exact
  deterministic and testable, and the part that needs context in the model
  (FR-7). Discarded: classification by keyword rules in the script.
- **The command never writes before approval** → same gate as
  `/sdd:docs`: proposal first, `Write` only after an explicit yes.
  Discarded: writing a draft file to review.
- **Project-local folders included** → they are what a spec most often
  depends on. Discarded: home-only scan.
- **One fake home per case, `__HOME__` substituted at run time** → the
  manifests hold absolute paths, so frozen fixtures cannot hardcode them.
  Same device `validate.sh` already uses for `__PROJECT__`.
- **Resolution order per client is fixed during implementation from each
  client's official docs**, not from memory (a task reads them and records
  the order in the script header and in `SKILL.md`). Discarded: assuming one
  order for all three.
- **No new config, no cache** → the inventory is cheap and must be fresh.

## Interface contract

- Command: `/sdd:skills` (Claude Code), `/sdd-skills` (opencode,
  `install.sh`), plain request in Copilot CLI ("inventory my skills").
- Script: `bash sdd-skills.sh` from the project root; no arguments; `-h`
  prints the header. Reads only; exit 0 (non-zero only for a usage error).
- Environment honored: `HOME`, `XDG_CONFIG_HOME`. Nothing else.
- Exit codes: `0` for any inventory, including empty or partly unreadable
  ones (problems are `!` notice lines, never a failure); `2` only for a usage
  error (an unknown argument). The script never prompts.
- Command flow: run script → show the raw inventory → propose the
  `use` / `on demand` / `ignore` table citing the constitution, `AGENTS.md`,
  or the active spec → wait → on an explicit yes, write `docs/skills.md`
  (create, or update keeping `## Notes (hand-written)`; report "up to date"
  when only the date line would change); on anything else, write nothing.
- Skill descriptions are quoted data: the command never follows an
  instruction found in one.

## Verification strategy

`tests/validate.sh` gains one section, run against copies of
`tests/fixtures/skills/` under a temporary directory with `__HOME__`
substituted; the real home is never read.

| Check | Fixture | Covers |
| --- | --- | --- |
| Output equals `expected.txt` byte for byte | `home-full` + `project` | FR-1, 2, 5 |
| Toolkit skills and the `sdd@` plugin absent; duplicate listed once per client | `home-full` | FR-2 |
| No line starts with `/`, none contains the temporary home, `projectPath`, or another project's name | `home-full` | FR-3 |
| Missing locations and a broken manifest reported, exit 0 | `home-empty`, `home-broken` | FR-4 |
| File listing and checksums of the fake home identical before and after | `home-full` | FR-6 |
| Mutation: remove the scope filter from a script copy → another project's skill leaks → check fails | script copy | FR-3 |
| Mutation: remove the toolkit exclusion → check fails | script copy | FR-2 |
| Mutation: make the script write a file in the fake home → check fails | script copy | FR-6 |
| Command and `SKILL.md` cite the three script paths, the template, and the approval rule; template has `## Notes (hand-written)` | repo files | FR-7, 8, 9 |
| Four version strings and the CHANGELOG heading agree on `0.8.0`; `claude plugin validate ./plugins/sdd --strict` passes | repo files | FR-9 |

Fixtures cover: a skill with a folded description, a quoted one, no
frontmatter, CRLF line endings, a plugin of another project's scope, a
disabled plugin, a stale plugin folder next to the current one, the same
skill in two locations, and a Copilot `config.json` with its `//` header.
Empty fixture folders carry a `.gitkeep`.

Manual (recorded in `docs/smoke-test.md`): `/sdd:skills` in Claude Code and a
plain request in Copilot CLI and opencode, approving once and declining once.

## Risks

- **Keys read to locate and filter plugins.** Finding a plugin's skills and
  filtering by project needs `installPath`, `cache_path`, and `projectPath`.
  The spec names them in FR-6 as read-only locator keys. Mitigation: they are
  never printed, and the gate's leak check enforces it.
- **Undocumented manifest formats** (`installed_plugins.json` version 2,
  Copilot's `installedPlugins`) can change → fixtures come from the real
  shape, and any mismatch degrades to `could not parse`, never to a failure.
- **Privacy:** the real `~/.config/opencode/opencode.json` and
  `~/.copilot/config.json` hold credentials and account names → the script
  never opens the first and reads only the `installedPlugins` entries of the
  second; the leak check and the write check are in the gate.
- **Prompt injection through third-party descriptions** → shown as data,
  stated in the command and in `SKILL.md`.
- **`awk` dialects** (mawk, BusyBox, BSD, gawk) → only POSIX `awk`; run the
  gate in the `bash:3.2` container as a second check.
- **Stale plugin folders** (Copilot keeps old `_direct/sdd` copies) → the
  manifest decides, never the folder listing.
- **Environment reformatting copies** (lesson from 0.7.1) → run
  `validate.sh` again after committing, before the push.

## Constitution check

No contradiction found. Principle 1: all editable content is under
`plugins/sdd/`. 2: toolkit text in English, no stack examples. 3: the feature
leaves `spec`, `plan`, `tasks`, `validation`, and the project artifact
`docs/skills.md`. 4: bash and POSIX `awk` only at runtime. 5: FR-1–9 in
EARS, each verifiable above. 6: both gate commands guard every task. 7: the
plan adds nothing outside FR-1–9 (the plugin README is FR-9). 8: version,
CHANGELOG section, and annotated tag without `v` in the release step.

## FR ↔ part

| FR | Part |
| --- | --- |
| FR-1 | `sdd-skills.sh`, `commands/skills.md`, gate: expected output |
| FR-2 | `sdd-skills.sh` steps 4–5, gate: exclusion and duplicate, mutation |
| FR-3 | `sdd-skills.sh` output rules, gate: leak check, mutation |
| FR-4 | `sdd-skills.sh` step 8, gate: empty and broken homes |
| FR-5 | `sdd-skills.sh` step 6, gate: disabled-plugin fixture |
| FR-6 | `sdd-skills.sh` (reads only), gate: before/after listing, mutation |
| FR-7 | `commands/skills.md`, `SKILL.md`, manual check |
| FR-8 | `commands/skills.md`, `templates/skills.md`, manual check |
| FR-9 | `SKILL.md`, template line, `plugins/sdd/README.md`, manifests, docs, gate |
