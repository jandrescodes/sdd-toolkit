#!/usr/bin/env bash
# sdd-status.sh — where an SDD project stands, in at most 25 lines.
#
#   bash sdd-status.sh [specs/NNN-slug | NNN-slug | NNN]
#
# Run it from the project root. It reads docs/ and specs/ and writes nothing.
# Without an argument it reports the highest-numbered feature that is not
# closed. The last line is always `Next: <command> [argument]`.
#
# A feature is closed when its validation.md exists, the first non-empty line
# under `## Verdict` starts with "Spec fulfilled" (emphasis ignored), and no
# `### CHG-n — YYYY-MM-DD —` entry under `## Changes` of the spec is dated
# after validation.md's `**Date:**` line (same rule as the sdd-documents
# skill, section "Closed features").
#
# The rules are also written in prose in the "Status" section of the sdd-flow
# SKILL.md (the fallback when this script can't run); keep both in step.
#
# Needs bash 3.2 and POSIX tools only.
set -u

arg="${1:-}"
case "$arg" in -h|--help) sed -n '2,/^[^#]/{/^#/p;}' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac

# The report is capped at 25 lines: the real work runs in a child process whose
# output goes through the cap (counts stay complete, the tail is summarized,
# and the final `Next:` line is always kept).
if [ -z "${SDD_STATUS_CHILD:-}" ]; then
  SDD_STATUS_CHILD=1 bash "$0" "$@" | awk '
    { line[NR] = $0 }
    END {
      if (NR <= 25) { for (i = 1; i <= NR; i++) print line[i]; exit }
      for (i = 1; i <= 23; i++) print line[i]
      printf "+%d more lines\n", NR - 24
      print line[NR]
    }'
  exit "${PIPESTATUS[0]}"
fi

# Reads a file without carriage returns (CRLF tolerant).
clean() { tr -d '\r' < "$1"; }

# verdict_fulfilled <validation.md>
verdict_fulfilled() {
  clean "$1" \
    | awk '/^## Verdict[[:space:]]*$/ { f = 1; next } f && NF { print; exit }' \
    | tr -d '*_' | tr '[:upper:]' '[:lower:]' | sed 's/^[[:space:]]*//' \
    | grep -q '^spec fulfilled'
}

# spec_state <dir>: prints closed | in-progress | stale
spec_state() {
  local d="$1" v="$1/validation.md" vdate chg latest
  [ -f "$v" ] || { echo in-progress; return; }
  verdict_fulfilled "$v" || { echo in-progress; return; }
  vdate="$(clean "$v" | grep -m1 '^\*\*Date:\*\*' \
    | sed -nE 's/.*([0-9]{4}-[0-9]{2}-[0-9]{2}).*/\1/p')"
  chg=""
  [ -f "$d/spec.md" ] && chg="$(clean "$d/spec.md" \
    | awk '/^## Changes/ { f = 1; next } /^## / { f = 0 } f && /^### CHG-[0-9]+/')"
  if [ -n "$chg" ]; then
    if [ -z "$vdate" ]; then echo stale; return; fi
    latest="$(printf '%s\n' "$chg" \
      | sed -nE 's/^### CHG-[0-9]+[^0-9]+([0-9]{4}-[0-9]{2}-[0-9]{2}).*/\1/p' \
      | sort | tail -n 1)"
    if [ -n "$latest" ] && [[ "$latest" > "$vdate" ]]; then echo stale; return; fi
  fi
  echo closed
}

# Spec folders, sorted. When two share a number the last by name wins.
all=()
for d in specs/[0-9][0-9][0-9]-*/; do
  [ -d "$d" ] && all+=("${d%/}")
done

kept=()
notes=()
i=0
while [ "$i" -lt "${#all[@]}" ]; do
  cur="${all[$i]}"
  next="${all[$((i + 1))]:-}"
  if [ -n "$next" ] && [ "$(basename "$cur" | cut -c1-3)" = "$(basename "$next" | cut -c1-3)" ]; then
    notes+=("Note: number $(basename "$cur" | cut -c1-3) is used by more than one folder; using the last by name.")
  else
    kept+=("$cur")
  fi
  i=$((i + 1))
