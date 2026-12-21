#!/usr/bin/env bash
# validate.sh — puerta de calidad del toolkit SDD.
# Sin dependencias: bash + (python3 o node) para parsear JSON.
# Falla (exit 1) y lista cada problema si algo no cumple.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN="$ROOT/plugins/sdd"
COPILOT_MARKETPLACE="$ROOT/.github/plugin/marketplace.json"
COPILOT_PLUGIN="$PLUGIN/plugin.json"
errors=0

fail() { printf '  ✗ %s\n' "$1"; errors=$((errors + 1)); }
ok()   { printf '  ✓ %s\n' "$1"; }

json_check() {
  local f="$1"
  if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$f" >/dev/null 2>&1
  elif command -v node >/dev/null 2>&1; then
    node -e "JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'))" "$f" >/dev/null 2>&1
  else
    fail "ni python3 ni node disponibles para validar JSON"
    return 1
  fi
}

json_check_stdin() {
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json,sys; json.load(sys.stdin)'
  else
    node -e "JSON.parse(require('fs').readFileSync(0,'utf8'))"
  fi
}

# Extrae el valor de una clave del frontmatter YAML (--- ... ---) de un .md.
frontmatter_value() {
  awk -v key="$2" '
    NR==1 && $0!="---" { exit 1 }
    NR>1 && $0=="---" { exit }
    NR>1 {
      line=$0
      if (line ~ "^"key":[ \t]*") {
        sub("^"key":[ \t]*", "", line)
        gsub(/^["\x27]|["\x27]$/, "", line)
        print line
      }
    }
  ' "$1"
}

echo "→ JSON"
for f in \
  "$ROOT/.claude-plugin/marketplace.json" \
  "$PLUGIN/.claude-plugin/plugin.json" \
  "$PLUGIN/claude-hooks/hooks.json" \
  "$COPILOT_MARKETPLACE" \
  "$COPILOT_PLUGIN"; do
  if [ ! -f "$f" ]; then fail "falta $f"; continue; fi
  if json_check "$f"; then ok "${f#$ROOT/}"; else fail "JSON inválido: ${f#$ROOT/}"; fi
done

# La clave "hooks" del manifiesto de Claude debe apuntar a un JSON existente.
hooks_ref="$(grep -o '"hooks": *"[^"]*"' "$PLUGIN/.claude-plugin/plugin.json" | sed 's/.*: *"\(.*\)"/\1/')"
if [ -n "$hooks_ref" ] && [ -f "$PLUGIN/${hooks_ref#./}" ]; then
  ok "plugin.json: 'hooks' apunta a ${hooks_ref}"
else
  fail "plugin.json: 'hooks' ausente o apunta a un archivo que no existe (${hooks_ref:-sin clave})"
fi

echo "→ Avisos Apache-2.0 dentro del plugin"
# Claude Code y Copilot instalan solo la carpeta del plugin: el texto de la
# licencia y el NOTICE deben viajar dentro, idénticos a los de la raíz.
for f in LICENSE-APACHE NOTICE; do
  if [ ! -f "$PLUGIN/$f" ]; then
    fail "plugins/sdd/$f falta (las instalaciones por plugin no lo recibirían)"
  elif ! cmp -s "$ROOT/$f" "$PLUGIN/$f"; then
    fail "plugins/sdd/$f difiere de $f en la raíz"
  else
    ok "plugins/sdd/$f"
  fi
done

echo "→ Skills (frontmatter name + description)"
if [ -d "$PLUGIN/skills" ]; then
  while IFS= read -r sk; do
    rel="${sk#$ROOT/}"
    name="$(frontmatter_value "$sk" name)"
    desc="$(frontmatter_value "$sk" description)"
    [ -n "$name" ] || fail "$rel: sin 'name' en frontmatter"
    [ -n "$desc" ] || fail "$rel: sin 'description' en frontmatter"
    dir="$(basename "$(dirname "$sk")")"
    [ "$name" = "$dir" ] || fail "$rel: name '$name' ≠ carpeta '$dir'"
    [ -n "$name" ] && [ "$name" = "$dir" ] && [ -n "$desc" ] && ok "$rel"
  done < <(find "$PLUGIN/skills" -name SKILL.md)
fi

echo "→ Commands (frontmatter description)"
if [ -d "$PLUGIN/commands" ]; then
  while IFS= read -r cmd; do
    rel="${cmd#$ROOT/}"
    desc="$(frontmatter_value "$cmd" description)"
    if [ -n "$desc" ]; then ok "$rel"; else fail "$rel: sin 'description' en frontmatter"; fi
  done < <(find "$PLUGIN/commands" -name '*.md')
fi

# Ayudas compartidas: palabra de un número y búsqueda de texto tolerante a saltos de línea.
NUMWORDS=(zero one two three four five six seven eight nine ten eleven twelve)
num_word() { if [ "$1" -ge 0 ] && [ "$1" -lt "${#NUMWORDS[@]}" ]; then printf '%s' "${NUMWORDS[$1]}"; else printf '%s' "$1"; fi; }
# doc_has <archivo> <texto>: ignora saltos de línea, espacios repetidos y mayúsculas.
doc_has() {
  local hay needle
  hay="$(tr '\n' ' ' < "$1" | tr -s ' ' | tr '[:upper:]' '[:lower:]')"
  needle="$(printf '%s' "$2" | tr '\n' ' ' | tr -s ' ' | tr '[:upper:]' '[:lower:]')"
  case "$hay" in *"$needle"*) return 0;; *) return 1;; esac
}
echo "→ Capa de documentos (sdd-documents)"
DOCS_SKILL="$PLUGIN/skills/sdd-documents"
[ -f "$DOCS_SKILL/SKILL.md" ] && ok "skills/sdd-documents/SKILL.md" || fail "falta skills/sdd-documents/SKILL.md"
for t in prd trd acceptance changes schema delivery app-flow ux-brief security pull-request; do
  [ -f "$DOCS_SKILL/templates/$t.md" ] && ok "template $t.md" || fail "falta skills/sdd-documents/templates/$t.md"
done
if [ -f "$PLUGIN/commands/docs.md" ]; then
  [ -n "$(frontmatter_value "$PLUGIN/commands/docs.md" description)" ] \
    && ok "commands/docs.md con description" || fail "commands/docs.md: sin 'description' en frontmatter"
else
  fail "falta commands/docs.md"
fi
# Filas de datos de la tabla de nombres (la primera tabla del archivo), sin encabezado ni separador.
docs_name_count() {
  awk '/^\| *-/{if(t==1)t=2;next} /^\|/{if(t==0)t=1;else if(t==2)n++;next} t==2{exit} END{print n+0}' "$1"
}
docs_community_ok() {
  grep -qF '`schema`, `flow`, `ux`, or `community`, go on.' "$1" || return 1
  doc_has "$1" "list the $(num_word "$(docs_name_count "$1")") valid names" || return 1
  awk '/^## /{on = ($0 == "## 3. The `lite` gate")} on' "$1" | grep -qF '`community`' || return 1
  grep -qF '**Approval per file.**' "$1" || return 1
}
DOCS_SKILL_MD="$DOCS_SKILL/SKILL.md"
docs_community_ok "$DOCS_SKILL_MD" \
  && ok "sdd-documents/SKILL.md: community en los nueve nombres, en la puerta lite y con aprobación por archivo" \
  || fail "sdd-documents/SKILL.md: falta community en los nombres, en la puerta lite o la aprobación por archivo"
