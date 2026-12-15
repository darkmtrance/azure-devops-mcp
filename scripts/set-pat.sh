#!/usr/bin/env bash
# Plan B de autenticación: PAT. Úsalo con "source" para que la variable quede en TU terminal:
#   source ./scripts/set-pat.sh
# El MCP oficial espera PERSONAL_ACCESS_TOKEN = base64("<email>:<pat>"). El email puede ser cualquiera no vacío.
# El token NO se escribe en ningún archivo: solo vive en esta sesión de terminal.
read -r -p "Email (cualquier valor no vacío): " ADO_EMAIL
read -r -s -p "Pega tu PAT (no se mostrará): " ADO_PAT; echo
export PERSONAL_ACCESS_TOKEN="$(printf '%s:%s' "$ADO_EMAIL" "$ADO_PAT" | base64 | tr -d '\n')"
unset ADO_PAT ADO_EMAIL
echo "✅ PERSONAL_ACCESS_TOKEN definido solo en esta terminal."
echo "   Ahora abre VS Code DESDE esta misma terminal para que lo herede:  code ."
