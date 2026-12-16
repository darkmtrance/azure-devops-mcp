#!/usr/bin/env bash
# Benchmark MCP vs skill para consultas al board de Azure DevOps.
# Requisitos: Claude Code (`claude`), Node 20+, Python 3, Azure CLI con `az login`,
# y un proyecto con el backlog del taller (scripts/seed-backlog.*).
# Uso: ./docs/benchmark/run.sh <organizacion> [ejecuciones=2]
# Costo aproximado: USD 0,25 por ejecución completa de cada consulta (unos USD 3 con 2 ejecuciones).
set -euo pipefail
ORG="${1:?Uso: run.sh <organizacion> [ejecuciones]}"; RUNS="${2:-2}"
HERE="$(cd "$(dirname "$0")" && pwd)"; REPO="$(cd "$HERE/../.." && pwd)"
WORK="$(mktemp -d)"; echo "Directorio de trabajo: $WORK"
mkdir -p "$WORK/mcp" "$WORK/skill/.claude/skills"
cp -r "$REPO/skills/ado-board" "$WORK/skill/.claude/skills/"
NPX='["-y","@azure-devops/mcp","'"$ORG"'","-d","core","work","work-items","-a","azcli"]'
if [[ "$OSTYPE" == msys* || "$OSTYPE" == cygwin* ]]; then
  echo '{"mcpServers":{"ado":{"command":"cmd","args":["/c","npx",'"${NPX:1}"'}}}' > "$WORK/mcp/mcp.json"
else
  echo '{"mcpServers":{"ado":{"command":"npx","args":'"$NPX"'}}}' > "$WORK/mcp/mcp.json"
fi
echo '{"mcpServers":{}}' > "$WORK/skill/empty.json"
: > "$HERE/results.jsonl"
for run in $(seq 1 "$RUNS"); do q=0
  while IFS= read -r prompt; do q=$((q+1))
    ( cd "$WORK/mcp" && claude -p "$prompt" --mcp-config mcp.json --strict-mcp-config \
        --allowedTools "mcp__ado" --output-format stream-json --verbose < /dev/null > "q$q-r$run.jsonl" 2>/dev/null
      python "$HERE/metrics.py" "q$q-r$run.jsonl" MCP "$q" "$run" >> "$HERE/results.jsonl" )
    ( cd "$WORK/skill" && ADO_ORG="$ORG" claude -p "$prompt" --mcp-config empty.json --strict-mcp-config \
        --allowedTools "Skill,Bash(python:*)" --output-format stream-json --verbose < /dev/null > "q$q-r$run.jsonl" 2>/dev/null
      python "$HERE/metrics.py" "q$q-r$run.jsonl" SKILL "$q" "$run" >> "$HERE/results.jsonl" )
    echo "ejecución $run · consulta $q lista"
  done < "$HERE/prompts.txt"
done
python "$HERE/summarize.py" "$HERE/results.jsonl"
