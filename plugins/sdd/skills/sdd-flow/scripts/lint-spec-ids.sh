#!/usr/bin/env bash
# lint-spec-ids.sh — report spec identifiers (FR-n, RF-n, NFR-n, CHG-n, Tn)
# that leak into code comments or operational docs.
#
#   bash lint-spec-ids.sh [--list] [path...]
#
# No paths: checks the tracked and untracked-not-ignored files of the git
# repository (exit 2 outside git). Paths: checks only those files.
# --list prints the files that would be checked, without scanning them.
# Exit: 0 clean, 1 findings, 2 usage error.
#
# Never checked: specs/, deliverables/, docs/, vendor/, node_modules/, dist/,
# build/, *.min.*, binary files, and any path matching a glob in
# .sdd-ids-ignore at the repository root (one glob per line, # comments,
# a trailing / means the whole folder).
#
# What is checked, by file name or extension (only the comment text, never code):
#   # comments        .sh .bash .zsh .py .rb .pl .yml .yaml .toml .ini .conf
#                     .cfg .env .env.* .mk .r .htaccess .gitignore
#                     Dockerfile Makefile
#   // and /* */      .js .mjs .cjs .jsx .ts .tsx .java .go .rs .c .h .cc .cpp
#                     .hpp .cs .swift .kt .kts .scala .dart .css .scss .less
#                     .groovy .gradle
#   // # and /* */    .php .phtml .tf .hcl
#   --                .sql .lua .hs
#   <!-- -->          .html .htm .xhtml .xml .svg
#   {{-- --}}         .blade.php
#   whole file        AGENTS.md CLAUDE.md README.md CHANGELOG.md SECURITY.md
#                     PULL_REQUEST_TEMPLATE.md
#   by shebang        extensionless files (sh/bash/zsh, python, ruby, perl,
#                     node, php)
# Any other extension is skipped.
#
# Identifiers: FR-n, RF-n, NFR-n, CHG-n, and Tn as (Tn), "Tn." or "Tn:"
# followed by space or end of line, and after "task"/"tarea". A line with
# "sdd-ids: allow" is skipped. Output: path:line: id.
#
# Runs on bash 3.2 and POSIX tools: no grep -P, mapfile, or associative arrays.
set -u

LIST=0
ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --list) LIST=1; shift ;;
    -h|--help) sed -n '2,/^[^#]/{/^#/p;}' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    --) shift; while [ $# -gt 0 ]; do ARGS+=("$1"); shift; done ;;
    -*) echo "lint-spec-ids: unknown option: $1" >&2; exit 2 ;;
    *) ARGS+=("$1"); shift ;;
  esac
done

if root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
  :
else
  root=""
fi

if [ "${#ARGS[@]}" -eq 0 ] && [ -z "$root" ]; then
  echo "lint-spec-ids: no paths given and not inside a git repository." >&2
  exit 2
fi
[ -n "$root" ] || root="$(pwd)"

IGNORE_FILE="$root/.sdd-ids-ignore"

is_excluded() {
  local rel="$1" pat
  case "$rel" in
    specs/*|deliverables/*|docs/*) return 0 ;;
    vendor/*|*/vendor/*|node_modules/*|*/node_modules/*) return 0 ;;
    dist/*|*/dist/*|build/*|*/build/*) return 0 ;;
    *.min.*) return 0 ;;
  esac
  if [ -f "$IGNORE_FILE" ]; then
    while IFS= read -r pat || [ -n "$pat" ]; do
      pat="${pat%$'\r'}"
      case "$pat" in ''|'#'*) continue ;; esac
      case "$pat" in */) pat="$pat*" ;; esac
      # The pattern comes from the ignore file and must be matched as a glob.
      # shellcheck disable=SC2254
      case "$rel" in $pat) return 0 ;; esac
    done < "$IGNORE_FILE"
  fi
  return 1
}

# Prints the repo-relative path of an argument, or nothing if it is a
# directory-like or missing file (reported by the caller).
relative_path() {
  local p="$1"
  case "$p" in "$root"/*) p="${p#"$root"/}" ;; ./*) p="${p#./}" ;; esac
  printf '%s\n' "$p"
}

# classify <path> -> prints the comment family, or nothing when skipped
classify() {
  local base="${1##*/}" first
  case "$base" in
    AGENTS.md|CLAUDE.md|README.md|CHANGELOG.md|SECURITY.md|PULL_REQUEST_TEMPLATE.md) echo whole; return ;;
    *.blade.php) echo blade; return ;;
    *.php|*.phtml|*.tf|*.hcl) echo multi; return ;;
    *.sh|*.bash|*.zsh|*.py|*.rb|*.pl|*.yml|*.yaml|*.toml|*.ini|*.conf|*.cfg|*.env|.env.*|*.mk|*.r|.htaccess|.gitignore|Dockerfile|Dockerfile.*|Makefile) echo hash; return ;;
    *.js|*.mjs|*.cjs|*.jsx|*.ts|*.tsx|*.java|*.go|*.rs|*.c|*.h|*.cc|*.cpp|*.hpp|*.cs|*.swift|*.kt|*.kts|*.scala|*.dart|*.css|*.scss|*.less|*.groovy|*.gradle) echo slash; return ;;
    *.sql|*.lua|*.hs) echo dash; return ;;
    *.html|*.htm|*.xhtml|*.xml|*.svg) echo markup; return ;;
    *.*) return ;;
  esac
  first="$(head -n 1 "$1" 2>/dev/null | tr -d '\r')"
  case "$first" in
    '#!'*php*) echo multi ;;
    '#!'*node*) echo slash ;;
    '#!'*sh*|'#!'*python*|'#!'*ruby*|'#!'*perl*) echo hash ;;
  esac
}

