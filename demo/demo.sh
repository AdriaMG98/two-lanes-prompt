#!/usr/bin/env bash
# Pega el prompt en un agente no interactivo, dentro de una carpeta vacía y SIN permiso para
# escribir nada, e imprime su primera respuesta: las preguntas y el plan por fases.
#
# Uso: bash demo/demo.sh [es|en] [codex|claude]
#   es|en          idioma del prompt (por defecto: es)
#   codex|claude   agente con el que probarlo (por defecto: el primero que encuentre)
#
# El agente no ve tu configuración: no se cargan tus ajustes, MCP, hooks ni instrucciones
# globales (AGENTS.md, CLAUDE.md) y git no lee tu ~/.gitconfig. Solo se reutiliza tu inicio
# de sesión (o CODEX_API_KEY / ANTHROPIC_API_KEY, si los tienes exportados).
# Si el agente falla, verás su código de salida y las últimas líneas de su registro.
# DEMO_TIMEOUT (segundos, por defecto 600) corta un agente que se quede colgado.
set -euo pipefail

idioma=${1:-es}
agente=${2:-}
limite=${DEMO_TIMEOUT:-600}
raiz=$(cd "$(dirname "$0")/.." && pwd)
prompt="$raiz/prompt.$idioma.md"
[ -f "$prompt" ] || { echo "No existe $prompt (usa es o en)" >&2; exit 2; }

if [ -z "$agente" ]; then
  if command -v codex >/dev/null; then agente=codex
  elif command -v claude >/dev/null; then agente=claude
  else echo "Necesito codex o claude en el PATH." >&2; exit 2; fi
fi
case "$agente" in
  codex|claude) ;;
  *) echo "Agente desconocido: $agente (usa codex o claude)" >&2; exit 2 ;;
esac
command -v "$agente" >/dev/null || { echo "No encuentro $agente en el PATH." >&2; exit 2; }

# Dónde guarda Codex tu sesión, leído antes de vaciar HOME.
codex_real=${CODEX_HOME:-$HOME/.codex}

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/trabajo" "$T/home" "$T/codex"
cd "$T/trabajo"
export GIT_CONFIG_GLOBAL=/dev/null

# Corta el agente si se cuelga (timeout no viene en todos los sistemas; si falta, sin tope).
con_tope() { if command -v timeout >/dev/null; then timeout "$limite" "$@"; else "$@"; fi; }

fallo() { # fallo <código> <registro>
  echo "El agente ($agente) ha fallado con código $1. Últimas líneas de su registro:" >&2
  tail -n 20 "$2" >&2 || true
  if [ "$1" -eq 124 ]; then
    echo "Se agotó el tiempo (${limite} s). Súbelo con DEMO_TIMEOUT=<segundos>." >&2
  fi
  exit "$1"
}

rc=0
case "$agente" in
  codex)
    # HOME y CODEX_HOME vacíos: ni config.toml (MCP, perfiles) ni AGENTS.md global. Solo se
    # enlaza tu auth.json para reutilizar la sesión; con CODEX_API_KEY, ni siquiera eso.
    if [ -z "${CODEX_API_KEY:-}" ] && [ -f "$codex_real/auth.json" ]; then
      ln -s "$codex_real/auth.json" "$T/codex/auth.json"
    fi
    # -s read-only: el agente puede leer, pero no escribir ni ejecutar nada que cambie el disco.
    HOME="$T/home" CODEX_HOME="$T/codex" \
      con_tope codex exec --skip-git-repo-check --ephemeral -s read-only -C "$T/trabajo" \
      -o "$T/respuesta.txt" - < "$prompt" > "$T/registro.txt" 2>&1 || rc=$?
    ;;
  claude)
    # --tools "": sin herramientas; solo puede contestar con texto. Sin tus ajustes, MCP,
    # hooks ni CLAUDE.md; la sesión es la tuya de siempre. El prompt va por stdin: --tools
    # admite varios valores y se tragaría un prompt pasado como argumento.
    CLAUDE_CODE_DISABLE_CLAUDE_MDS=1 CLAUDE_CODE_DISABLE_AUTO_MEMORY=1 \
      con_tope claude -p --tools "" --setting-sources "" --strict-mcp-config \
      < "$prompt" > "$T/respuesta.txt" 2> "$T/registro.txt" || rc=$?
    ;;
esac

if [ "$rc" -ne 0 ] || [ ! -s "$T/respuesta.txt" ]; then
  fallo "$((rc ? rc : 1))" "$T/registro.txt"
fi
cat "$T/respuesta.txt"
[ -z "$(tail -c 1 "$T/respuesta.txt")" ] || echo