frontmatter_value "$PLUGIN/commands/docs.md" argument-hint | grep -qF 'community' \
  && ok "commands/docs.md: argument-hint lista community" || fail "commands/docs.md: argument-hint sin community"
DCT="$(mktemp -d)"
sed 's/`ux`, or `community`, go on\./`ux`, go on./' "$DOCS_SKILL_MD" > "$DCT/names.md"
awk '/^## /{on = ($0 == "## 3. The `lite` gate")} on{gsub(/`community`/, "x")} {print}' "$DOCS_SKILL_MD" > "$DCT/gate.md"
for m in names gate; do
  if ! cmp -s "$DOCS_SKILL_MD" "$DCT/$m.md" && ! docs_community_ok "$DCT/$m.md"; then
    ok "mutación: sin community en $m de SKILL.md la comprobación falla"
  else fail "mutación: quitar community ($m) de SKILL.md no se detectó (o no se aplicó)"; fi
done
awk '{print} /^\| `community` /{print "| `extra`      | `docs/extra.md` | internal, derived |"}' "$DOCS_SKILL_MD" > "$DCT/rows.md"
if cmp -s "$DOCS_SKILL_MD" "$DCT/rows.md"; then
  fail "mutación: no se pudo añadir una fila a la tabla de nombres de SKILL.md"
elif ! docs_community_ok "$DCT/rows.md"; then
  ok "mutación: una fila extra en la tabla de nombres hace fallar el recuento de nombres"
else fail "mutación: una fila extra en la tabla de nombres no se detectó"; fi
rm -rf "$DCT"
frontmatter_value "$PLUGIN/commands/validate.md" allowed-tools | grep -qw Edit \
  && ok "validate.md lista Edit en allowed-tools" || fail "validate.md: falta Edit en allowed-tools"
grep -qF '## Changes' "$PLUGIN/commands/change.md" \
  && ok "change.md menciona ## Changes" || fail "change.md: no menciona '## Changes'"
# Cuenta las líneas "Docs profile:" fuera de comentarios HTML (también multilínea).
profile_lines="$(awk '
  { line=$0; out=""
    while (length(line)) {
      if (c) { i=index(line,"-->"); if (!i) line=""; else { line=substr(line,i+3); c=0 } }
      else   { i=index(line,"<!--"); if (!i) { out=out line; line="" } else { out=out substr(line,1,i-1); line=substr(line,i+4); c=1 } }
    }
    if (out ~ /Docs profile:/) n++ }
  END { print n+0 }' "$PLUGIN/skills/sdd-flow/templates/AGENTS-sdd-section.md")"
[ "$profile_lines" = "1" ] \
  && ok "AGENTS-sdd-section.md: una línea activa 'Docs profile:'" \
  || fail "AGENTS-sdd-section.md: $profile_lines líneas activas 'Docs profile:' (debe haber 1)"

# Una sola línea activa "Spec IDs check:" con valor warn, fuera de comentarios HTML.
count_ids_check() {
  awk '
    { line=$0; out=""
      while (length(line)) {
        if (c) { i=index(line,"-->"); if (!i) line=""; else { line=substr(line,i+3); c=0 } }
        else   { i=index(line,"<!--"); if (!i) { out=out line; line="" } else { out=out substr(line,1,i-1); line=substr(line,i+4); c=1 } }
      }
      if (out ~ /^[[:space:]]*([-*][[:space:]]+)?Spec IDs check:[[:space:]]*warn[[:space:]]*$/) n++
      else if (out ~ /Spec IDs check:/) other++ }
    END { print n+0 " " other+0 }' "$1"
}
TPL_AGENTS="$PLUGIN/skills/sdd-flow/templates/AGENTS-sdd-section.md"
[ "$(count_ids_check "$TPL_AGENTS")" = "1 0" ] \
  && ok "AGENTS-sdd-section.md: una línea activa 'Spec IDs check: warn'" \
  || fail "AGENTS-sdd-section.md: debe haber una sola línea activa 'Spec IDs check: warn' ($(count_ids_check "$TPL_AGENTS"))"
dup="$(mktemp)"; { cat "$TPL_AGENTS"; echo "- Spec IDs check: warn"; } > "$dup"
[ "$(count_ids_check "$dup")" = "1 0" ] \
  && fail "la comprobación de 'Spec IDs check:' no detecta una línea duplicada" \
  || ok "mutación: dos líneas 'Spec IDs check:' se detectan"
rm -f "$dup"

for t in app-flow ux-brief; do
  grep -qF '## Notes (hand-written)' "$DOCS_SKILL/templates/$t.md" \
    && ok "$t.md: encabezado de notas" || fail "$t.md: falta '## Notes (hand-written)'"
done