done

active=""
if [ -n "$arg" ]; then
  want="${arg%/}"; want="${want#specs/}"
  for d in "${all[@]+"${all[@]}"}"; do
    if [ "$(basename "$d")" = "$want" ]; then active="$d"; fi
  done
  if [ -z "$active" ]; then
    case "$want" in [0-9][0-9][0-9])
      for d in "${kept[@]+"${kept[@]}"}"; do
        [ "$(basename "$d" | cut -c1-3)" = "$want" ] && active="$d"
      done ;;
    esac
  fi
  if [ -z "$active" ]; then
    echo "sdd-status: no spec folder matches '$arg' under specs/." >&2
    exit 2
  fi
else
  i=$((${#kept[@]} - 1))
  while [ "$i" -ge 0 ]; do
    if [ "$(spec_state "${kept[$i]}")" != "closed" ]; then active="${kept[$i]}"; break; fi
    i=$((i - 1))
  done
fi

if [ -z "$active" ]; then
  if [ "${#kept[@]}" -eq 0 ]; then
    echo "No feature open: no spec folders under specs/."
    if [ -f docs/constitution.md ]; then echo "Next: spec"; else echo "Next: constitution"; fi
  else
    echo "No feature open: every spec is closed."
    echo "Last closed: ${kept[$((${#kept[@]} - 1))]}"
    echo "Next: spec"
  fi
  exit 0
fi


# ---- FR references --------------------------------------------------------

# awk function shared by the parsers below: expand(text) marks every FR number
# referenced in text in the global array mark[]. Accepted forms: FR-a, FR-a
# followed by ", b" or ", FR-b", FR-a..FR-b, FR-a..b, and FR-a–b (en dash).
# A plain hyphen is not a range. Inverted ranges are ignored and counted in
# the global `inverted`.
AWK_EXPAND='
function expand(text,   rest, cur, nxt, s, i) {
  while (match(text, /(^|[^A-Za-z0-9_])FR-[0-9]+/)) {
    s = substr(text, RSTART, RLENGTH); rest = substr(text, RSTART + RLENGTH)
    match(s, /[0-9]+/); cur = substr(s, RSTART, RLENGTH) + 0
    mark[cur] = 1
    while (1) {
      if (match(rest, /^(\.\.|–)(FR-)?[0-9]+/)) {
        s = substr(rest, RSTART, RLENGTH); rest = substr(rest, RLENGTH + 1)
        match(s, /[0-9]+$/); nxt = substr(s, RSTART, RLENGTH) + 0
        if (nxt < cur) inverted++
        else if (nxt - cur <= 1000) for (i = cur; i <= nxt; i++) mark[i] = 1
        cur = nxt
      }
      if (match(rest, /^[,;][[:space:]]*(FR-)?[0-9]+/)) {
        s = substr(rest, RSTART, RLENGTH); rest = substr(rest, RLENGTH + 1)
        match(s, /[0-9]+$/); cur = substr(s, RSTART, RLENGTH) + 0
        mark[cur] = 1
      } else break
    }
    text = rest
  }
}
'

# spec_frs <spec.md>: FR numbers defined by `- FR-n:` lines, one per line.
spec_frs() {
  clean "$1" | sed -nE 's/^- FR-([0-9]+):.*/\1/p'
}

# task_refs <tasks.md>: FR numbers referenced inside task blocks (a block runs
# from a `- [ ] Tn.` item to the next one or the next `## ` heading), one per
# line, then a final `inverted N` line.
task_refs() {
  clean "$1" | awk "$AWK_EXPAND"'
    /^- \[[ xX]\] T[0-9]+\./ { if (blk != "") expand(blk); blk = $0; inb = 1; next }
    /^## / { if (blk != "") expand(blk); blk = ""; inb = 0; next }
    inb { blk = blk " " $0 }
    END { if (blk != "") expand(blk)
          for (n in mark) print n
          print "inverted " inverted + 0 }' | sort -n
}

# validation_rows <validation.md>: lines "ok N" or "bad N" for each FR in the
# first cell of a table row; "bad" when the last cell has FAIL or NOT COVERED.
validation_rows() {
  clean "$1" | awk "$AWK_EXPAND"'
    /^\|/ {
      first = $2; last = $(NF - 1)
      if (first !~ /FR-[0-9]+/) next
      delete mark; expand(first)
      bad = (toupper(last) ~ /FAIL|NOT COVERED/) ? "bad" : "ok"
      for (n in mark) print bad, n }' FS='|' | sort -k2,2n
}

# fr_list: reads numbers on stdin, prints the first ten as an FR list and
# summarizes the rest as "+N more".
fr_list() {
  awk -v max=10 '{ a[NR] = $0 }
    END { for (i = 1; i <= NR && i <= max; i++) printf "%sFR-%s", (i > 1 ? ", " : ""), a[i]
          if (NR > max) printf ", +%d more", NR - max }'
}

# ---- Report for the active spec -------------------------------------------

spec="$active/spec.md"
plan="$active/plan.md"
tasks="$active/tasks.md"
valid="$active/validation.md"

# open_markers <spec.md>: clarification markers outside fenced code and
# inline code spans.
open_markers() {
  clean "$1" | awk '
    /^[[:space:]]*(```|~~~)/ { f = !f; next }
    !f { gsub(/`[^`]*`/, "")
         while (match($0, /\[NEEDS CLARIFICATION[^]]*\]/)) { n++; $0 = substr($0, RSTART + RLENGTH) } }
    END { print n + 0 }'
}

# task_counts <tasks.md>: "done pending next closeout_done closeout_total",
# where next is "-" when nothing is pending.
task_counts() {
  clean "$1" | awk '
    /^- \[[ xX]\] T[0-9]+\./ {
      id = substr($0, 7); sub(/\..*/, "", id)
      if (substr($0, 4, 1) == " ") { p++; if (next_id == "") next_id = id } else d++
      next }
    /^- \[[ xX]\] / { ct++; if (substr($0, 4, 1) != " ") cd++ }
    END { printf "%d %d %s %d %d\n", d, p, (next_id == "" ? "-" : next_id), cd, ct }'
}

phase=""; pname=""; next_cmd=""; extra=""
tdone=0; tpend=0; tnext="-"; cdone=0; ctotal=0; tasks_parsed=0
if [ -f "$tasks" ]; then
  read -r tdone tpend tnext cdone ctotal <<EOF_TASKS
$(task_counts "$tasks")
EOF_TASKS
  [ $((tdone + tpend)) -gt 0 ] && tasks_parsed=1
fi

state="$(spec_state "$active")"
verdict_present=0
[ -f "$valid" ] && clean "$valid" | grep -q '^## Verdict' && verdict_present=1

if [ ! -f docs/constitution.md ]; then
  phase=1; pname="Constitution"; next_cmd="constitution"
elif [ ! -f "$spec" ]; then
  phase=2; pname="Specification"; next_cmd="spec"
elif [ "$(open_markers "$spec")" -gt 0 ]; then
  phase=3; pname="Clarification"; next_cmd="clarify"
elif [ ! -f "$plan" ]; then
  phase=4; pname="Planning"; next_cmd="plan"
elif [ ! -f "$tasks" ] || [ "$tasks_parsed" -eq 0 ]; then
  phase=5; pname="Tasks"; next_cmd="tasks"
elif [ "$tpend" -gt 0 ]; then
  phase=6; pname="Implementation"; next_cmd="implement ${tnext#T}"
elif [ ! -f "$valid" ]; then
  phase=7; pname="Validation"; next_cmd="validate"
elif [ "$verdict_present" -eq 0 ]; then
  phase=7; pname="Validation"; next_cmd="validate"; extra="could not parse the verdict"
elif ! verdict_fulfilled "$valid"; then
  phase=6; pname="Implementation (fix, then re-validate)"; next_cmd="validate"
elif [ "$state" = "stale" ]; then
  phase=7; pname="Validation (re-validation required)"; next_cmd="validate"
else
  phase="-"; pname="closed"; next_cmd="spec"
fi

done_phases=0
[ -f "$spec" ] && done_phases=$((done_phases + 1))
[ -f "$plan" ] && done_phases=$((done_phases + 1))
[ -f "$tasks" ] && [ "$tasks_parsed" -eq 1 ] && done_phases=$((done_phases + 1))
[ "$tasks_parsed" -eq 1 ] && [ "$tpend" -eq 0 ] && done_phases=$((done_phases + 1))
[ "$state" = "closed" ] && done_phases=$((done_phases + 1))

echo "Spec: $active ($done_phases of 5 phases done)"
for n in "${notes[@]+"${notes[@]}"}"; do echo "$n"; done
if [ "$phase" = "-" ]; then echo "Phase: closed"; else echo "Phase: $phase $pname"; fi
if [ ! -f "$tasks" ]; then
  echo "Tasks: no tasks.md yet"
elif [ "$tasks_parsed" -eq 0 ]; then
  echo "Tasks: could not parse $tasks"
else
  echo "Tasks: $tdone done, $tpend pending (next: $tnext) · closeout: $cdone of $ctotal"
fi

# FRs no task block references.
wd="$(mktemp -d)"; trap 'rm -rf "$wd"' EXIT
if [ -f "$spec" ]; then
  spec_frs "$spec" | sort -n > "$wd/frs"
  if [ ! -s "$wd/frs" ]; then
    echo "FRs: could not parse (no '- FR-n:' lines in $spec)"
  elif [ -f "$tasks" ] && [ "$tasks_parsed" -eq 1 ]; then
    task_refs "$tasks" > "$wd/refs"
    inv="$(sed -n 's/^inverted //p' "$wd/refs")"
    sed -i.bak '/^inverted /d' "$wd/refs" 2>/dev/null; rm -f "$wd/refs.bak"
    grep -vxFf "$wd/refs" "$wd/frs" > "$wd/missing" 2>/dev/null || true
    nmiss="$(grep -c . "$wd/missing")"
    if [ "$nmiss" -gt 0 ]; then
      echo "FRs without a task ($nmiss of $(grep -c . "$wd/frs")): $(fr_list < "$wd/missing")"
    else
      echo "FRs: all $(grep -c . "$wd/frs") referenced by a task"
    fi
    [ "${inv:-0}" -gt 0 ] && echo "Note: $inv inverted FR range(s) in $tasks were ignored."
  fi
fi

# Verification state.
if [ ! -f "$valid" ]; then
  echo "Verification: pending (no validation.md)"
elif [ -n "$extra" ]; then
  echo "Verification: $extra"
elif [ -s "$wd/frs" ]; then
  validation_rows "$valid" > "$wd/rows"
  if [ ! -s "$wd/rows" ]; then
    echo "Verification: could not parse the results table"
  else
    awk '{ print $2 }' "$wd/rows" | sort -n -u > "$wd/seen"
    awk '$1 == "bad" { print $2 }' "$wd/rows" | sort -n -u > "$wd/failed"
    grep -vxFf "$wd/seen" "$wd/frs" > "$wd/absent" 2>/dev/null || true
    cat "$wd/failed" "$wd/absent" | sort -n -u > "$wd/problem"
    np="$(grep -c . "$wd/problem")"
    if [ "$np" -gt 0 ]; then
      echo "Verification: $np FR(s) missing, FAIL or NOT COVERED: $(fr_list < "$wd/problem")"
    else
      echo "Verification: all $(grep -c . "$wd/frs") FRs pass"
    fi
  fi
fi
echo "Next: $next_cmd"
