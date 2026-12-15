# Verifica los requisitos del Paso 0. Uso: ./scripts/verify-setup.ps1
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$script:ok = 0; $script:fail = 0
function Pass($m) { Write-Host "✅ $m"; $script:ok++ }
function Miss($m, $fix) { Write-Host "❌ $m"; Write-Host "   → $fix"; $script:fail++ }
function Has($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

if (Has node) {
  $v = (node -v).TrimStart('v'); $major = [int]($v.Split('.')[0])
  if ($major -ge 20) { Pass "Node $v" } else { Miss "Node $v (se necesita 20 o superior)" "Instala la versión LTS desde https://nodejs.org" }
} else { Miss "Node no encontrado" "Instala la versión LTS desde https://nodejs.org" }

if (Has npx) { Pass "npx" } else { Miss "npx no encontrado" "Viene con Node; reinstala Node" }
if (Has git) { Pass (git --version) } else { Miss "Git no encontrado" "https://git-scm.com/downloads" }

if (Has az) {
  Pass "Azure CLI $(az version --query '\"azure-cli\"' -o tsv 2>$null)"
  az extension show --name azure-devops *> $null
  if ($LASTEXITCODE -eq 0) { Pass "Extensión azure-devops" } else { Miss "Falta la extensión azure-devops" "az extension add --name azure-devops" }
  # Pide un token real para Azure DevOps (az account show solo lee la caché y no detecta sesiones caducadas)
  az account get-access-token --resource 499b84ac-1321-427f-aa17-267ca6975798 -o none *> $null
  if ($LASTEXITCODE -eq 0) { Pass "Sesión de Azure CLI válida para Azure DevOps ($(az account show --query user.name -o tsv 2>$null))" }
  else { Miss "No hay sesión válida en Azure CLI (o caducó)" "az login --allow-no-subscriptions  (con la cuenta de tu organización)" }
} else { Miss "Azure CLI no encontrado" "https://learn.microsoft.com/cli/azure/install-azure-cli" }

if (Has code) { Pass "VS Code (comando 'code')" } else { Miss "Comando 'code' no encontrado" "Instala VS Code y activa 'Shell Command: Install code in PATH'" }

Write-Host ""
Write-Host "Resultado: $script:ok correctos, $script:fail pendientes."
Write-Host "No se puede verificar desde aquí: que GitHub Copilot esté activo en VS Code y que tu organización de Azure DevOps exista."
if ($script:fail -gt 0) { exit 1 }