# Cada `templates/<archivo>.md` citado por un SKILL.md o comando debe existir (sin comentarios HTML).
# En un SKILL.md se resuelve contra su propia carpeta; en un comando exige el prefijo `<skill>/`.
strip_html_comments() {
  awk '{ line=$0; out=""
    while (length(line)) {
      if (c) { i=index(line,"-->"); if (!i) line=""; else { line=substr(line,i+3); c=0 } }
      else   { i=index(line,"<!--"); if (!i) { out=out line; line="" } else { out=out substr(line,1,i-1); line=substr(line,i+4); c=1 } }
    }
    print out }' "$1"
}
while IFS= read -r f; do
  rel="${f#$ROOT/}"
  refs="$(strip_html_comments "$f" | grep -oE '([a-z0-9-]+/)?templates/[A-Za-z0-9._-]+\.md' | sort -u)"
  [ -n "$refs" ] || continue
  bad=0
  while IFS= read -r r; do
    case "$f" in
      */SKILL.md) skill_dir="$(dirname "$f")"; [[ "$r" == */templates/* ]] && target="$PLUGIN/skills/$r" || target="$skill_dir/$r" ;;
      *) [[ "$r" == */templates/* ]] && target="$PLUGIN/skills/$r" || target="" ;;
    esac
    if [ -z "$target" ]; then fail "$rel: referencia '$r' sin prefijo de skill"; bad=1
    elif [ ! -f "$target" ]; then fail "$rel: references $r, which does not exist"; bad=1; fi
  done <<< "$refs"
  [ "$bad" = 0 ] && ok "$rel: referencias a plantillas válidas"
done < <(find "$PLUGIN/skills" "$PLUGIN/commands" \( -name SKILL.md -o -path '*/commands/*.md' \))

# El formateador de Markdown rompe las líneas de firma con `___`; ninguna plantilla debe traer escapes.
broken="$(grep -rlE '\\\*\\\*|\\_\\_' "$PLUGIN/skills" --include='*.md' 2>/dev/null)"
[ -z "$broken" ] && ok "plantillas sin escapes \\*\\* / \\_\\_" \
  || fail "escapes rotos por el formateador en: $(printf '%s' "$broken" | tr '\n' ' ')"

echo "→ Linter de documentos generados (fixtures)"
LINT="$ROOT/tests/lint-docs.sh"
for g in "$ROOT"/tests/fixtures/docs/good-*.md; do
  bash "$LINT" "$g" >/dev/null && ok "pasa ${g#$ROOT/}" || fail "el linter rechaza ${g#$ROOT/}"
done
for b in "$ROOT"/tests/fixtures/docs/bad-*.md; do
  bash "$LINT" "$b" >/dev/null && fail "el linter acepta ${b#$ROOT/}" || ok "rechaza ${b#$ROOT/}"
done

echo "→ Linter de identificadores de spec"
LINT="$PLUGIN/skills/sdd-flow/scripts/lint-spec-ids.sh"
FIX="$ROOT/tests/fixtures/spec-ids"
if [ -f "$LINT" ]; then
  # lint_fixture <fixture> [linter]: copia el fixture a una carpeta limpia (los
  # fixtures del repo están en .sdd-ids-ignore) y lo revisa; imprime la salida.
  lint_fixture() {
    local src="$1" script="${2:-$LINT}" tmp rc
    tmp="$(mktemp -d)"
    if [ -d "$src" ]; then cp "$src"/* "$tmp"/; else cp "$src" "$tmp"/; fi
    (cd "$tmp" && set -- * && { [ -e "$1" ] || set --; } && bash "$script" -- "$@"); rc=$?
    rm -rf "$tmp"
    return "$rc"
  }
  bad_count=0
  for f in "$FIX"/good-*; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    if out="$(lint_fixture "$f")"; then ok "limpio: $name"; else fail "$name debería estar limpio: $out"; fi
  done
  for f in "$FIX"/bad-*; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"; bad_count=$((bad_count + 1))
    out="$(lint_fixture "$f")"; rc=$?
    if [ "$rc" -eq 1 ] && [ -n "$out" ]; then ok "detecta: $name"; else fail "$name debería tener hallazgos (exit $rc)"; fi
  done
  [ "$bad_count" -gt 0 ] || fail "no hay fixtures bad-* del linter"
  out="$(lint_fixture "$FIX/bad-tn.sh")"
  [ "$(printf '%s\n' "$out" | grep -c .)" = "3" ] \
    && ok "las tres formas de Tn se detectan" || fail "bad-tn.sh debería dar 3 hallazgos: $out"
  # Mutación: un fixture limpio con un identificador insertado debe fallar.
  mut="$(mktemp -d)"
  cp "$FIX/good-sh.sh" "$mut/m.sh"; echo "# (FR-9)" >> "$mut/m.sh"
  (cd "$mut" && bash "$LINT" -- m.sh >/dev/null 2>&1); rc=$?
  [ "$rc" -eq 1 ] && ok "mutación: un identificador insertado hace fallar" || fail "mutación: el fixture mutado no falló (exit $rc)"
  # Mutación del linter: sin la regla, un fixture malo pasaría.
  sed 's/(FR|RF|NFR|CHG)-/(ZZ)-/g' "$LINT" > "$mut/lint-broken.sh"
  lint_fixture "$FIX/bad-sh.sh" "$mut/lint-broken.sh" >/dev/null 2>&1 \
    && ok "mutación: sin la regla, bad-sh.sh no se detecta (el fixture depende de la regla)" \
    || fail "mutación: el linter roto aún detecta bad-sh.sh"
  rm -rf "$mut"
  # Este repo debe pasar su propio linter.
  out="$(cd "$ROOT" && bash "$LINT" 2>&1)"; rc=$?
  [ "$rc" -eq 0 ] && ok "el repo pasa su propio linter" || fail "el repo no pasa su linter: $out"
  # Plantillas de comunidad: el linter clasifica por nombre, así que se copian con el nombre real.
  TPL_DIR="$DOCS_SKILL/templates"
  for pair in security:SECURITY.md pull-request:PULL_REQUEST_TEMPLATE.md; do
    t="${pair%%:*}"; real="${pair#*:}"
    tf="$TPL_DIR/$t.md"
    [ -f "$tf" ] || continue
    ctmp="$(mktemp -d)"
    cp "$tf" "$ctmp/$real"
    (cd "$ctmp" && bash "$LINT" -- "$real" >/dev/null 2>&1); rc=$?
    [ "$rc" -eq 0 ] && ok "plantilla $t.md pasa el linter como $real" || fail "plantilla $t.md no pasa el linter como $real (exit $rc)"
    grep -qF 'Derived view' "$tf" \
      && fail "plantilla $t.md lleva cabecera de vista derivada" || ok "plantilla $t.md sin cabecera de vista derivada"
    if grep -q 'TODO: provide' "$tf" && ! grep -E 'TODO: provide[[:space:]]*$' "$tf" >/dev/null; then
      ok "plantilla $t.md: cada TODO: provide lleva descripción"
    else
      fail "plantilla $t.md: falta algún TODO: provide o alguno no tiene descripción"
    fi
    printf '\nSee FR-9 for details.\n' >> "$ctmp/$real"
    (cd "$ctmp" && bash "$LINT" -- "$real" >/dev/null 2>&1); rc=$?
    [ "$rc" -eq 1 ] && ok "mutación: FR-9 insertado en $t.md hace fallar el linter" || fail "mutación: $t.md con FR-9 no falló (exit $rc)"
    rm -rf "$ctmp"
  done
  # Mutación del linter: sin los dos nombres en classify, bad-security no se detecta.
  mut="$(mktemp -d)"
  sed 's/|SECURITY\.md|PULL_REQUEST_TEMPLATE\.md//' "$LINT" > "$mut/lint-broken.sh"
  if cmp -s "$LINT" "$mut/lint-broken.sh"; then
    fail "mutación: no se pudieron quitar los nombres de classify"
  elif [ -d "$FIX/bad-security" ]; then
    lint_fixture "$FIX/bad-security" "$mut/lint-broken.sh" >/dev/null 2>&1 \
      && ok "mutación: sin los nombres de classify, bad-security no se detecta" \
      || fail "mutación: el linter roto aún detecta bad-security"
  else
    fail "falta el fixture bad-security"
  fi
  rm -rf "$mut"
else
  fail "falta $LINT"
fi

echo "→ Hook de identificadores de spec (payloads reales de Claude Code)"
HOOK="$PLUGIN/claude-hooks/spec-ids-hook.sh"
HFIX="$ROOT/tests/fixtures/hooks"
if [ -f "$HOOK" ] && [ -f "$HFIX/post-write-with-id.json" ] && [ -f "$HFIX/post-write-clean.json" ] && [ -f "$HFIX/post-edit-with-id.json" ]; then
  [ -s "$HFIX/VERSION" ] && ok "fixtures capturados con Claude Code $(head -n 1 "$HFIX/VERSION")" || fail "falta tests/fixtures/hooks/VERSION"
  HP="$(mktemp -d)"; mkdir -p "$HP/src"
  printf '# Project\n\nSpec IDs check: warn\n' > "$HP/AGENTS.md"
  printf '<?php // see FR-3 here\n' > "$HP/src/a.php"
  printf '<?php echo 1;\n' > "$HP/src/b.php"
  # hook_run <payload> [hook]: sustituye __PROJECT__ y devuelve la salida del hook
  hook_run() {
    sed "s#__PROJECT__#$HP#g" "$1" | CLAUDE_PROJECT_DIR="$HP" bash "${2:-$HOOK}" 2>/dev/null
  }
  out="$(hook_run "$HFIX/post-write-with-id.json")"
  case "$out" in *'"additionalContext"'*'src/a.php:1: FR-3'*) ok "hook: avisa del identificador" ;; *) fail "hook: no avisó del identificador: $out" ;; esac
  printf '%s' "$out" | json_check_stdin 2>/dev/null \
    && ok "hook: la salida es JSON válido" || fail "hook: salida no es JSON válido: $out"
  out="$(hook_run "$HFIX/post-edit-with-id.json")"
  case "$out" in *'"additionalContext"'*'src/a.php:1: FR-3'*) ok "hook: avisa del identificador tras un Edit" ;; *) fail "hook: no avisó tras un Edit: $out" ;; esac
  [ -z "$(sed 's/"file_path"/"zzz"/' "$HFIX/post-edit-with-id.json" | sed "s#__PROJECT__#$HP#g" | CLAUDE_PROJECT_DIR="$HP" bash "$HOOK" 2>/dev/null)" ] \
    && ok "mutación: sin el campo file_path el hook no avisa (el fixture depende del campo)" \
    || fail "mutación: el hook avisó sin file_path"
  [ -z "$(hook_run "$HFIX/post-write-clean.json")" ] && ok "hook: archivo limpio sin salida" || fail "hook: el archivo limpio produjo salida"
  printf 'Spec IDs check: off\n' > "$HP/AGENTS.md"
  [ -z "$(hook_run "$HFIX/post-write-with-id.json")" ] && ok "hook: 'off' sin salida" || fail "hook: 'off' produjo salida"
  printf '# Project\n' > "$HP/AGENTS.md"
  [ -z "$(hook_run "$HFIX/post-write-with-id.json")" ] && ok "hook: sin línea sin salida" || fail "hook: sin línea produjo salida"
  printf 'Spec IDs check: warn\n' > "$HP/AGENTS.md"
  mv "$HP/src/a.php" "$HP/real.php"; ln -s ../real.php "$HP/src/a.php"
  [ -z "$(hook_run "$HFIX/post-write-with-id.json")" ] && ok "hook: symlink sin salida" || fail "hook: symlink produjo salida"
  rm "$HP/src/a.php"; { echo '<?php // FR-3'; head -c 1100000 /dev/zero | tr '\0' 'x'; } > "$HP/src/a.php"
  [ -z "$(hook_run "$HFIX/post-write-with-id.json")" ] && ok "hook: archivo de más de 1 MB sin salida" || fail "hook: archivo grande produjo salida"
  # Mutación: con la regla del linter anulada en una copia, el aviso debe desaparecer.
  printf '<?php // see FR-3 here\n' > "$HP/src/a.php"
  HM="$(mktemp -d)"; mkdir -p "$HM/claude-hooks" "$HM/skills/sdd-flow/scripts"
  cp "$HOOK" "$HM/claude-hooks/"
  sed 's/(FR|RF|NFR|CHG)-/(ZZ)-/g' "$LINT" > "$HM/skills/sdd-flow/scripts/lint-spec-ids.sh"
  [ -z "$(hook_run "$HFIX/post-write-with-id.json" "$HM/claude-hooks/spec-ids-hook.sh")" ] \
    && ok "mutación: sin la regla el hook no avisa (la prueba depende de la regla)" \
    || fail "mutación: el hook avisó con la regla anulada"
  # Un nombre de archivo con ':' y texto de sed no debe ejecutar nada.
  HG="$(mktemp -d)"; hname='a:1e touch PWNED:x.php'
  (cd "$HG" && git init -q . && git config user.email t@t && git config user.name t \
    && printf 'Spec IDs check: warn\n' > AGENTS.md && printf '<?php // FR-3\n' > "$hname" \
    && git add -A && git commit -qm i && printf '<?php // FR-3\n$x; // CHG-8\n' > "$hname")
  out="$(printf '{"tool_input":{"file_path":"%s/%s"}}' "$HG" "$hname" | CLAUDE_PROJECT_DIR="$HG" bash "$HOOK" 2>/dev/null)"
  if [ ! -e "$HG/PWNED" ] && [ ! -e PWNED ]; then ok "hook: un nombre de archivo con ':' no ejecuta comandos"; else fail "hook: un nombre de archivo ejecutó un comando"; fi
  case "$out" in *'CHG-8'*) ok "hook: nombre con ':' sigue reportando lo nuevo" ;; *) fail "hook: nombre con ':' no reportó: $out" ;; esac
  rm -rf "$HP" "$HM" "$HG"
else
  fail "falta el hook o los payloads capturados"
fi

echo "→ Status (sdd-status.sh)"
STATUS="$PLUGIN/skills/sdd-flow/scripts/sdd-status.sh"
SFIX="$ROOT/tests/fixtures/status"
if [ -f "$STATUS" ] && [ -d "$SFIX" ]; then
  # status_case <carpeta> [script]: ejecuta el script en la carpeta con sus args (si hay)
  status_case() {
    local dir="$1" script="${2:-$STATUS}" args=""
    [ -f "$dir/args" ] && args="$(cat "$dir/args")"
    (cd "$dir" && bash "$script" $args 2>&1)
  }
  for d in "$SFIX"/synthetic/*/; do
    name="$(basename "$d")"
    if [ "$(status_case "$d")" = "$(cat "$d/expected.txt")" ]; then ok "status sintético: $name"; else fail "status sintético: $name difiere de expected.txt"; fi
  done
  for n in 001 002 003; do
    if [ "$(cd "$SFIX/frozen" && bash "$STATUS" "$n" 2>&1)" = "$(cat "$SFIX/frozen/expected-$n.txt")" ]; then
      ok "status sobre la copia congelada de la spec $n"; else fail "status: la copia congelada de la spec $n difiere de expected-$n.txt"; fi
  done
  # Mutación 1: quitar una referencia a un FR de una tarea debe cambiar el informe.
  SM="$(mktemp -d)"; cp -r "$SFIX/frozen/." "$SM/"
  sed -E -i.bak 's/([^0-9])25([^0-9]|$)/\1xx\2/g' "$SM/specs/003-derived-docs/tasks.md"; rm -f "$SM"/specs/003-derived-docs/tasks.md.bak
  mout="$(cd "$SM" && bash "$STATUS" 003 2>&1)"
  case "$mout" in *'FRs without a task'*) ok "mutación: un FR sin referencia se informa" ;; *) fail "mutación: quitar una referencia no se detectó: $mout" ;; esac
  # Mutación 2: sin la expansión de rangos con guion largo, el caso "ranges" debe dejar de coincidir.
  sed 's/|–)/|ZZ)/' "$STATUS" > "$SM/broken-status.sh"
  if grep -q 'ZZ' "$SM/broken-status.sh" && [ "$(status_case "$SFIX/synthetic/ranges" "$SM/broken-status.sh")" != "$(cat "$SFIX/synthetic/ranges/expected.txt")" ]; then
    ok "mutación: sin la regla de rangos el caso 'ranges' deja de coincidir"; else fail "mutación: el script roto sigue igual en el caso 'ranges' (o no se aplicó)"; fi
  # Nunca más de 25 líneas ni escribe archivos.
  big="$(mktemp -d)"; mkdir -p "$big/docs"; touch "$big/docs/constitution.md"
  for i in $(seq 1 40); do n="$(printf '%03d' "$i")"; mkdir -p "$big/specs/$n-a" "$big/specs/$n-b"; done
  before="$(find "$big" | sort | wc -l)"
  [ "$(cd "$big" && bash "$STATUS" 2>&1 | wc -l | tr -d ' ')" -le 25 ] && ok "status: como máximo 25 líneas" || fail "status: supera las 25 líneas"
  [ "$(find "$big" | sort | wc -l)" = "$before" ] && ok "status: no escribe archivos" || fail "status: creó archivos"
  [ "$(cd "$big" && bash "$STATUS" 2>&1 | tail -n 1 | cut -c1-6)" = "Next: " ] && ok "status: la última línea es 'Next:'" || fail "status: la última línea no es 'Next:'"
  rm -rf "$SM" "$big"
