#!/usr/bin/env bash
# smoke-clients.sh — checks the plugin in each client CLI found on PATH
# (Claude Code, opencode, Copilot CLI) without any model session.
#
#   bash tests/smoke-clients.sh
#
# Local only: it is not part of tests/validate.sh or CI (the CLIs are not on
# the CI runner and their output can change between releases). The gate runs
# `bash -n` on this file and nothing more.
#
# Isolation: HOME, COPILOT_HOME and the XDG_* directories point to a temporary
# directory that is deleted on exit, GitHub/Copilot tokens are unset, and every
# client call runs with a 60-second timeout and no standard input. After each
# client the script fails it if anything changed under that client's real
# install locations (taken from the real HOME) since the script started.
#
# Exit: 0 unless a client that is present failed. A missing client is skipped;
# a timeout or a login prompt is reported as "needs manual check" and does not
# count as a failure.
#
# SDD_SMOKE_REAL_HOME overrides the real HOME used by the after-run check (for
# testing the script itself).
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN="$ROOT/plugins/sdd"
REAL_HOME="${SDD_SMOKE_REAL_HOME:-$HOME}"

T="$(mktemp -d)"
MARKER="$(mktemp)"
trap 'rm -rf "$T" "$MARKER"' EXIT

mkdir -p "$T/home/.config" "$T/copilot" "$T/xdg/data" "$T/xdg/state" "$T/xdg/cache"
export HOME="$T/home" COPILOT_HOME="$T/copilot"
export XDG_CONFIG_HOME="$T/home/.config" XDG_DATA_HOME="$T/xdg/data"
export XDG_STATE_HOME="$T/xdg/state" XDG_CACHE_HOME="$T/xdg/cache"
unset GITHUB_TOKEN GH_TOKEN COPILOT_GITHUB_TOKEN GITHUB_COPILOT_TOKEN ANTHROPIC_API_KEY

passed=0; failed=0; skipped=0
manual=()

pass()   { printf '  ✓ %s\n' "$1"; passed=$((passed + 1)); }
fail()   { printf '  ✗ %s\n' "$1"; failed=$((failed + 1)); }
skip()   { printf '  - %s\n' "$1"; skipped=$((skipped + 1)); }
manual() { printf '  ? %s (needs manual check)\n' "$1"; manual+=("$1"); }

# timeout command: GNU timeout, Homebrew's gtimeout, or none (watchdog below)
TIMEOUT_BIN=""
if command -v timeout >/dev/null 2>&1; then TIMEOUT_BIN="timeout"
elif command -v gtimeout >/dev/null 2>&1; then TIMEOUT_BIN="gtimeout"; fi

# run <command...>: 60-second limit, no stdin. Output in RUN_OUT, status in
# RUN_RC (124 on timeout).
RUN_OUT=""; RUN_RC=0
run() {
  local out="$T/run.out" pid wd
  if [ -n "$TIMEOUT_BIN" ]; then
    "$TIMEOUT_BIN" 60 "$@" </dev/null >"$out" 2>&1; RUN_RC=$?
  else
    "$@" </dev/null >"$out" 2>&1 & pid=$!
    ( sleep 60; kill "$pid" 2>/dev/null ) >/dev/null 2>&1 & wd=$!
    wait "$pid"; RUN_RC=$?
    kill "$wd" 2>/dev/null; wait "$wd" 2>/dev/null
    [ "$RUN_RC" -eq 143 ] && RUN_RC=124
  fi
  RUN_OUT="$(cat "$out")"
}

# needs_login: true when the last run timed out or asked to sign in
needs_login() {
  [ "$RUN_RC" -eq 124 ] && return 0
  printf '%s' "$RUN_OUT" | grep -qiE 'log ?in|sign ?in|authenticat|unauthori[sz]ed|not logged'
}

# real_dirs_check <client> <path...>: fail the client if anything under the
# given real locations is newer than the marker created at script start.
real_dirs_check() {
  local client="$1" changed="" p f
  shift
  for p in "$@"; do
    [ -e "$p" ] || continue
    f="$(find "$p" -newer "$MARKER" 2>/dev/null | head -n 3)"
    [ -n "$f" ] && changed="$changed$f"$'\n'
  done
  if [ -n "$changed" ]; then
    fail "$client: files changed under the real home: $(printf '%s' "$changed" | tr '\n' ' ')"
  else
    pass "$client: real home untouched"
  fi
}

# plugin version declared in the Claude manifest (the canonical one)
VERSION="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$PLUGIN/.claude-plugin/plugin.json" | head -n 1)"

# Each check_<client> prints the client's version and runs its checks.
check_claude() {
  echo "Claude Code:"
  if ! command -v claude >/dev/null 2>&1; then skip "claude not found on PATH"; return; fi
  run claude --version; echo "  version: $RUN_OUT"
  run claude plugin validate "$PLUGIN" --strict
  if needs_login; then manual "claude plugin validate"
  elif [ "$RUN_RC" -eq 0 ]; then pass "claude plugin validate --strict"
  else fail "claude plugin validate --strict (exit $RUN_RC): $(printf '%s' "$RUN_OUT" | tail -n 3 | tr '\n' ' ')"; fi
  real_dirs_check claude "$REAL_HOME/.claude/skills" "$REAL_HOME/.claude/commands" "$REAL_HOME/.claude/plugins" "$REAL_HOME/.claude/settings.json"
}

