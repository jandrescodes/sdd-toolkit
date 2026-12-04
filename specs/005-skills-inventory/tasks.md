# Tasks — Spec 005

Tasks under 30 min, ordered by dependency. Each one: its FRs, a checkbox, and
a verifiable "Done when:" line. Paths are under `plugins/sdd/` unless stated.
The script must run on bash 3.2 with POSIX tools and `awk`.

## Fixtures

- [x] T1. Create the fake homes and project under `tests/fixtures/skills/`:
      `home-full` (user skills for the three clients, a folded description, a
      quoted one, one with no frontmatter, one with CRLF, the same skill in
      two locations, a Claude `installed_plugins.json` with user, project of
      this project, and project of another project entries, a stale plugin
      folder, a `settings.json` with one disabled plugin, a Copilot
      `config.json` with its `//` header and nested `source` objects, and an
      installed `sdd` plugin), `home-empty`, `home-broken` (truncated
      manifests), and `project` (skill folders for each client). Absolute
      paths in manifests use `__HOME__`; empty folders carry `.gitkeep`.
      (FR-1, 2, 3, 4, 5)
      Done when: `find tests/fixtures/skills -type f | wc -l` lists every case
      above, both manifests parse as the real shapes seen on this machine
      (keys named in the plan), and `grep -rn '/home/' tests/fixtures/skills`
      finds nothing.

## Script

- [x] T2. Create `skills/sdd-flow/scripts/sdd-skills.sh` skeleton: header
      comment (usage, what it reads, output format, bash 3.2 note), `-h`,
      exit 2 on an unknown argument, base directories from `HOME`,
      `XDG_CONFIG_HOME` and `pwd -P`, and the notice helper. Before writing
      the resolution order of each client, read its official documentation
      and record the order in the header.
      (FR-1, 4)
      Done when: `bash sdd-skills.sh -h` prints the header, `bash
    sdd-skills.sh --x` exits 2, a run against `home-empty` exits 0, and the
      header states a resolution order for claude, opencode, and copilot.
- [x] T3. Add the `SKILL.md` frontmatter reader: `name` (folder name as
      fallback) and `description` (plain, quoted, folded or literal block,
      none), CRLF tolerated, whitespace collapsed, cut at 200 characters.
      (FR-1)
      Done when: run against the fixture skills, each of the five description
      cases prints the expected one-line text, and the no-frontmatter skill
      prints its folder name with an empty description.
- [x] T4. Scan the user and project skill folders of the three clients and
      print sorted tab-separated lines with source labels (`claude:user`,
      `opencode:user`, `copilot:user`, `project:<client>`).
      (FR-1, 3)
      Done when: against `home-full` and `project` the lines for those four
      label kinds appear sorted by client, source label, and name, and no
      line starts with `/`.
- [x] T5. Parse the Claude `installed_plugins.json` line by line: keep user
      scope and project scope whose `projectPath` is the current project,
      drop other projects, read the plugin's skills from `installPath`, label
      `claude:plugin <id> <version>`; read `enabledPlugins` from the user
      settings and mark `disabled`.
      (FR-1, 3, 5, 6)
      Done when: against `home-full` the plugin skills of this project and the
      user scope are listed, the other project's skills and its path are
      absent, and the disabled plugin's skills carry the `disabled` flag.
- [x] T6. Parse the Copilot `config.json` `installedPlugins` entries: skip
      `//` header lines, track brace depth so nested objects add no keys,
      keep `enabled` plugins, read skills from `cache_path`, label
      `copilot:plugin <id> <version>`.
      (FR-1, 3)
      Done when: against `home-full` the enabled Copilot plugin's skills are
      listed once, a nested `source` key never appears in the output, and the
      stale plugin folder next to it is not listed.
- [x] T7. Leave out the toolkit's own skills (`sdd-flow`, `spec-generator`,
      `sdd-documents`, plugin id `sdd@*` or name `sdd`) and deduplicate per
      client and name following the order recorded in T2.
      (FR-2)
      Done when: against `home-full` none of the toolkit's skills appears, the
      skill present in two locations is listed once per client, and the
      surviving line is the one the recorded order says.
- [x] T8. Report `! not found: <label>` and `! could not parse: <label>` after
      the sorted inventory, never fail, never open any file beyond `SKILL.md`
      frontmatter and the keys named in the plan.
      (FR-4, 6)
      Done when: `home-empty` prints only `not found` notices and exits 0,
      `home-broken` prints `could not parse` for the broken manifests plus the
      rest of the inventory and exits 0, and the script's reads (checked with
      `strace -e trace=openat` or by reading the code) include no
      `opencode.json`.

## Gate

