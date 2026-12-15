#!/usr/bin/env bash
# Precarga el backlog del workshop: 2 sprints, 1 Epic, 2 Features, 6 User Stories y algunas Tasks.
# Uso: ./scripts/seed-backlog.sh <organizacion> <proyecto>
# Ejemplo: ./scripts/seed-backlog.sh mi-org task-api-workshop
set -euo pipefail

ORG_NAME="${1:?Falta el nombre de la organización (ej: mi-org)}"
PROJECT="${2:?Falta el nombre del proyecto (ej: task-api-workshop)}"
ORG="https://dev.azure.com/${ORG_NAME}"
TEAM="${PROJECT} Team"

# Fechas: Sprint 1 es el sprint actual (empezó hace 3 días), Sprint 2 empieza después.
d() { date -u -d "$1" +%F 2>/dev/null || date -u -v"$2" +%F; }   # GNU date o BSD/macOS date
S1_START=$(d "-3 days" "-3d"); S1_END=$(d "+10 days" "+10d")
S2_START=$(d "+11 days" "+11d"); S2_END=$(d "+24 days" "+24d")

echo "→ Organización: $ORG | Proyecto: $PROJECT"

create_sprint() {
  local name="$1" start="$2" end="$3" id
  id=$(az boards iteration project create --org "$ORG" -p "$PROJECT" --name "$name" \
        --start-date "$start" --finish-date "$end" --query identifier -o tsv 2>/dev/null || true)
  if [ -z "$id" ]; then
    echo "  (el sprint '$name' ya existía, lo reutilizo)"
    id=$(az boards iteration project list --org "$ORG" -p "$PROJECT" --depth 1 \
          --query "children[?name=='$name'].identifier | [0]" -o tsv)
  fi
  az boards iteration team add --org "$ORG" -p "$PROJECT" --team "$TEAM" --id "$id" -o none 2>/dev/null || true
  echo "  ✔ Sprint '$name' ($start → $end)"
}

wi() { # wi <tipo> <titulo> <iteracion|""> <descripcion> [campos extra...]
  local type="$1" title="$2" iter="$3" desc="$4"; shift 4
  local args=(--org "$ORG" -p "$PROJECT" --type "$type" --title "$title" --description "$desc" --query id -o tsv)
  [ -n "$iter" ] && args+=(--iteration "${PROJECT}\\${iter}")
  [ $# -gt 0 ] && args+=(--fields "$@")
  az boards work-item create "${args[@]}"
}

parent() { az boards work-item relation add --org "$ORG" --id "$1" --relation-type parent --target-id "$2" -o none; }
state()  { az boards work-item update --org "$ORG" --id "$1" --state "$2" -o none; }

echo "→ Creando sprints"
create_sprint "Sprint 1" "$S1_START" "$S1_END"
create_sprint "Sprint 2" "$S2_START" "$S2_END"

echo "→ Creando backlog"
EPIC=$(wi Epic "Task API MVP" "" "Primera versión de la API de tareas.")
F1=$(wi Feature "Task management" "" "Crear, listar y completar tareas."); parent "$F1" "$EPIC"
F2=$(wi Feature "Task organization" "" "Fechas y filtros para organizar tareas."); parent "$F2" "$EPIC"

S1=$(wi "User Story" "List tasks" "Sprint 1" "Como usuario quiero ver todas mis tareas." \
     "Microsoft.VSTS.Common.AcceptanceCriteria=GET /tasks devuelve la lista completa."); parent "$S1" "$F1"
S2=$(wi "User Story" "Create a task" "Sprint 1" "Como usuario quiero crear una tarea con un título." \
     "Microsoft.VSTS.Common.AcceptanceCriteria=POST /tasks con title crea la tarea; sin title devuelve 400."); parent "$S2" "$F1"
S3=$(wi "User Story" "Mark task as done" "Sprint 1" "Como usuario quiero marcar una tarea como terminada." \
     "Microsoft.VSTS.Common.AcceptanceCriteria=PATCH /tasks/:id/status con status=done la marca como terminada."); parent "$S3" "$F1"
S4=$(wi "User Story" "Add due date to tasks" "Sprint 1" "Como usuario quiero ponerle fecha de vencimiento a una tarea." \
     "Microsoft.VSTS.Common.AcceptanceCriteria=createTask acepta un campo opcional dueDate con formato YYYY-MM-DD. Si dueDate no es una fecha válida devuelve el error 'dueDate must be a valid date (YYYY-MM-DD)'. El cambio se hace solo en src/tasks.js."); parent "$S4" "$F2"
S5=$(wi "User Story" "Filter tasks by status" "Sprint 2" "Como usuario quiero filtrar mis tareas por estado." \
     "Microsoft.VSTS.Common.AcceptanceCriteria=GET /tasks?status=todo devuelve solo las tareas con ese estado."); parent "$S5" "$F2"
S6=$(wi "User Story" "Delete a task" "Sprint 2" "Como usuario quiero borrar una tarea." \
     "Microsoft.VSTS.Common.AcceptanceCriteria=DELETE /tasks/:id elimina la tarea; si no existe devuelve 404."); parent "$S6" "$F1"

T1=$(wi Task "Implement GET /tasks" "Sprint 1" "Ruta y función listTasks."); parent "$T1" "$S1"
T2=$(wi Task "Implement POST /tasks" "Sprint 1" "Ruta y función createTask."); parent "$T2" "$S2"
T3=$(wi Task "Validate title on create" "Sprint 1" "Devolver 400 si falta el título."); parent "$T3" "$S2"
T4=$(wi Task "Implement DELETE /tasks/:id" "Sprint 2" "Ruta y función deleteTask."); parent "$T4" "$S6"

echo "→ Ajustando estados"
state "$S1" Closed; state "$T1" Closed
state "$S2" Active; state "$T2" Closed; state "$T3" Active
state "$S3" Active

echo
echo "✅ Listo. Backlog creado:"
echo "   Epic #$EPIC  ·  Features #$F1 #$F2"
echo "   Sprint 1: #$S1 List tasks (Closed) · #$S2 Create a task (Active) · #$S3 Mark task as done (Active) · #$S4 Add due date to tasks (New)"
echo "   Sprint 2: #$S5 Filter tasks by status (New) · #$S6 Delete a task (New)"
echo "   Tasks: #$T1 #$T2 #$T3 #$T4"
echo "   Anota el número de 'Add due date to tasks': #$S4 (lo usarás en la Parte 4)."