else
  fail "falta $STATUS o tests/fixtures/status"
fi

# El comando status y la sección Status de sdd-flow citan el script y su alternativa.
# shellcheck disable=SC2088 # las rutas con ~ son texto literal tal como aparece en la documentación
for path in 'skills/sdd-flow/scripts/sdd-status.sh' '~/.claude/skills/sdd-flow/scripts/sdd-status.sh' '~/.config/opencode/skills/sdd-flow/scripts/sdd-status.sh'; do
  grep -qF "$path" "$PLUGIN/commands/status.md" \
    && ok "status.md cita $path" || fail "status.md no cita $path"
done
grep -qF '## Status' "$PLUGIN/skills/sdd-flow/SKILL.md" && grep -qF 'sdd-status.sh' "$PLUGIN/skills/sdd-flow/SKILL.md" \
  && grep -qF "If it can't run" "$PLUGIN/skills/sdd-flow/SKILL.md" \
  && ok "sdd-flow/SKILL.md: sección Status con script y alternativa" || fail "sdd-flow/SKILL.md: falta la sección Status (script y alternativa)"

# El comando skills y la sección "Skills inventory" de sdd-flow citan el script, sus rutas y la alternativa.
# shellcheck disable=SC2088 # las rutas con ~ son texto literal tal como aparece en la documentación
for path in 'skills/sdd-flow/scripts/sdd-skills.sh' '~/.claude/skills/sdd-flow/scripts/sdd-skills.sh' '~/.config/opencode/skills/sdd-flow/scripts/sdd-skills.sh'; do
  grep -qF "$path" "$PLUGIN/commands/skills.md" \
    && ok "skills.md cita $path" || fail "skills.md no cita $path"
