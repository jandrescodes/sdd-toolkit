# Client smoke test

`bash tests/smoke-clients.sh` checks the plugin against the real client CLIs
found on `PATH` (Claude Code, Copilot CLI, opencode). It needs no model
session and no login. It is a local check: it is not part of
`tests/validate.sh` or CI, because the CLIs are not on the CI runner and their
output changes between releases. The gate only runs `bash -n` on it.

Run it before a release and record the result in the table below.

## Offline checks (confirmed against the real CLIs)

The script runs with `HOME`, `COPILOT_HOME` and the `XDG_*` directories
pointing to a temporary directory, GitHub and Copilot tokens unset, no stdin,
and a 60-second limit per call. A timeout or a login prompt is reported as
"needs manual check" and does not count as a failure. A client that is not
installed is skipped.

| Client      | Check                                                                                                                                                         |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Claude Code | `claude plugin validate ./plugins/sdd --strict` passes                                                                                                        |
| Copilot CLI | `copilot plugin install ./plugins/sdd` succeeds (the deprecation warning for direct installs is printed as a note, not a failure)                             |
| Copilot CLI | `copilot plugin list` shows `sdd` at the manifest version                                                                                                     |
| Copilot CLI | `copilot skill list` shows `sdd-flow`, `spec-generator`, `sdd-documents`                                                                                      |
| Copilot CLI | the installed copy has no `hooks.json`, no `hooks/hooks.json`, and no `hooks` key in its `plugin.json`                                                        |
| opencode    | `opencode debug paths` reports a config directory inside the temporary directory; otherwise the opencode checks abort before installing                       |
| opencode    | `install.sh --target both` succeeds into the temporary home                                                                                                   |
| opencode    | `opencode debug skill` lists each of the three skills exactly once (opencode 1.x only; "needs manual check" where the subcommand no longer exists)            |
| opencode    | the `sdd-*` command files in the config directory match the commands in the plugin                                                                            |
| All         | after each client, nothing changed under its real install locations (`~/.claude/{skills,commands,plugins,settings.json}`, `~/.copilot`, `~/.config/opencode`) |

The guard on the opencode path was exercised by forcing `XDG_CONFIG_HOME` to a
directory outside the temporary one: the opencode check failed, the script
exited 1, and nothing was installed (opencode only created an empty
`opencode/` directory there).

Known limits:

- The real-home check looks at the install locations listed above, not at the
  whole `~/.claude`: an open Claude Code session writes transcripts there and
  would fail the run every time.
- The 60-second timeout and the "needs manual check" paths were exercised
  only with fake clients (a `claude` that prints "Please log in", a `copilot`
  whose `plugin install` sleeps 70 s) on a restricted `PATH`, not with a real
  client.
- opencode 2.4.2 no longer has `opencode debug skill`, which the skill-listing
  check used (1.18.34 had it). The script reports that check as "needs manual
  check" when the subcommand is unknown; the install and command-file checks
  still run.
- Copilot CLI 1.0.117 renamed the installed copy's folder from
  `installed-plugins/_direct/sdd` to `sdd-<hash>`; the script looks for both.
  The layout is not a documented interface, so a future change will show up
  as "installed copy not found" (a failure, never a false pass).
- Copilot copies the whole plugin folder, so the installed copy contains
  `claude-hooks/hooks.json` and `.claude-plugin/plugin.json`. Neither is in a
  location Copilot discovers; whether a live Copilot session fires the hook is
  the manual check below.
- The `/sdd:docs community` runs (2026-12-20) were non-interactive. In the
  first run with a Spanish constitution the model translated the gap prefix
  (`TODO: indicar ...`); the skill now states that `TODO: provide` is never
  translated, and the re-run passed. In one `lite` run Claude Code could not
  read the templates outside the project until the plugin folder was passed
  with `--add-dir`. The gate decline was given in the same prompt, and the
  confirmation and the approval came in one reply, so showing each file before
  writing it is covered only by the skill text, not by a run.

## Manual checklist (needs a model session)

Do these in a scratch project with the plugin installed, and fill in the
results table.

**Claude Code**

1. Ask to "start a project with SDD": the `sdd-flow` skill triggers.
2. Run `/sdd:status` in a repo with a feature in progress: it prints the
   active spec, phase, tasks, and a final `Next:` line within 25 lines.
3. Hook, `Spec IDs check: warn` in `AGENTS.md`: ask Claude to write a code
   comment citing a spec identifier. After the write, the agent receives the
   finding and rewrites the comment.
4. Hook, `Spec IDs check: off` (or no line): the same request prints nothing.

**opencode** (installed with `install.sh --target opencode`)

5. `/sdd-status` runs and prints the same report shape.
6. The `sdd-flow` skill triggers from a natural-language request.

**Copilot CLI**

7. Ask in natural language for the SDD status of a repo: the `sdd-flow` skill
   applies the rules from the files.
8. Write a file with a spec identifier in a comment: no hook fires and no
   finding is reported (Copilot does not load the Claude hook).