- [x] T9. Add the "skills inventory" section to `tests/validate.sh`: copy the
      fixtures to a temporary directory, substitute `__HOME__`, run the script
      with that `HOME` from `project`, compare to `expected.txt`
      (`expected-empty.txt`, `expected-broken.txt` for the other homes), and
      check that no line starts with `/` or contains the temporary home or
      another project's name. Add `scripts/sdd-skills.sh` to the install
      smoke list.
      (FR-1, 2, 3, 4, 5)
      Done when: `bash tests/validate.sh` prints the new checks and ends with
      `OK — sin problemas.`, and editing one line of `expected.txt` makes it
      fail.
- [x] T10. Add the no-write check and the mutations: file listing and
      checksums of the fake home identical before and after the run, plus
      three mutated copies of the script (scope filter removed, toolkit
      exclusion removed, a write added) that must each make the gate fail.
      (FR-2, 3, 6)
      Done when: `bash tests/validate.sh` passes with the real script and the
      three mutation checks report that the mutated copy was detected.

## Command and skill

- [x] T11. Create `templates/skills.md` (title, `**Date:**`, table `Skill |
    Client | Source | Decision | Reason`, `## Notes (hand-written)`) and
      `commands/skills.md` (frontmatter, the three script paths called with
      `bash`, proposal table with reasons citing the constitution,
      `AGENTS.md`, or the spec, descriptions treated as data, write only after
      an explicit yes, "up to date" rule, keep the notes section).
      (FR-1, 7, 8)
      Done when: `bash tests/validate.sh` passes its frontmatter and
      template-reference checks for the new command, and `grep -c
    'Notes (hand-written)' templates/skills.md` is 1.
- [x] T12. Add the "Skills inventory" section to `skills/sdd-flow/SKILL.md`
      (script paths, classification rules, approval rule, fallback when the
      script cannot run) and mention `/sdd:skills` in its description and in
      the cross-cutting line of `templates/AGENTS-sdd-section.md`; extend the
      gate with a check that the section, the three paths, and the fallback
      exist.
      (FR-7, 8, 9)
      Done when: the new gate check passes, and removing the section from a
      copy of `SKILL.md` makes it fail.

## Docs

- [x] T13. Update `plugins/sdd/README.md` and the root `README.md` (new
      command, command count 10→11, "three cross-cutting"), and
      `docs/artifacts.md` (the `docs/skills.md` row, the script row, "The 11
      commands"). Root `README.md` and the plugin README carry no spec
      identifiers.
      (FR-9)
      Done when: `bash tests/validate.sh` passes (including the spec-ID lint
      of both READMEs) and `grep -n '11' README.md docs/artifacts.md` shows
      the new count where the old one stood.

## Verification with real clients

- [x] T14. Run `/sdd:skills` in Claude Code in a throwaway repo: once approving
      (the file `docs/skills.md` appears with the notes section) and once
      declining (no file written), and record both in `docs/smoke-test.md`.
      (FR-7, 8)
      Done when: `docs/smoke-test.md` has two dated rows with the client
      version and result, and the declined run left `git status` clean.
- [x] T15. Run the same request in Copilot CLI and in opencode (`/sdd-skills`
      after `install.sh --target opencode --force`), one approval and one
      decline each if the client allows, and record them in
      `docs/smoke-test.md`; a client that cannot run is recorded as a known
      limit, not as a pass.
      (FR-7, 8)
      Done when: the results table has rows for both clients with date,
      version, and result, or a known-limit note with its reason.
- [x] T16. Run `bash tests/validate.sh` inside the `bash:3.2` container with
      podman and record the result in `docs/smoke-test.md`.
      (FR-1, 2, 3, 4, 5, 6)
      Done when: the container run ends with `OK — sin problemas.` and the
      result row is in `docs/smoke-test.md`.

## Release preparation

- [x] T17. Bump the version to `0.8.0` in the four places the gate checks,
      add the `CHANGELOG.md` `[0.8.0]` section and compare links, update the
      README badge, and add the roadmap entry for this feature.
      (FR-9)
      Done when: `bash tests/validate.sh` and `claude plugin validate
    ./plugins/sdd --strict` both pass, and `grep -rn '0.7.1'
    plugins/sdd/.claude-plugin/plugin.json plugins/sdd/plugin.json
    .github/plugin/marketplace.json` finds nothing.

## Feature closeout

_Standalone checkboxes, outside the `Tn` numbering — not implemented via
`/sdd:implement`. Only items verifiable from the repo are listed; the commits,
CI run, tag and GitHub Release are release steps, not tracked here._

- [x] Verify all FRs (`/sdd:validate` → `specs/005-skills-inventory/validation.md`).
- [x] Confirm `/sdd:validate` moved the feature to `Done ✅` in
      `docs/roadmap.md`, linking this folder.
- [x] `CHANGELOG.md` has the `[0.8.0]` section.
- [x] Record any new convention discovered (for example, fixtures that hold
      absolute paths use `__HOME__`) in `AGENTS.md`.