done
# La sección se extrae sola: "If it can't run" ya existe en la sección Status y no debe valer por ella.
skills_section_ok() {
  local sec
  sec="$(awk '/^## /{on = ($0 == "## Skills inventory")} on' "$1")"
  [ -n "$sec" ] || return 1
  local needle
  # shellcheck disable=SC2088 # las rutas con ~ son texto literal tal como aparece en la documentación
  for needle in 'sdd-skills.sh' '~/.claude/skills/sdd-flow/scripts/sdd-skills.sh' '~/.config/opencode/skills/sdd-flow/scripts/sdd-skills.sh' \
                "If it can't run" 'explicit' 'templates/skills.md' 'Date:'; do
    printf '%s\n' "$sec" | grep -qF -- "$needle" || return 1
  done
}
SKILLFLOW="$PLUGIN/skills/sdd-flow/SKILL.md"
skills_section_ok "$SKILLFLOW" \
  && ok "sdd-flow/SKILL.md: sección Skills inventory con script, rutas, alternativa y aprobación" \
  || fail "sdd-flow/SKILL.md: falta la sección Skills inventory (script, rutas, alternativa y aprobación)"
# La puerta no es vacua: sin la sección, la misma comprobación debe fallar.
SKT="$(mktemp -d)"
awk '/^## /{skip = ($0 == "## Skills inventory")} !skip' "$SKILLFLOW" > "$SKT/SKILL.md"
if ! cmp -s "$SKILLFLOW" "$SKT/SKILL.md" && ! skills_section_ok "$SKT/SKILL.md"; then
  ok "mutación: sin la sección Skills inventory la comprobación falla"; else fail "mutación: quitar la sección Skills inventory no se detectó"; fi
rm -rf "$SKT"
frontmatter_value "$SKILLFLOW" description | grep -qF '/sdd:skills' \
  && ok "sdd-flow/SKILL.md: la descripción menciona /sdd:skills" || fail "sdd-flow/SKILL.md: la descripción no menciona /sdd:skills"
grep -qF '/sdd:skills' "$PLUGIN/skills/sdd-flow/templates/AGENTS-sdd-section.md" \
  && ok "AGENTS-sdd-section.md menciona /sdd:skills" || fail "AGENTS-sdd-section.md no menciona /sdd:skills"
# Los READMEs y el mapa de artefactos conocen el comando y el recuento de comandos.
for doc in README.md plugins/sdd/README.md; do
  grep -qF '/sdd:skills' "$ROOT/$doc" \
    && ok "$doc menciona el comando skills" || fail "$doc no menciona el comando skills"
