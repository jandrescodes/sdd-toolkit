#!/usr/bin/env bash
# install.sh — instala las skills y slash commands del toolkit SDD.
# Fuente única de verdad: plugins/sdd/. Este script copia DESDE ahí.
#
#   ./install.sh --target claude|opencode|both [--dry-run] [--force] [--prune]
#
# claude   → ~/.claude/skills/            + ~/.claude/commands/
# opencode → ~/.config/opencode/skills/   + ~/.config/opencode/commands/
#            (o $XDG_CONFIG_HOME/opencode/..., como hace opencode)
#
# Los commands del plugin no llevan prefijo (el plugin los expone como
# `/sdd:<fase>`). Al instalarlos sueltos en un directorio plano, este script
# les antepone `sdd-` para que no colisionen: `/sdd-<fase>`.
set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_SKILLS="$ROOT/plugins/sdd/skills"
SRC_COMMANDS="$ROOT/plugins/sdd/commands"
OPENCODE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"

TARGET=""
DRY_RUN=0
FORCE=0
PRUNE=0

usage() {
  cat >&2 <<'EOF'
Usage: ./install.sh --target claude|opencode|both [--dry-run] [--force] [--prune]

  claude    ~/.claude/skills/            + ~/.claude/commands/
  opencode  ~/.config/opencode/skills/   + ~/.config/opencode/commands/
            (under $XDG_CONFIG_HOME/opencode/ when that variable is set)
  both      both

  --dry-run  show what would be copied without writing
  --force    overwrite destination files that differ from the source
  --prune    delete toolkit files in the destination that no longer exist in the source
EOF
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --target)
      if [ $# -lt 2 ]; then echo "--target needs a value." >&2; usage; fi
      TARGET="$2"; shift 2 ;;
    --target=*) TARGET="${1#*=}"; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --force) FORCE=1; shift ;;
    --prune) PRUNE=1; shift ;;
    -h|--help) usage ;;
    *) echo "Unknown argument: $1" >&2; usage ;;
  esac
done

case "$TARGET" in
  claude|opencode|both) ;;
  *) echo "Missing a valid --target (claude|opencode|both)." >&2; usage ;;
esac

changed=0

# copy_file <origen> <destino>
copy_file() {
  local f="$1" target="$2"
  if [ -f "$target" ] && cmp -s "$f" "$target"; then
    return 0
  fi
  if [ -f "$target" ] && [ "$FORCE" -eq 0 ]; then
    echo "  skipped (differs, use --force): ${target/#$HOME/\~}"
    return 0
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  would copy: ${target/#$HOME/\~}"
  else
    mkdir -p "$(dirname "$target")"
    cp "$f" "$target"
    echo "  ${target/#$HOME/\~}"
  fi
  changed=$((changed + 1))
}

# copy_tree <dir-origen> <dir-destino> [prefijo-para-archivos-en-la-raíz]
copy_tree() {
  local src="$1" dst="$2" prefix="${3:-}" rel f target
  [ -d "$src" ] || return 0
  while IFS= read -r f; do
    rel="${f#"$src"/}"
    # El prefijo solo aplica a archivos en la raíz del árbol (los commands),
    # no a archivos anidados dentro de una skill.
    case "$rel" in
      */*) target="$dst/$rel" ;;
      *)   target="$dst/$prefix$rel" ;;
    esac
    copy_file "$f" "$target"
  done < <(find "$src" -type f)
}

# Skills con archivos derivados de hello-sdd (Apache-2.0): el texto de la
# licencia y el NOTICE deben viajar con ellas al instalarse sueltas.
APACHE_SKILLS="spec-generator sdd-flow"
APACHE_FILES="LICENSE-APACHE NOTICE"

# copy_apache_notices <dir-destino-de-skills>
copy_apache_notices() {
  local dst="$1" skill file
  for skill in $APACHE_SKILLS; do
    for file in $APACHE_FILES; do
      copy_file "$ROOT/$file" "$dst/$skill/$file"
    done
  done
}

# prune_tree <dir-origen> <dir-destino> [prefijo]
# Solo mira lo que el toolkit instala: las carpetas de sus skills y los
# commands con su prefijo. Nunca toca skills o commands ajenos del destino.
prune_tree() {
  local src="$1" dst="$2" prefix="${3:-}" f rel d name
  [ -d "$dst" ] || return 0
  if [ -n "$prefix" ]; then
    while IFS= read -r f; do
      name="$(basename "$f")"
      [ -f "$src/${name#"$prefix"}" ] && continue
      prune_file "$f"
    done < <(find "$dst" -maxdepth 1 -type f -name "$prefix*.md")
  else
    for d in "$src"/*/; do
      name="$(basename "$d")"
      [ -d "$dst/$name" ] || continue
      while IFS= read -r f; do
        rel="${f#"$dst"/}"
        [ -f "$src/$rel" ] && continue
        # Los avisos de Apache los copia el instalador; no son huérfanos.
        case " $APACHE_SKILLS " in *" $name "*)
          case " $APACHE_FILES " in *" ${rel#"$name"/} "*) continue ;; esac ;;
        esac
        prune_file "$f"
      done < <(find "$dst/$name" -type f)
    done
  fi
}

prune_file() {
  if [ "$PRUNE" -eq 0 ]; then
    echo "  orphan (use --prune): ${1/#$HOME/\~}"
  elif [ "$DRY_RUN" -eq 1 ]; then
    echo "  would delete: ${1/#$HOME/\~}"
  else
    rm -- "$1"
    echo "  deleted: ${1/#$HOME/\~}"
  fi
}

install_claude() {
  echo "Claude Code:"
  copy_tree "$SRC_SKILLS" "$HOME/.claude/skills"
  copy_apache_notices "$HOME/.claude/skills"
  copy_tree "$SRC_COMMANDS" "$HOME/.claude/commands" "sdd-"
  prune_tree "$SRC_SKILLS" "$HOME/.claude/skills"
  prune_tree "$SRC_COMMANDS" "$HOME/.claude/commands" "sdd-"
}

install_opencode() {
  echo "opencode:"
  copy_tree "$SRC_SKILLS" "$OPENCODE_DIR/skills"
  copy_apache_notices "$OPENCODE_DIR/skills"
  copy_tree "$SRC_COMMANDS" "$OPENCODE_DIR/commands" "sdd-"
  prune_tree "$SRC_SKILLS" "$OPENCODE_DIR/skills"
  prune_tree "$SRC_COMMANDS" "$OPENCODE_DIR/commands" "sdd-"
}

if [ "$TARGET" = "claude" ] || [ "$TARGET" = "both" ]; then install_claude; fi
if [ "$TARGET" = "opencode" ] || [ "$TARGET" = "both" ]; then install_opencode; fi

echo
if [ "$DRY_RUN" -eq 1 ]; then
  echo "dry-run: $changed file(s) would be copied."
elif [ "$changed" -eq 0 ]; then
  echo "No changes (already up to date)."
else
  echo "Done: $changed file(s)."
fi
