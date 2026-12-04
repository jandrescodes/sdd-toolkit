#!/usr/bin/env bash
# sdd-skills.sh — inventory of the external skills visible to Claude Code,
# opencode, and GitHub Copilot CLI, one line per skill.
#
#   bash sdd-skills.sh
#
# Run it from the project root. It reads and writes nothing else than what is
# listed here, and it never prints an absolute path.
#
# Output: tab-separated lines, sorted by client, source label, and name:
#   <client> <source label> <name> <description> <flag>
# client is claude, opencode, or copilot; source label is claude:user,
# claude:plugin <id> <version>, opencode:user, copilot:user,
# copilot:plugin <id> <version>, or project:<client>; flag is `disabled` or
# empty. After the inventory come notice lines, `! not found: <label>` or
# `! could not parse: <label>`. The exit status is 0 for any inventory, even an
# empty one; it is 2 only for an unknown argument.
#
# Reads: the SKILL.md frontmatter (name, description) of each skill; the
# plugin manifests (~/.claude/plugins/installed_plugins.json and the
# installedPlugins entries of ~/.copilot/config.json) and enabledPlugins of
# ~/.claude/settings.json. Never the opencode configuration file.
#
# Resolution order when the same skill name appears in several places of one
# client (the first one listed wins):
#   claude    personal (~/.claude/skills), then project (.claude/skills).
#             Plugin skills are namespaced as plugin:skill, so they never
#             clash with the others (Claude Code documentation, "Skills").
#   opencode  the documentation lists the locations it searches (global
#             ~/.config/opencode/skills, ~/.agents/skills; project
#             .opencode/skills, .agents/skills) and gives no order between
#             them. Rule used here: project before global, as the other two
#             clients do, and the opencode folder before the agents folder in
#             each. opencode also reads the Claude folders; this script lists
#             those under claude only.
#   copilot   project (.github/skills), then personal (~/.copilot/skills)
#             (Copilot CLI changelog, 1.0.71), then installed plugins in
#             manifest order. The sources consulted do not confirm the
#             .github/skills folder or the order of installed plugins; the
#             last rule is this script's own.
# The toolkit's own skills (sdd-flow, spec-generator, sdd-documents, and every
# skill of a plugin named sdd) are never listed.
#
# Needs bash 3.2 and POSIX tools only.
set -u

case "${1:-}" in
  -h|--help) sed -n '2,/^[^#]/{/^#/p;}' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  "") ;;
  *) echo "usage: bash sdd-skills.sh [-h]" >&2; exit 2 ;;
esac

home_dir="${HOME:-}"
config_dir="${XDG_CONFIG_HOME:-$home_dir/.config}"
project_dir="$(pwd -P)"

# Problems never stop the run: they are collected and printed after the
# inventory, sorted.
notices=""
notice() {
  notices="${notices}! $1: $2
"
}

# Prints "<name><TAB><description>" for the skill folder $1, read from the
# frontmatter of its SKILL.md. The name falls back to the folder name; the
# description is one line, whitespace collapsed (so it never holds a tab), cut
# at 200 characters, and empty when the frontmatter has none. Plain, quoted,
# folded (>), and literal (|) values are understood; CRLF is tolerated.
read_skill() {
  tr -d '\r' < "$1/SKILL.md" | awk -v dir="${1##*/}" '
    function clean(s) {
      gsub(/[ \t]+/, " ", s)
      sub(/^ /, "", s); sub(/ $/, "", s)
      return s
    }
    function unquote(s) {
      s = clean(s)
      if (s ~ /^".*"$/ || s ~ /^\047.*\047$/) s = substr(s, 2, length(s) - 2)
      return s
    }
    NR == 1 { if ($0 != "---") exit; infm = 1; next }
    infm && $0 == "---" { exit }
    infm {
      if ($0 ~ /^name:/) {
        indesc = 0
        name = unquote(substr($0, 6))
      } else if ($0 ~ /^description:/) {
        v = clean(substr($0, 13))
        indesc = 1
        if (v ~ /^[>|][-+]?$/) v = ""
        else v = unquote(v)
        desc = v
      } else if (indesc && $0 ~ /^[ \t]/) {
        desc = desc " " $0
      } else {
        indesc = 0
      }
    }
    END {
      if (name == "") name = dir
      desc = clean(desc)
      printf "%s\t%s\n", name, substr(desc, 1, 200)
    }'
}

