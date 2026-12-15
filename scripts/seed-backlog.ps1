# Precarga el backlog del workshop: 2 sprints, 1 Epic, 2 Features, 6 User Stories y algunas Tasks.
# Uso: ./scripts/seed-backlog.ps1 -Org mi-org -Project task-api-workshop
param(
  [Parameter(Mandatory = $true)][string]$Org,
  [Parameter(Mandatory = $true)][string]$Project
)
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = 'Stop'
$OrgUrl = "https://dev.azure.com/$Org"
$Team = "$Project Team"
$today = (Get-Date).ToUniversalTime().Date
$S1Start = $today.AddDays(-3).ToString('yyyy-MM-dd'); $S1End = $today.AddDays(10).ToString('yyyy-MM-dd')
$S2Start = $today.AddDays(11).ToString('yyyy-MM-dd'); $S2End = $today.AddDays(24).ToString('yyyy-MM-dd')

Write-Host "→ Organización: $OrgUrl | Proyecto: $Project"

function Invoke-Az {
  $out = & az @args
  if ($LASTEXITCODE -ne 0) { throw "Falló: az $($args -join ' ')" }
  return $out
}

function New-Sprint([string]$Name, [string]$Start, [string]$End) {
  $id = & az boards iteration project create --org $OrgUrl -p $Project --name $Name `
          --start-date $Start --finish-date $End --query identifier -o tsv 2>$null
  if (-not $id) {
    Write-Host "  (el sprint '$Name' ya existía, lo reutilizo)"
    $id = Invoke-Az boards iteration project list --org $OrgUrl -p $Project --depth 1 `
            --query "children[?name=='$Name'].identifier | [0]" -o tsv
  }
  & az boards iteration team add --org $OrgUrl -p $Project --team $Team --id $id -o none 2>$null
  Write-Host "  ✔ Sprint '$Name' ($Start → $End)"
}

function New-WorkItem([string]$Type, [string]$Title, [string]$Iteration, [string]$Description, [string]$Criteria) {
  $a = @('boards', 'work-item', 'create', '--org', $OrgUrl, '-p', $Project, '--type', $Type,
         '--title', $Title, '--description', $Description, '--query', 'id', '-o', 'tsv')
  if ($Iteration) { $a += @('--iteration', "$Project\$Iteration") }
  if ($Criteria) { $a += @('--fields', "Microsoft.VSTS.Common.AcceptanceCriteria=$Criteria") }
  return (Invoke-Az @a)
}

function Set-Parent($Child, $Parent) { Invoke-Az boards work-item relation add --org $OrgUrl --id $Child --relation-type parent --target-id $Parent -o none | Out-Null }
function Set-State($Id, $State) { Invoke-Az boards work-item update --org $OrgUrl --id $Id --state $State -o none | Out-Null }

Write-Host "→ Creando sprints"
New-Sprint 'Sprint 1' $S1Start $S1End
New-Sprint 'Sprint 2' $S2Start $S2End

Write-Host "→ Creando backlog"
$Epic = New-WorkItem 'Epic' 'Task API MVP' '' 'Primera versión de la API de tareas.'
$F1 = New-WorkItem 'Feature' 'Task management' '' 'Crear, listar y completar tareas.'; Set-Parent $F1 $Epic
$F2 = New-WorkItem 'Feature' 'Task organization' '' 'Fechas y filtros para organizar tareas.'; Set-Parent $F2 $Epic

$S1 = New-WorkItem 'User Story' 'List tasks' 'Sprint 1' 'Como usuario quiero ver todas mis tareas.' 'GET /tasks devuelve la lista completa.'; Set-Parent $S1 $F1
$S2 = New-WorkItem 'User Story' 'Create a task' 'Sprint 1' 'Como usuario quiero crear una tarea con un título.' 'POST /tasks con title crea la tarea; sin title devuelve 400.'; Set-Parent $S2 $F1
$S3 = New-WorkItem 'User Story' 'Mark task as done' 'Sprint 1' 'Como usuario quiero marcar una tarea como terminada.' 'PATCH /tasks/:id/status con status=done la marca como terminada.'; Set-Parent $S3 $F1
$S4 = New-WorkItem 'User Story' 'Add due date to tasks' 'Sprint 1' 'Como usuario quiero ponerle fecha de vencimiento a una tarea.' "createTask acepta un campo opcional dueDate con formato YYYY-MM-DD. Si dueDate no es una fecha válida devuelve el error 'dueDate must be a valid date (YYYY-MM-DD)'. El cambio se hace solo en src/tasks.js."; Set-Parent $S4 $F2
$S5 = New-WorkItem 'User Story' 'Filter tasks by status' 'Sprint 2' 'Como usuario quiero filtrar mis tareas por estado.' 'GET /tasks?status=todo devuelve solo las tareas con ese estado.'; Set-Parent $S5 $F2
$S6 = New-WorkItem 'User Story' 'Delete a task' 'Sprint 2' 'Como usuario quiero borrar una tarea.' 'DELETE /tasks/:id elimina la tarea; si no existe devuelve 404.'; Set-Parent $S6 $F1

$T1 = New-WorkItem 'Task' 'Implement GET /tasks' 'Sprint 1' 'Ruta y función listTasks.' ''; Set-Parent $T1 $S1
$T2 = New-WorkItem 'Task' 'Implement POST /tasks' 'Sprint 1' 'Ruta y función createTask.' ''; Set-Parent $T2 $S2
$T3 = New-WorkItem 'Task' 'Validate title on create' 'Sprint 1' 'Devolver 400 si falta el título.' ''; Set-Parent $T3 $S2
$T4 = New-WorkItem 'Task' 'Implement DELETE /tasks/:id' 'Sprint 2' 'Ruta y función deleteTask.' ''; Set-Parent $T4 $S6

Write-Host "→ Ajustando estados"
Set-State $S1 'Closed'; Set-State $T1 'Closed'
Set-State $S2 'Active'; Set-State $T2 'Closed'; Set-State $T3 'Active'
Set-State $S3 'Active'

Write-Host ""
Write-Host "✅ Listo. Backlog creado:"
Write-Host "   Epic #$Epic  ·  Features #$F1 #$F2"
Write-Host "   Sprint 1: #$S1 List tasks (Closed) · #$S2 Create a task (Active) · #$S3 Mark task as done (Active) · #$S4 Add due date to tasks (New)"
Write-Host "   Sprint 2: #$S5 Filter tasks by status (New) · #$S6 Delete a task (New)"
Write-Host "   Tasks: #$T1 #$T2 #$T3 #$T4"
Write-Host "   Anota el número de 'Add due date to tasks': #$S4 (lo usarás en la Parte 4)."