# scan_file <rel> <path>: prints findings, returns 1 if there were any
scan_file() {
  local rel="$1" path="$2" mode out
  mode="$(classify "$path")"
  [ -n "$mode" ] || return 0
  if [ "$LIST" -eq 1 ]; then printf '%s\n' "$rel"; return 0; fi
  out="$(SDD_REL="$rel" awk -v mode="$mode" "$AWK_PROG" "$path")"
  if [ -n "$out" ]; then printf '%s\n' "$out"; return 1; fi
  return 0
}

AWK_PROG='
function valid(line, abs, tok,   b) {
  b = (abs > 1) ? substr(line, abs - 1, 1) : ""
  if (tok == "//") return b != ":"
  if (tok == "#" || tok == "--") {
    if (b != "" && b != " " && b != "\t") return 0
    if (tok == "#" && mode == "multi" && substr(line, abs + 1, 1) == "[") return 0
  }
  return 1
}
function findtok(line, from, tok,   abs, r) {
  if (tok == "") return 0
  abs = from
  while (abs <= length(line)) {
    r = index(substr(line, abs), tok)
    if (!r) return 0
    abs = abs + r - 1
    if (valid(line, abs, tok)) return abs
    abs++
  }
  return 0
}
function extract(line,   pos, n, out, p1, p2, pb, best, kind, e, tok) {
  pos = 1; n = length(line); out = ""
  while (pos <= n) {
    if (inblock) {
      e = index(substr(line, pos), be)
      if (!e) return out " " substr(line, pos)
      out = out " " substr(line, pos, e - 1)
      pos = pos + e - 1 + length(be); inblock = 0
      continue
    }
    p1 = findtok(line, pos, lc1); p2 = findtok(line, pos, lc2); pb = findtok(line, pos, bs)
    best = 0; kind = ""
    if (p1 && (!best || p1 < best)) { best = p1; kind = "l1" }
    if (p2 && (!best || p2 < best)) { best = p2; kind = "l2" }
    if (pb && (!best || pb < best)) { best = pb; kind = "b" }
    if (!best) return out
    if (kind == "b") { inblock = 1; pos = best + length(bs); continue }
    tok = (kind == "l1") ? lc1 : lc2
    return out " " substr(line, best + length(tok))
  }
  return out
}
function report(text, ln, re, idre,   s, st, len, seg) {
  s = text
  while (match(s, re)) {
    st = RSTART; len = RLENGTH
    seg = substr(s, st, len)
    match(seg, idre)
    print rel ":" ln ": " substr(seg, RSTART, RLENGTH)
    s = substr(s, st + len - 1)
  }
}
BEGIN {
  rel = ENVIRON["SDD_REL"]; inblock = 0
  lc1 = ""; lc2 = ""; bs = ""; be = ""
  if (mode == "hash") { lc1 = "#" }
  else if (mode == "slash") { lc1 = "//"; bs = "/*"; be = "*/" }
  else if (mode == "multi") { lc1 = "//"; lc2 = "#"; bs = "/*"; be = "*/" }
  else if (mode == "dash") { lc1 = "--" }
  else if (mode == "markup") { bs = "<!--"; be = "-->" }
  else if (mode == "blade") { bs = "{{--"; be = "--}}" }
  RE_ID = "(^|[^A-Za-z0-9_])(FR|RF|NFR|CHG)-[0-9]+([^0-9]|$)"
  RE_T1 = "\\(T[0-9]+\\)"
  RE_T2 = "(^|[^A-Za-z0-9_])T[0-9]+[.:]([[:space:]]|$)"
  RE_T3 = "([Tt]ask|[Tt]area)[[:space:]]+T[0-9]+([^0-9A-Za-z_]|$)"
}
{
  raw = $0; sub(/\r$/, "", raw)
  if (mode == "whole") out = raw
  else if ((mode == "hash" || mode == "multi") && NR == 1 && substr(raw, 1, 2) == "#!") out = ""
  else out = extract(raw)
  if (index(raw, "sdd-ids: allow")) next
  report(out, NR, RE_ID, "(FR|RF|NFR|CHG)-[0-9]+")
  report(out, NR, RE_T1, "T[0-9]+")
  report(out, NR, RE_T2, "T[0-9]+")
  report(out, NR, RE_T3, "T[0-9]+")
}
'

FILES_TMP="$(mktemp)"
trap 'rm -f "$FILES_TMP"' EXIT

if [ "${#ARGS[@]}" -gt 0 ]; then
  for a in "${ARGS[@]}"; do
    if [ ! -f "$a" ]; then
      echo "lint-spec-ids: not a file: $a" >&2
      exit 2
    fi
    printf '%s\t%s\n' "$a" "$(relative_path "$a")" >> "$FILES_TMP"
  done
else
  (cd "$root" && git ls-files -co --exclude-standard) | while IFS= read -r f; do
    [ -f "$root/$f" ] && printf '%s\t%s\n' "$root/$f" "$f"
  done > "$FILES_TMP"
fi

status=0
while IFS="$(printf '\t')" read -r path rel; do
  is_excluded "$rel" && continue
  grep -Iq . "$path" 2>/dev/null || continue
  scan_file "$rel" "$path" || status=1
done < "$FILES_TMP"

exit "$status"
