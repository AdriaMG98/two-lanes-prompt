#!/usr/bin/env bash
# Comprueba que los dos prompts (es, en) dicen lo mismo y se pueden pegar tal cual.
# Uso: bash pruebas/comprobar.sh   (desde la raíz del repo o desde cualquier sitio)
set -u
cd "$(dirname "$0")/.." || exit 1

ok=0; total=0
check() { # check "<descripción>" <comando...>
  local desc=$1; shift
  total=$((total + 1))
  if "$@" >/dev/null 2>&1; then ok=$((ok + 1)); echo "ok   $desc"
  else echo "FALLA $desc"; fi
}

cuenta() { grep -cE "$1" "$2"; }
iguales() { [ "$(cuenta "$1" prompt.es.md)" = "$(cuenta "$1" prompt.en.md)" ]; }
contiene() { grep -qF -- "$2" "$1"; }
# Cuenta caracteres, no bytes, sea cual sea el locale: quita los bytes de continuación UTF-8.
lineas_cortas() {
  ! LC_ALL=C awk '{ s = $0; gsub(/[\200-\277]/, "", s); if (length(s) > 100) bad = 1 }
                  END { exit !bad }' "$1"
}
sin_cercas() { ! grep -q '^```' "$1"; }
sin_tabs() { ! grep -qP '\t' "$1"; }
utf8() { iconv -f UTF-8 -t UTF-8 "$1" >/dev/null; }
secciones_en_orden() {
  diff <(grep -E '^## ' prompt.es.md | sed -E 's/^## (Idea|Carril 1|Carril 2|Reglas).*/\1/') \
       <(grep -E '^## ' prompt.en.md | sed -E 's/^## (Underlying|Lane 1|Lane 2|Rules).*/\1/' |
         sed -e 's/^Underlying$/Idea/' -e 's/^Lane 1$/Carril 1/' -e 's/^Lane 2$/Carril 2/' \
             -e 's/^Rules$/Reglas/')
}

for f in prompt.es.md prompt.en.md; do
  check "$f existe y no está vacío" test -s "$f"
  check "$f es UTF-8 válido" utf8 "$f"
  check "$f no tiene líneas de más de 100 caracteres" lineas_cortas "$f"
  check "$f no tiene cercas de código (se pega tal cual)" sin_cercas "$f"
  check "$f no tiene tabuladores" sin_tabs "$f"
done

check "mismo número de secciones (##)" iguales '^## '
check "mismo número de puntos (- )" iguales '^- '
check "secciones en el mismo orden" secciones_en_orden

# Lo que el README promete que el prompt pide, en los dos idiomas.
for par in "pull --rebase|pull --rebase" "frontmatter|frontmatter" ".gitignore|.gitignore" \
           "worktree|worktree" "BLOQUEADO|BLOCKED" "SIN_ENCARGO|NO_TASK" \
           "criterios.md|criteria.md" "niveles.json|levels.json" "--publicar|--publish" \
           "EN SOMBRA|IN SHADOW" "No Tocar|Don't touch" "claude -p|claude -p" \
           "codex exec|codex exec" "launchd|launchd" "ANTES del commit|BEFORE the automatic commit" \
           "No empieces|Don't start the next phase"; do
  es=${par%%|*}; en=${par#*|}
  check "es pide «$es»" grep -qiF -- "$es" prompt.es.md
  check "en pide «$en»" grep -qiF -- "$en" prompt.en.md
done

# Los README enlazan a ficheros que existen.
for r in README.md README.en.md; do
  for l in $(grep -oE '\]\(([^)#:]+)\)' "$r" | sed -E 's/^\]\(|\)$//g'); do
    check "$r enlaza a $l, que existe" test -e "$l"
  done
done

check "demo/demo.sh tiene sintaxis bash válida" bash -n demo/demo.sh

echo "RESUMEN: $ok/$total"
[ "$ok" -eq "$total" ]
