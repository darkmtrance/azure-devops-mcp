#!/usr/bin/env bash
# Verifica los requisitos del Paso 0. Uso: ./scripts/verify-setup.sh
ok=0; fail=0
pass() { echo "✅ $1"; ok=$((ok+1)); }
miss() { echo "❌ $1"; echo "   → $2"; fail=$((fail+1)); }

if command -v node >/dev/null; then
  v=$(node -v | sed 's/^v//'); major=${v%%.*}
  [ "$major" -ge 20 ] && pass "Node $v" || miss "Node $v (se necesita 20 o superior)" "Instala la versión LTS desde https://nodejs.org"
else miss "Node no encontrado" "Instala la versión LTS desde https://nodejs.org"; fi

command -v npx >/dev/null && pass "npx" || miss "npx no encontrado" "Viene con Node; reinstala Node"
command -v git >/dev/null && pass "$(git --version)" || miss "Git no encontrado" "https://git-scm.com/downloads"

if command -v az >/dev/null; then
  pass "Azure CLI $(az version --query '"azure-cli"' -o tsv 2>/dev/null)"
  az extension show --name azure-devops >/dev/null 2>&1 && pass "Extensión azure-devops" \
    || miss "Falta la extensión azure-devops" "az extension add --name azure-devops"
  # Pide un token real para Azure DevOps (az account show solo lee la caché y no detecta sesiones caducadas)
  if az account get-access-token --resource 499b84ac-1321-427f-aa17-267ca6975798 -o none >/dev/null 2>&1; then
    pass "Sesión de Azure CLI válida para Azure DevOps ($(az account show --query user.name -o tsv))"
  else
    miss "No hay sesión válida en Azure CLI (o caducó)" "az login --allow-no-subscriptions  (con la cuenta de tu organización)"
  fi
else miss "Azure CLI no encontrado" "https://learn.microsoft.com/cli/azure/install-azure-cli"; fi

command -v code >/dev/null && pass "VS Code (comando 'code')" \
  || miss "Comando 'code' no encontrado" "Instala VS Code y activa 'Shell Command: Install code in PATH'"

echo
echo "Resultado: $ok correctos, $fail pendientes."
echo "No se puede verificar desde aquí: que GitHub Copilot esté activo en VS Code y que tu organización de Azure DevOps exista."
[ "$fail" -eq 0 ]