done
# Los recuentos de comandos se calculan desde plugins/sdd/commands/ y se comparan con la prosa.
CMD_FILES=()
for f in "$PLUGIN"/commands/*.md; do CMD_FILES+=("$(basename "$f" .md)"); done
CMD_N=${#CMD_FILES[@]}
CMD_CROSS=$((CMD_N - 8))   # las 8 fases son fijas; el resto son transversales
CMD_OTHER=$((CMD_N - 9))   # transversales menos docs
check_phrase() { # <ruta relativa> <frase>
  if doc_has "$ROOT/$1" "$2"; then ok "$1: dice \"$2\""; else fail "$1: se esperaba \"$2\" (según plugins/sdd/commands/)"; fi
}
cmd_list_ok() { # <archivo>: la lista entre llaves de "The N commands" coincide con los archivos reales
  local listed actual
  listed="$(tr '\n' ' ' < "$1" | grep -o 'commands/{[^}]*}' | head -n1 | sed 's/^commands\/{//; s/}$//' | tr ',' '\n' | sort | tr '\n' ' ')"
  actual="$(printf '%s\n' "${CMD_FILES[@]}" | sort | tr '\n' ' ')"
  [ -n "$listed" ] && [ "$listed" = "$actual" ]
}
check_artifacts_cmds() { # <archivo>
  doc_has "$1" "The $CMD_N commands" && cmd_list_ok "$1" && doc_has "$1" 'docs/skills.md' && doc_has "$1" 'sdd-skills.sh'
}
if check_artifacts_cmds "$ROOT/docs/artifacts.md"; then
  ok "docs/artifacts.md: \"The $CMD_N commands\", lista de comandos real, docs/skills.md y sdd-skills.sh"
else
  fail "docs/artifacts.md: se esperaba \"The $CMD_N commands\" con la lista {$(printf '%s,' "${CMD_FILES[@]}" | sed 's/,$//')}, docs/skills.md y sdd-skills.sh"
fi
check_phrase README.md "the $CMD_N slash commands"
check_phrase README.md "plus $(num_word "$CMD_CROSS") cross-cutting commands"
check_phrase plugins/sdd/README.md "$(num_word "$CMD_CROSS") cross-cutting commands"
check_phrase plugins/sdd/skills/sdd-flow/SKILL.md "are the other $(num_word "$CMD_OTHER")"
# La puerta no es vacua: con otro número en una copia, la misma comprobación debe fallar.
CT="$(mktemp -d)"
sed "s/The $CMD_N commands/The $((CMD_N + 1)) commands/" "$ROOT/docs/artifacts.md" > "$CT/artifacts.md"
if cmp -s "$ROOT/docs/artifacts.md" "$CT/artifacts.md"; then
  fail "mutación: el sed no cambió el recuento de comandos"
elif ! check_artifacts_cmds "$CT/artifacts.md"; then
  ok "mutación: un recuento de comandos distinto hace fallar la comprobación"
else
  fail "mutación: un recuento de comandos distinto no se detectó"
fi
rm -rf "$CT"
grep -qF 'the 10' "$ROOT/README.md" && fail "README.md sigue diciendo 'the 10' comandos" || ok "README.md: sin el recuento antiguo de comandos"

echo "→ Inventario de skills (sdd-skills.sh)"
SKILLS="$PLUGIN/skills/sdd-flow/scripts/sdd-skills.sh"
KFIX="$ROOT/tests/fixtures/skills"
if [ -f "$SKILLS" ] && [ -d "$KFIX" ]; then
  # Los manifiestos de los fixtures llevan rutas absolutas: se copian a un directorio
  # temporal y __HOME__ / __PROJECT__ se sustituyen ahí. Nunca se toca el HOME real.
  KT="$(cd "$(mktemp -d)" && pwd -P)"
  for h in home-full home-empty home-broken; do cp -R "$KFIX/$h" "$KT/$h"; done
  cp -R "$KFIX/project" "$KT/project"; mkdir "$KT/blank"
  grep -rl -e __HOME__ -e __PROJECT__ "$KT" | while read -r f; do
    sed "s#__HOME__#$KT/home-full#g; s#__PROJECT__#$KT/project#g" "$f" > "$f.new" && mv "$f.new" "$f"
  done
  skills_snap() {
    (cd "$KT" && { find home-full home-empty home-broken project blank | sort
                   find home-full home-empty home-broken project -type f -exec cksum {} + | sort; })
  }
  ksnap0="$(skills_snap)"
  # skills_case <home> <directorio de trabajo> [script]: salida del script con ese HOME
  skills_case() {
    (cd "$2" && HOME="$1" XDG_CONFIG_HOME='' bash "${3:-$SKILLS}" 2>&1)
  }
  skills_case "$KT/home-full" "$KT/project" >/dev/null; krc=$?
  [ "$krc" = 0 ] && ok "skills: sale 0 con un inventario completo" || fail "skills: salió $krc con un inventario completo"
  kout="$(skills_case "$KT/home-full" "$KT/project")"
  [ "$kout" = "$(cat "$KFIX/expected.txt" 2>/dev/null)" ] \
    && ok "skills: el inventario completo coincide con expected.txt" || fail "skills: el inventario completo difiere de expected.txt"
  [ "$(skills_case "$KT/home-empty" "$KT/blank")" = "$(cat "$KFIX/expected-empty.txt" 2>/dev/null)" ] \
    && ok "skills: el home vacío coincide con expected-empty.txt" || fail "skills: el home vacío difiere de expected-empty.txt"
  [ "$(skills_case "$KT/home-broken" "$KT/blank")" = "$(cat "$KFIX/expected-broken.txt" 2>/dev/null)" ] \
    && ok "skills: los manifiestos rotos coinciden con expected-broken.txt" || fail "skills: los manifiestos rotos difieren de expected-broken.txt"
  # Nada de rutas absolutas ni de datos que no son del inventario.
  printf '%s\n' "$kout" | grep -q '^/' && fail "skills: una línea empieza por /" || ok "skills: ninguna línea empieza por /"
  for leak in "$KT" other-app projectPath installPath cache_path FAKE-SECRET fixture-user; do
    printf '%s\n' "$kout" | grep -qF -- "$leak" && fail "skills: la salida contiene '$leak'" || ok "skills: la salida no contiene '$leak'"
  done
  # El script no escribe nada: la instantánea se tomó antes de la primera ejecución y se compara tras todas.
  [ "$(skills_snap)" = "$ksnap0" ] && ok "skills: no escribe archivos ni cambia contenido" || fail "skills: modificó los homes o el proyecto"
  # Mutaciones: un script roto de forma controlada debe dejar de coincidir con lo esperado.
  skills_mutant() { # nombre expresión-sed: crea $KT/mut-<nombre>.sh; falla si sed no cambió nada
    sed "$2" "$SKILLS" > "$KT/mut-$1.sh"
    ! cmp -s "$SKILLS" "$KT/mut-$1.sh"
  }
  if skills_mutant ambito 's#project|local) \[ "\$p_ppath" = "\$project_dir" \] || continue ;;#project|local) ;;#'; then
    [ "$(skills_case "$KT/home-full" "$KT/project" "$KT/mut-ambito.sh")" != "$(cat "$KFIX/expected.txt")" ] \
      && ok "mutación: sin el filtro de ámbito el inventario deja de coincidir" || fail "mutación: quitar el filtro de ámbito no se detectó"
  else fail "mutación: el filtro de ámbito no se pudo quitar (¿cambió el script?)"; fi
  if skills_mutant toolkit 's#case "\$name" in sdd-flow|spec-generator|sdd-documents) continue ;; esac#:#'; then
    [ "$(skills_case "$KT/home-full" "$KT/project" "$KT/mut-toolkit.sh")" != "$(cat "$KFIX/expected.txt")" ] \
      && ok "mutación: sin la exclusión del toolkit el inventario deja de coincidir" || fail "mutación: quitar la exclusión del toolkit no se detectó"
  else fail "mutación: la exclusión del toolkit no se pudo quitar (¿cambió el script?)"; fi
  if skills_mutant escritura 's#^project_dir="\$(pwd -P)"#&; : > "$home_dir/.claude/skills/.escrito"#'; then
    ksnap="$(skills_snap)"
    skills_case "$KT/home-full" "$KT/project" "$KT/mut-escritura.sh" >/dev/null
    [ "$(skills_snap)" != "$ksnap" ] \
      && ok "mutación: un script que escribe en el home se detecta" || fail "mutación: la escritura en el home no se detectó"
  else fail "mutación: la escritura no se pudo añadir (¿cambió el script?)"; fi
  rm -rf "$KT"
else
  fail "falta $SKILLS o tests/fixtures/skills"
fi

echo "→ Prueba de humo de clientes (solo sintaxis)"
# El script real necesita los CLIs y se ejecuta a mano; la puerta solo comprueba que parsea.
if [ -f "$ROOT/tests/smoke-clients.sh" ]; then
  bash -n "$ROOT/tests/smoke-clients.sh" 2>/dev/null \
    && ok "tests/smoke-clients.sh: sintaxis correcta" || fail "tests/smoke-clients.sh: error de sintaxis"
  grep -q 'smoke-clients' "$ROOT/.github/workflows/validate.yml" \
    && fail "el workflow de CI no debe ejecutar smoke-clients.sh" || ok "el workflow de CI no ejecuta smoke-clients.sh"
else
  fail "falta tests/smoke-clients.sh"
fi

echo "→ shellcheck (scripts de shell)"
# Umbral warning: los avisos de estilo/info no bloquean, los de corrección sí.
# Los fixtures quedan fuera porque contienen scripts rotos a propósito.
SC_FILES=()
while IFS= read -r f; do SC_FILES+=("$f"); done < <(
  cd "$ROOT" && find . -name '*.sh' -not -path './tests/fixtures/*' -not -path './.git/*' | sort
)
if [ "${#SC_FILES[@]}" -eq 0 ]; then
  fail "shellcheck: no se encontró ningún script *.sh"
elif command -v shellcheck >/dev/null 2>&1; then
  sc_out="$(cd "$ROOT" && shellcheck -S warning -s bash "${SC_FILES[@]}" 2>&1)" \
    && ok "shellcheck -S warning: ${#SC_FILES[@]} scripts limpios ($(shellcheck --version | sed -n 2p))" \
    || fail "shellcheck encontró problemas:
$sc_out"
  SCT="$(mktemp -d)"
  printf '#!/usr/bin/env bash\ncd "$1"\nrm -rf ./*\n' > "$SCT/cd-sin-guarda.sh"
  if shellcheck -S warning -s bash "$SCT/cd-sin-guarda.sh" >/dev/null 2>&1; then
    fail "mutación: un cd sin guarda no hizo fallar shellcheck"
  else ok "mutación: un cd sin guarda hace fallar shellcheck"; fi
  rm -rf "$SCT"
elif [ "${CI:-}" = "true" ]; then
  fail "shellcheck es obligatorio en CI"
else
  echo "  - shellcheck no instalado: se omite"
fi

echo "→ Versión"
# Las cuatro cadenas: plugin.json (Claude), plugin.json (Copilot) y las dos del marketplace de Copilot.
versions="$(
  { grep -o '"version": *"[^"]*"' "$PLUGIN/.claude-plugin/plugin.json"
    grep -o '"version": *"[^"]*"' "$COPILOT_PLUGIN"
    grep -o '"version": *"[^"]*"' "$COPILOT_MARKETPLACE"; } 2>/dev/null \
  | sed 's/.*: *"\(.*\)"/\1/'
)"
count="$(printf '%s\n' "$versions" | grep -c .)"
distinct="$(printf '%s\n' "$versions" | sort -u | grep -c .)"
canonical="$(printf '%s\n' "$versions" | head -n 1)"
if [ "$count" = "4" ] && [ "$distinct" = "1" ]; then
  ok "las 4 cadenas de versión coinciden ($canonical)"
else
  fail "versiones de manifiestos inconsistentes ($count cadenas, $distinct distintas): $(printf '%s' "$versions" | tr '\n' ' ')"
fi
badge_ok() { # <README>: la insignia de versión coincide con la versión canónica
  grep -qF "img.shields.io/badge/plugin-$canonical-" "$1"
}
if [ -n "$canonical" ] && badge_ok "$ROOT/README.md"; then
  ok "README.md: la insignia de versión coincide ($canonical)"
else
  fail "README.md: la insignia 'plugin-$canonical' no coincide con la versión de los manifiestos"
fi
BT="$(mktemp -d)"
sed 's#badge/plugin-[0-9][0-9.]*-#badge/plugin-0.0.0-#' "$ROOT/README.md" > "$BT/README.md"
if cmp -s "$ROOT/README.md" "$BT/README.md"; then
  fail "mutación: el sed no cambió la insignia de versión"
elif ! badge_ok "$BT/README.md"; then
  ok "mutación: una insignia con otra versión hace fallar la comprobación"
else fail "mutación: una insignia con otra versión no se detectó"; fi
rm -rf "$BT"
if [ -n "$canonical" ] && grep -qF "## [$canonical]" "$ROOT/CHANGELOG.md"; then
  ok "CHANGELOG.md tiene el encabezado [$canonical]"
else
  fail "CHANGELOG.md no tiene el encabezado '## [$canonical]'"
fi

echo "→ install.sh"
if [ -f "$ROOT/install.sh" ]; then
  [ -x "$ROOT/install.sh" ] && ok "ejecutable" || fail "install.sh no es ejecutable (chmod +x)"
  bash -n "$ROOT/install.sh" && ok "sintaxis" || fail "install.sh: error de sintaxis bash"
else
  fail "falta install.sh"
fi

echo "→ install.sh — prueba de humo (HOME temporal)"
if [ -x "$ROOT/install.sh" ]; then
  SMOKE="$(mktemp -d)"
  trap 'rm -rf "$SMOKE"' EXIT
  # Una variable heredada del entorno apuntaría la instalación fuera del HOME temporal.
  unset XDG_CONFIG_HOME

  # target ausente / inválido → salida 1
  HOME="$SMOKE" "$ROOT/install.sh" >/dev/null 2>&1 \
    && fail "sin --target debería salir 1" || ok "sin --target sale 1"
  HOME="$SMOKE" "$ROOT/install.sh" --target zzz >/dev/null 2>&1 \
    && fail "--target inválido debería salir 1" || ok "--target inválido sale 1"
  HOME="$SMOKE" "$ROOT/install.sh" --target >/dev/null 2>&1 \
    && fail "--target sin valor debería salir 1" || ok "--target sin valor sale 1"

  # --dry-run no escribe nada
  HOME="$SMOKE" "$ROOT/install.sh" --target both --dry-run >/dev/null 2>&1
  if [ -z "$(find "$SMOKE" -type f 2>/dev/null)" ]; then ok "--dry-run no escribe"; else fail "--dry-run escribió archivos"; fi

  # instalación real → los 4 destinos con archivos, commands con prefijo sdd-
  HOME="$SMOKE" "$ROOT/install.sh" --target both >/dev/null 2>&1
  for d in \
    "$SMOKE/.claude/skills/sdd-flow/SKILL.md" \
    "$SMOKE/.claude/commands/sdd-spec.md" \
    "$SMOKE/.claude/commands/sdd-docs.md" \
    "$SMOKE/.claude/skills/sdd-documents/templates/delivery.md" \
    "$SMOKE/.claude/skills/sdd-documents/templates/app-flow.md" \
    "$SMOKE/.claude/skills/sdd-documents/templates/ux-brief.md" \
    "$SMOKE/.claude/skills/sdd-documents/templates/prd.md" \
    "$SMOKE/.claude/skills/sdd-documents/templates/security.md" \
    "$SMOKE/.claude/skills/sdd-documents/templates/pull-request.md" \
    "$SMOKE/.config/opencode/skills/sdd-flow/SKILL.md" \
    "$SMOKE/.config/opencode/commands/sdd-spec.md" \
    "$SMOKE/.config/opencode/commands/sdd-docs.md" \
    "$SMOKE/.config/opencode/skills/sdd-documents/templates/delivery.md" \
    "$SMOKE/.config/opencode/skills/sdd-documents/templates/app-flow.md" \
    "$SMOKE/.config/opencode/skills/sdd-documents/templates/ux-brief.md" \
    "$SMOKE/.config/opencode/skills/sdd-documents/templates/prd.md" \
    "$SMOKE/.config/opencode/skills/sdd-documents/templates/security.md" \
    "$SMOKE/.config/opencode/skills/sdd-documents/templates/pull-request.md" \
    "$SMOKE/.config/opencode/skills/spec-generator/LICENSE-APACHE" \
    "$SMOKE/.config/opencode/skills/spec-generator/NOTICE" \
    "$SMOKE/.claude/skills/sdd-flow/LICENSE-APACHE" \
    "$SMOKE/.claude/skills/sdd-flow/NOTICE" \
    "$SMOKE/.claude/skills/sdd-flow/scripts/sdd-skills.sh" \
    "$SMOKE/.config/opencode/skills/sdd-flow/scripts/sdd-skills.sh"; do
    [ -f "$d" ] && ok "existe ${d#$SMOKE/}" || fail "falta ${d#$SMOKE/}"
  done
  [ -f "$SMOKE/.claude/commands/spec.md" ] && fail "command sin prefijo en destino plano" || ok "commands prefijados (sin spec.md suelto)"

  # idempotencia: segunda pasada sin cambios
  out2="$(HOME="$SMOKE" "$ROOT/install.sh" --target both 2>&1)"
  printf '%s\n' "$out2" | grep -q "No changes" && ok "idempotente" || fail "segunda pasada no fue idempotente: $out2"

  # --force restaura un destino modificado
  echo "modificado" >> "$SMOKE/.claude/commands/sdd-spec.md"
  HOME="$SMOKE" "$ROOT/install.sh" --target claude >/dev/null 2>&1
  cmp -s "$PLUGIN/commands/spec.md" "$SMOKE/.claude/commands/sdd-spec.md" \
    && fail "sin --force no debería sobrescribir" || ok "sin --force respeta el destino modificado"
  HOME="$SMOKE" "$ROOT/install.sh" --target claude --force >/dev/null 2>&1
  cmp -s "$PLUGIN/commands/spec.md" "$SMOKE/.claude/commands/sdd-spec.md" \
    && ok "--force restaura el destino" || fail "--force no restauró el destino"

  # huérfanos: se avisan sin --prune y se borran con --prune, sin tocar lo ajeno
  mkdir -p "$SMOKE/.claude/skills/otra-skill"
  echo x > "$SMOKE/.claude/skills/otra-skill/SKILL.md"
  echo x > "$SMOKE/.claude/skills/sdd-documents/templates/viejo.md"
  echo x > "$SMOKE/.claude/commands/sdd-viejo.md"
  echo x > "$SMOKE/.claude/commands/propio.md"
  out3="$(HOME="$SMOKE" "$ROOT/install.sh" --target claude 2>&1)"
  printf '%s\n' "$out3" | grep -q "orphan" && [ -f "$SMOKE/.claude/commands/sdd-viejo.md" ] \
    && ok "huérfanos: avisa sin borrar" || fail "huérfanos: debería avisar sin borrar: $out3"
  HOME="$SMOKE" "$ROOT/install.sh" --target claude --prune --dry-run >/dev/null 2>&1
  [ -f "$SMOKE/.claude/commands/sdd-viejo.md" ] && ok "--prune --dry-run no borra" || fail "--prune --dry-run borró"
  HOME="$SMOKE" "$ROOT/install.sh" --target claude --prune >/dev/null 2>&1
  if [ ! -f "$SMOKE/.claude/commands/sdd-viejo.md" ] && [ ! -f "$SMOKE/.claude/skills/sdd-documents/templates/viejo.md" ]; then
    ok "--prune borra huérfanos del toolkit"; else fail "--prune no borró los huérfanos"; fi
  [ -f "$SMOKE/.claude/commands/propio.md" ] && [ -f "$SMOKE/.claude/skills/otra-skill/SKILL.md" ] \
    && ok "--prune respeta lo ajeno" || fail "--prune borró archivos ajenos al toolkit"

  # opencode respeta XDG_CONFIG_HOME
  XDG="$(mktemp -d)"
  HOME="$SMOKE" XDG_CONFIG_HOME="$XDG" "$ROOT/install.sh" --target opencode >/dev/null 2>&1
  [ -f "$XDG/opencode/skills/sdd-flow/SKILL.md" ] && [ -f "$XDG/opencode/commands/sdd-spec.md" ] \
    && ok "opencode instala bajo XDG_CONFIG_HOME" || fail "opencode ignoró XDG_CONFIG_HOME"
  rm -rf "$XDG"

  rm -rf "$SMOKE"; trap - EXIT
fi

echo
if [ "$errors" -eq 0 ]; then
  echo "OK — sin problemas."
  exit 0
else
  echo "FALLO — $errors problema(s)."
  exit 1
fi