check_copilot() {
  echo "Copilot CLI:"
  if ! command -v copilot >/dev/null 2>&1; then skip "copilot not found on PATH"; return; fi
  run copilot --version; echo "  version: $(printf '%s' "$RUN_OUT" | head -n 1)"
  run copilot plugin install "$PLUGIN"
  if needs_login; then manual "copilot plugin install"
  elif [ "$RUN_RC" -ne 0 ]; then fail "copilot plugin install (exit $RUN_RC): $(printf '%s' "$RUN_OUT" | head -n 2 | tr '\n' ' ')"
  else
    pass "copilot plugin install"
    printf '%s' "$RUN_OUT" | grep -qi 'deprecat' && echo "    note: Copilot reports direct plugin installs as deprecated"
    run copilot plugin list
    if printf '%s' "$RUN_OUT" | grep -qE "(^|[^[:alnum:]_-])sdd \(v$VERSION\)"; then pass "plugin list shows sdd v$VERSION"
    else fail "plugin list does not show sdd v$VERSION"; fi
    run copilot skill list
    local s
    for s in sdd-flow spec-generator sdd-documents; do
      if printf '%s' "$RUN_OUT" | grep -qE "^[[:space:]]*$s - "; then pass "skill list shows $s"
      else fail "skill list does not show $s"; fi
    done
    local inst="" bad="" d
    for d in "$COPILOT_HOME"/installed-plugins/_direct/sdd "$COPILOT_HOME"/installed-plugins/_direct/sdd-*; do [ -d "$d" ] && inst="$d" && break; done
    [ -d "$inst" ] || fail "installed copy not found under $COPILOT_HOME/installed-plugins/_direct"
    [ -f "$inst/hooks.json" ] && bad="$bad hooks.json"
    [ -f "$inst/hooks/hooks.json" ] && bad="$bad hooks/hooks.json"
    grep -q '"hooks"' "$inst/plugin.json" 2>/dev/null && bad="$bad plugin.json:hooks"
    if [ -d "$inst" ] && [ -z "$bad" ]; then pass "installed copy has no default hooks file or manifest hooks key"
    elif [ -n "$bad" ]; then fail "installed copy exposes hooks:$bad"; fi
  fi
  real_dirs_check copilot "$REAL_HOME/.copilot"
}

check_opencode() {
  echo "opencode:"
  if ! command -v opencode >/dev/null 2>&1; then skip "opencode not found on PATH"; return; fi
  run opencode --version; echo "  version: $RUN_OUT"
  run opencode debug paths
  local cfg
  cfg="$(printf '%s\n' "$RUN_OUT" | awk '$1 == "config" { print $2; exit }')"
  case "$cfg" in
    "$T"/*) pass "opencode config path is inside the temporary directory" ;;
    *) fail "opencode config path is outside the temporary directory (${cfg:-unknown}); aborting before installing"
       real_dirs_check opencode "$REAL_HOME/.config/opencode"; return ;;
  esac
  if ! bash "$ROOT/install.sh" --target both >"$T/install.out" 2>&1; then
    fail "install.sh --target both: $(tail -n 2 "$T/install.out" | tr '\n' ' ')"
  else
    pass "install.sh --target both"
    run opencode debug skill
    if needs_login; then manual "opencode debug skill"
    elif printf '%s' "$RUN_OUT" | grep -qi 'unknown subcommand'; then
      # opencode 2.x dropped `debug skill`; without it the skills cannot be listed offline.
      manual "opencode skill listing (\`debug skill\` no longer exists in this opencode)"
    else
      local s n
      for s in sdd-flow spec-generator sdd-documents; do
        n="$(printf '%s\n' "$RUN_OUT" | grep -c "\"name\": \"$s\"")"
        if [ "$n" -eq 1 ]; then pass "debug skill lists $s once"
        else fail "debug skill lists $s $n times"; fi
      done
    fi
    local want have
    want="$(find "$PLUGIN/commands" -maxdepth 1 -name '*.md' | wc -l | tr -d ' ')"
    have="$(find "$cfg/commands" -maxdepth 1 -name 'sdd-*.md' 2>/dev/null | wc -l | tr -d ' ')"
    if [ "$want" -gt 0 ] && [ "$have" -eq "$want" ]; then pass "$have sdd-* command files installed"
    else fail "expected $want sdd-* command files in $cfg/commands, found $have"; fi
  fi
  real_dirs_check opencode "$REAL_HOME/.config/opencode"
}

touch "$MARKER"
sleep 1

check_claude
check_copilot
check_opencode

echo
echo "Summary: $passed passed, $failed failed, $skipped skipped, ${#manual[@]} need a manual check."
if [ "${#manual[@]}" -gt 0 ]; then
  echo "Needs manual check:"
  for m in "${manual[@]}"; do echo "  - $m"; done
fi
[ "$failed" -eq 0 ]