# One inventory line per skill folder directly under $3, for client $1 and
# source label $2; $4 is the optional flag. Lines are collected and sorted
# once, at the end. The toolkit's own skills are skipped. A name already seen
# for the same client is skipped too, so callers scan in the order the client
# resolves names (see the header); Claude plugin skills are namespaced, so they
# only clash within their own plugin.
inventory=""
seen="
"
labels_all="
"
labels_found="
"
tab="$(printf '\t')"
scan_dir() {
  local d fields name key
  labels_all="${labels_all}$2
"
  [ -d "$3" ] && labels_found="${labels_found}$2
"
  for d in "$3"/*/; do
    d="${d%/}"
    [ -f "$d/SKILL.md" ] || continue
    fields="$(read_skill "$d")"
    name="${fields%%"$tab"*}"
    case "$name" in sdd-flow|spec-generator|sdd-documents) continue ;; esac
    case "$2" in claude:plugin*) key="$1|$2|$name" ;; *) key="$1|$name" ;; esac
    case "$seen" in *"
$key
"*) continue ;; esac
    seen="${seen}${key}
"
    inventory="${inventory}$1${tab}$2${tab}${fields}${tab}${4:-}
"
  done
}

# Succeeds when the file looks like a complete JSON object: at least one `{`,
# braces and brackets balanced, no string left open. `//` comment lines are
# ignored. A cut or empty file fails.
json_shape_ok() {
  tr -d '\r' < "$1" | awk '
    /^[ \t]*\/\// { next }
    {
      gsub(/"([^"\\]|\\.)*"/, "")
      if ($0 ~ /"/) bad = 1
      o = gsub(/\{/, "{"); c = gsub(/\}/, "}"); depth += o - c; objs += o
      o = gsub(/\[/, "["); c = gsub(/\]/, "]"); arr += o - c
    }
    END { exit !(objs > 0 && depth == 0 && arr == 0 && !bad) }'
}

# Prints one line per entry of the Claude plugin manifest, fields separated by
# the unit separator: id, scope, version, installPath, projectPath. The file is
# the pretty-printed JSON Claude Code writes; only those keys are read.
claude_plugin_entries() {
  tr -d '\r' < "$1" | awk -v us="$(printf '\037')" '
    function str(line,   v) {
      v = line
      sub(/^[^:]*: *"/, "", v); sub(/".*$/, "", v)
      return v
    }
    /^[ \t]*"[^"]+": *\[/ { id = $0; sub(/^[ \t]*"/, "", id); sub(/".*$/, "", id); next }
    id != "" && /^[ \t]*\{[ \t]*$/ { inentry = 1; scope = ""; ver = ""; ipath = ""; ppath = ""; next }
    inentry && /^[ \t]*\},?[ \t]*$/ {
      print id us scope us ver us ipath us ppath
      inentry = 0; next
    }
    inentry && /^[ \t]*"scope":/       { scope = str($0) }
    inentry && /^[ \t]*"version":/     { ver = str($0) }
    inentry && /^[ \t]*"installPath":/ { ipath = str($0) }
    inentry && /^[ \t]*"projectPath":/ { ppath = str($0) }
    /^[ \t]*\][ \t]*,?[ \t]*$/ { id = "" }'
}

# Prints one line per entry of `installedPlugins` in the Copilot configuration,
# fields separated by the unit separator: name, version, enabled, cache_path.
# The file starts with `//` comment lines and holds more than plugins; only
# the keys at the top level of each entry are read, so the nested `source`
# objects add nothing.
copilot_plugin_entries() {
  tr -d '\r' < "$1" | awk -v us="$(printf '\037')" '
    function str(line,   v) {
      v = line
      sub(/^[^:]*: *"/, "", v); sub(/".*$/, "", v)
      return v
    }
    /^[ \t]*\/\// { next }
    !inarr {
      if ($0 ~ /"installedPlugins": *\[/) { inarr = 1; depth = 0 }
      next
    }
    {
      bare = $0
      gsub(/"([^"\\]|\\.)*"/, "", bare)
      if (depth == 0 && bare ~ /\]/) { inarr = 0; next }
      if (depth == 1) {
        if ($0 ~ /^[ \t]*"name":/)       name = str($0)
        if ($0 ~ /^[ \t]*"version":/)    ver = str($0)
        if ($0 ~ /^[ \t]*"cache_path":/) cpath = str($0)
        if ($0 ~ /^[ \t]*"enabled":/)    enabled = ($0 ~ /true/) ? "true" : "false"
      }
      if (depth == 0 && bare ~ /\{/) { name = ""; ver = ""; cpath = ""; enabled = "" }
      opens = gsub(/\{/, "{", bare); closes = gsub(/\}/, "}", bare)
      depth += opens - closes
      if (depth == 0 && closes > 0) print name us ver us enabled us cpath
    }'
}

# Prints the ids that `enabledPlugins` of the Claude user settings sets to false.
claude_disabled_ids() {
  tr -d '\r' < "$1" | awk '
    /"enabledPlugins": *\{[ \t]*$/ { inblock = 1; next }
    inblock && /^[ \t]*\}/ { inblock = 0 }
    inblock && /: *false/ { k = $0; sub(/^[ \t]*"/, "", k); sub(/".*$/, "", k); print k }'
}

# Resolution order per client, first match wins (see the header).
scan_dir claude   claude:user      "$home_dir/.claude/skills"
scan_dir claude   project:claude   "$project_dir/.claude/skills"

scan_dir opencode project:opencode "$project_dir/.opencode/skills"
scan_dir opencode project:opencode "$project_dir/.agents/skills"
scan_dir opencode opencode:user    "$config_dir/opencode/skills"
scan_dir opencode opencode:user    "$home_dir/.agents/skills"

scan_dir copilot  project:copilot  "$project_dir/.github/skills"
scan_dir copilot  copilot:user     "$home_dir/.copilot/skills"

# Claude plugins: user scope, or project scope of this very project. Other
# projects' entries are dropped here and their paths never leave this block.
us="$(printf '\037')"
claude_manifest="$home_dir/.claude/plugins/installed_plugins.json"
claude_settings="$home_dir/.claude/settings.json"
disabled_ids=""
[ -f "$claude_settings" ] && disabled_ids="$(claude_disabled_ids "$claude_settings")"
if [ ! -f "$claude_manifest" ]; then
  notice "not found" "claude:plugins"
else
  json_shape_ok "$claude_manifest" || notice "could not parse" "claude:plugins"
  while IFS="$us" read -r p_id p_scope p_ver p_ipath p_ppath; do
    case "$p_id" in sdd|sdd@*) continue ;; esac
    case "$p_scope" in
      user) ;;
      project|local) [ "$p_ppath" = "$project_dir" ] || continue ;;
      *) continue ;;
    esac
    p_flag=""
    if [ -n "$disabled_ids" ] && printf '%s\n' "$disabled_ids" | grep -qxF -- "$p_id"; then
      p_flag="disabled"
    fi
    scan_dir claude "claude:plugin $p_id $p_ver" "$p_ipath/skills" "$p_flag"
  done < <(claude_plugin_entries "$claude_manifest")
fi

# Copilot plugins: the enabled entries of the configuration. The manifest
# decides, not the folders under the plugin cache, which keep old copies.
copilot_config="$home_dir/.copilot/config.json"
if [ ! -f "$copilot_config" ]; then
  notice "not found" "copilot:plugins"
else
  json_shape_ok "$copilot_config" || notice "could not parse" "copilot:plugins"
  while IFS="$us" read -r c_name c_ver c_enabled c_path; do
    [ "$c_enabled" = "true" ] || continue
    [ "$c_name" = "sdd" ] && continue
    scan_dir copilot "copilot:plugin $c_name $c_ver" "$c_path/skills"
  done < <(copilot_plugin_entries "$copilot_config")
fi

if [ -n "$inventory" ]; then
  printf '%s' "$inventory" | LC_ALL=C sort -t "$tab" -k1,1 -k2,2 -k3,3
fi

# A source label with no folder on disk is reported once, however many folders
# it covers (opencode:user has two).
while IFS= read -r label; do
  [ -n "$label" ] || continue
  printf '%s' "$labels_found" | grep -qxF -- "$label" || notice "not found" "$label"
done < <(printf '%s' "$labels_all" | LC_ALL=C sort -u)

if [ -n "$notices" ]; then
  printf '%s' "$notices" | LC_ALL=C sort
fi
exit 0
