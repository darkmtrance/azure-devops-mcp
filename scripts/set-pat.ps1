# Plan B de autenticación: PAT. Ejecútalo con punto para que la variable quede en TU terminal:
#   . ./scripts/set-pat.ps1
# El MCP oficial espera PERSONAL_ACCESS_TOKEN = base64("<email>:<pat>"). El email puede ser cualquiera no vacío.
# El token NO se escribe en ningún archivo: solo vive en esta sesión de terminal.
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$email = Read-Host "Email (cualquier valor no vacío)"
$secure = Read-Host "Pega tu PAT (no se mostrará)" -AsSecureString
$pat = [System.Net.NetworkCredential]::new('', $secure).Password
$env:PERSONAL_ACCESS_TOKEN = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("${email}:${pat}"))
Remove-Variable pat, secure, email
Write-Host "✅ PERSONAL_ACCESS_TOKEN definido solo en esta terminal."
Write-Host "   Ahora abre VS Code DESDE esta misma terminal para que lo herede:  code ."