## Results

| Date       | Client                                                     | Check                                | Result                                                                                                                                                                     |
| ---------- | ---------------------------------------------------------- | ------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-11-28 | Claude Code 2.1.332                                        | offline (`smoke-clients.sh`)         | pass                                                                                                                                                                       |
| 2026-11-28 | Copilot CLI 1.0.105                                        | offline (`smoke-clients.sh`)         | pass (direct-install deprecation warning noted)                                                                                                                            |
| 2026-11-28 | opencode 1.18.34                                           | offline (`smoke-clients.sh`)         | pass                                                                                                                                                                       |
| 2026-11-28 | Copilot CLI 1.0.117                                        | offline (`smoke-clients.sh`)         | pass after the folder-name fix (16 passed, 0 failed)                                                                                                                       |
| 2026-11-28 | opencode 1.18.34                                           | guard with config path outside       | pass (aborted before installing, exit 1)                                                                                                                                   |
| 2026-11-29 | Claude Code 2.1.332                                        | offline (`smoke-clients.sh`)         | pass (0.7.1)                                                                                                                                                               |
| 2026-11-29 | Copilot CLI 1.0.117                                        | offline (`smoke-clients.sh`)         | pass; the installed copy carries `NOTICE` and `LICENSE-APACHE`                                                                                                             |
| 2026-11-29 | opencode 2.4.2                                             | offline (`smoke-clients.sh`)         | install and 10 command files pass; skill listing needs a manual check (`debug skill` removed)                                                                              |
| 2026-11-29 | fake `claude` and `copilot`                                | timeout and login paths              | pass (both reported as needs manual check, exit 0)                                                                                                                         |
| 2026-11-28 | Claude Code 2.1.332                                        | manual 1: `sdd-flow` trigger         | pass (`claude -p`: "start a project with SDD" selected `sdd:sdd-flow`)                                                                                                     |
| 2026-11-28 | Claude Code 2.1.332                                        | manual 2: `/sdd:status`              | pass (`claude -p`: report ended in `Next: /sdd:constitution`)                                                                                                              |
| 2026-11-28 | Claude Code 2.1.332                                        | manual 3: hook with `warn`           | pass (agent received `a.sh:1: FR-3` after the Write)                                                                                                                       |
| 2026-11-28 | Claude Code 2.1.332                                        | manual 4: hook with `off`            | pass (no feedback after the same Write)                                                                                                                                    |
| 2026-12-04 | Claude Code 2.1.336                                        | `/sdd:skills`: approve               | pass (`claude -p --plugin-dir`: 46 skills proposed, then "yes" wrote only `docs/skills.md` with an empty `## Notes (hand-written)` and no absolute path)                   |
| 2026-12-04 | Claude Code 2.1.336                                        | `/sdd:skills`: decline               | pass (the proposal alone wrote nothing; after "no", `git status` stayed clean)                                                                                             |
| 2026-12-04 | Copilot CLI 1.0.117                                        | skills inventory by request: approve | pass (`copilot -p --plugin-dir --add-dir --allow-all-tools`: ran `sdd-skills.sh`, "yes" wrote only `docs/skills.md`, empty notes, no absolute path)                        |
| 2026-12-04 | Copilot CLI 1.0.117                                        | skills inventory by request: decline | pass ("no" wrote nothing; `git status` clean)                                                                                                                              |
| 2026-12-04 | opencode 2.4.2                                             | `/sdd-skills`: approve               | pass (`opencode run -m opencode/deepseek-v4.1-flash-free`, after `install.sh --target opencode --force`: "yes" wrote only `docs/skills.md`, empty notes, no absolute path) |
| 2026-12-04 | opencode 2.4.2                                             | `/sdd-skills`: decline               | pass ("no" wrote nothing; `git status` clean)                                                                                                                              |
| 2026-12-04 | `bash:3.2` container (podman)                              | `bash tests/validate.sh`             | pass (bash 3.2.57 on Alpine, `python3` and `git` added with `apk`; ends in `OK — sin problemas.`; includes the skills-inventory checks and mutations)                      |
| 2026-12-04 | Claude Code 2.1.336 · Copilot CLI 1.0.117 · opencode 2.4.2 | offline (`smoke-clients.sh`)         | pass (0.8.0: 13 passed, 0 failed; opencode skill listing needs a manual check, `debug skill` removed; 11 command files installed)                                          |
| 2026-12-15 | Claude Code 2.1.347 · Copilot CLI 1.0.117 · opencode 2.5.1 | offline (`smoke-clients.sh`)         | pass (0.8.1: 13 passed, 0 failed; opencode skill listing needs a manual check, `debug skill` removed; 11 command files installed)                                          |
| 2026-11-28 | opencode 1.18.34                                           | manual 5: `/sdd-status`              | needs manual check (command ran, but the script was not in the install paths it looks in; install with `install.sh --target opencode` and retry)                           |
| 2026-11-28 | opencode 1.18.34                                           | manual 6: `sdd-flow` trigger         | needs manual check (model call failed: "This API key has expired")                                                                                                         |
| 2026-12-04 | opencode 2.4.2                                             | manual 5: `/sdd-status`              | pass (`opencode run -m opencode/deepseek-v4.1-flash-free`: read the installed script and reported phase 4 with `Next: /sdd-plan`)                                          |
| 2026-12-04 | opencode 2.4.2                                             | manual 6: `sdd-flow` trigger         | pass (same model: "start a project with SDD" loaded `sdd-flow` and proposed the constitution)                                                                              |
| 2026-11-28 | Copilot CLI 1.0.105                                        | manual 7: status by request          | pass (`copilot -p --plugin-dir`: `sdd-flow` loaded; reported phase 1 and `/sdd:constitution`)                                                                              |
| 2026-11-28 | Copilot CLI 1.0.105                                        | manual 8: no hook fires              | pass (`copilot -p --plugin-dir`: the file was written and no hook feedback arrived)                                                                                        |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session A (formal, github remote), proposal | pass (`claude -p --plugin-dir`: proposed `SECURITY.md` and `.github/PULL_REQUEST_TEMPLATE.md` in Spanish, wrote nothing, listed 2 gaps; PR verification line `npm test` from `## Commands`) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session A, approve both | **fail** (`--continue`: both files written, Spanish, no header, no `FR-`/`Tn`/`CHG-`, one spec line, verification `npm test`; but the two gaps were written as `TODO: indicar ...`, not the fixed English prefix `TODO: provide ...` the skill requires) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session A, third run | pass (new `-p` call: proposed nothing, both files reported as skipped, md5 unchanged) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session A re-run after the gap-prefix wording fix, proposal | pass (`claude -p --plugin-dir`, new temp project: proposed both files in Spanish, wrote nothing, listed 2 gaps written as `TODO: provide ...`; PR verification line `npm test`) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session A re-run, approve both | pass (`--continue`: both files written, Spanish, no header, no `FR-`/`Tn`/`CHG-`, one spec line, verification `npm test`; `grep -c 'TODO: provide' SECURITY.md` = 2 (versions, contact), 0 `TODO: indicar`; reply lists both gaps) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session A re-run, third run | pass (new `-p` call: proposed nothing, both files skipped, no gaps, md5 of both files unchanged) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session B (lite, github remote), decline at the gate | pass (`claude -p --plugin-dir`: warned that community files are not part of `lite`; the decline was given in the same prompt; `ls` showed no `SECURITY.md` and no `.github/`) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session B, fresh request, warning again | pass (new `-p` call in the same dir: asked for confirmation again and said it is asked on every run; nothing written)  |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session B, confirm, approve security, decline template | pass (`--continue` with `--add-dir` for the plugin folder: only `SECURITY.md` written, no `.github/`; 2 `TODO: provide ...` gaps (versions, contact); no `FR-`/`Tn`/`CHG-`; reply listed written, declined and both gaps. Note: the file was written without showing its content first, because approval came in the same reply as the confirmation. Without `--add-dir` the first attempt could not read the templates outside the project and wrote nothing; that is a client permission limit, not a skill failure) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session C1 (git init, no remote, no `.github/`), proposal | pass (`claude -p --plugin-dir --add-dir`: proposed only `SECURITY.md`, English per the constitution, 2 `TODO: provide ...` gaps; said the pull request template was left out because there is no `.github/` folder and no GitHub remote; `ls -A` showed only `AGENTS.md`, `docs`, `.git`) |
| 2026-12-20 | Claude Code 2.1.353 | `/sdd:docs community`: session C2 (only `.github/SECURITY.md`), proposal | pass (reported `SECURITY.md` skipped because `.github/SECURITY.md` exists; proposed no root policy; the `.github/` folder counted as the GitHub signal, so only `.github/PULL_REQUEST_TEMPLATE.md` was proposed, with `npm test`, no gaps; not approved; md5 of `.github/SECURITY.md` unchanged (`441e2a19...`), `ls -A` showed no new files) |
| 2026-12-20 | Claude Code 2.1.353 · Copilot CLI 1.0.117 · opencode 2.5.1 | offline (`smoke-clients.sh`)         | pass (0.9.0: 13 passed, 0 failed; opencode skill listing needs a manual check, `debug skill` removed; 11 command files installed) |

The manual checks were run non-interactively (`claude -p`, `copilot -p
--plugin-dir`, `opencode run`) in a throwaway repo. Points 5 and 6 were rerun
on 2026-12-04 with a free opencode model and the default config.

The `/sdd:skills` runs (2026-12-04) answered the proposal in a second call: Claude Code with `--resume --fork-session`, Copilot CLI with `--resume`, opencode with `-s <id> --fork -- "<answer>"` (`--continue` hung until the timeout). Copilot CLI needs `--add-dir` for the plugin folder and `--allow-all-tools`, or it denies running the script and falls back to the by-hand rules.

Copy any failure into "Known limits" above with the client version.
