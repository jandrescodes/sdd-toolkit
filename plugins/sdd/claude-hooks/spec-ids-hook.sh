#!/usr/bin/env bash
# spec-ids-hook.sh — Claude Code PostToolUse hook (Write|Edit|MultiEdit).
# Lints the file that was just written for spec identifiers in comments and
# reports the ones that were not already in its HEAD version, as additional
# context for the agent. Never blocks: it always exits 0.
#
# Opt-in: the project's AGENTS.md (or CLAUDE.md when there is no AGENTS.md)
# must carry exactly one active line `Spec IDs check: warn`.
#
# Needs bash and POSIX tools only (no JSON interpreter): it reads just the
# `file_path` value from the payload on stdin.
set -u

payload="$(cat)"

# Path of the written file (the payload may be compact or pretty-printed).
fp="$(printf '%s' "$payload" | tr -d '\n' \
  | sed -nE 's/.*"file_path"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' \
  | sed -e 's#\\/#/#g' -e 's#\\\\#\\#g')"
[ -n "$fp" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-}"
[ -n "$root" ] && [ -d "$root" ] || exit 0
root="$(cd "$root" && pwd -P)" || exit 0

[ -f "$fp" ] && [ ! -L "$fp" ] || exit 0
dir="$(cd "$(dirname "$fp")" 2>/dev/null && pwd -P)" || exit 0
real="$dir/$(basename "$fp")"
case "$real" in "$root"/*) ;; *) exit 0 ;; esac
[ "$(wc -c < "$real" | tr -d ' ')" -le 1048576 ] || exit 0

# Opt-in line, ignoring HTML comments (also multiline).
cfg="$root/AGENTS.md"
[ -f "$cfg" ] || cfg="$root/CLAUDE.md"
[ -f "$cfg" ] || exit 0
setting="$(awk '
  { line=$0; out=""
    while (length(line)) {
      if (c) { i=index(line,"-->"); if (!i) line=""; else { line=substr(line,i+3); c=0 } }
      else   { i=index(line,"<!--"); if (!i) { out=out line; line="" } else { out=out substr(line,1,i-1); line=substr(line,i+4); c=1 } }
    }
    sub(/\r$/, "", out)
    if (out ~ /^[[:space:]]*([-*][[:space:]]+)?Spec IDs check:/) { n++; v=out; sub(/^[[:space:]]*([-*][[:space:]]+)?Spec IDs check:[[:space:]]*/, "", v); sub(/[[:space:]]+$/, "", v) } }
  END { if (n == 1) print v }' "$cfg")"
[ "$setting" = "warn" ] || exit 0

lint="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../skills/sdd-flow/scripts/lint-spec-ids.sh"
[ -f "$lint" ] || exit 0

findings="$(cd "$root" && bash "$lint" -- "$real" 2>/dev/null)"
[ -n "$findings" ] || exit 0

# Line number of a finding "path:line: id". The path may itself contain colons,
# so it is read from the end, and it must be numeric before it reaches sed.
finding_line() {
  local rest="${1%: *}" n
  n="${rest##*:}"
  case "$n" in ''|*[!0-9]*) return 1 ;; esac
  printf '%s' "$n"
}

# Keep only findings whose line text is absent from the HEAD version.
rel="${real#"$root"/}"
if (cd "$root" && git ls-files --error-unmatch -- "$rel" >/dev/null 2>&1); then
  tmp="$(mktemp -d)"
  if (cd "$root" && git show "HEAD:$rel" > "$tmp/$(basename "$rel")" 2>/dev/null); then
    old="$(cd "$tmp" && bash "$lint" -- "$(basename "$rel")" 2>/dev/null)"
    oldtext=""
    if [ -n "$old" ]; then
      while IFS= read -r f; do
        n="$(finding_line "$f")" || continue
        oldtext="$oldtext$(sed -n "${n}p" "$tmp/$(basename "$rel")")"$'\n'
      done <<EOF2
$old
EOF2
    fi
    kept=""
    while IFS= read -r f; do
      n="$(finding_line "$f")" || continue
      txt="$(sed -n "${n}p" "$real")"
      if ! printf '%s\n' "$oldtext" | grep -qxF -- "$txt"; then kept="$kept$f"$'\n'; fi
    done <<EOF3
$findings
EOF3
    findings="${kept%$'\n'}"
  fi
  rm -rf "$tmp"
fi
[ -n "$findings" ] || exit 0

body="$(printf '%s' "$findings" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | awk 'BEGIN{ORS=""} {print "\\n- " $0}')"
printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"Spec identifiers found in comments you just wrote: rewrite them in domain terms; spec identifiers stay in specs/.%s"}}\n' "$body"
exit 0
