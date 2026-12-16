# Skill `ado-board` · consultas al board de Azure DevOps con pocos tokens

Skill de **solo lectura** para que un agente (Claude Code, Copilot, Cursor u otro compatible con `SKILL.md`) consulte sprints, User Stories, Tasks y criterios de aceptación de Azure Boards.

Es una alternativa al servidor MCP para **consultar**: un script en Python llama a la API REST y devuelve tablas TSV compactas, en vez del JSON completo de la API.

## Por qué existe: medición frente al MCP

Mismas 3 consultas al board, mismo agente (Claude Code sin interfaz), 2 ejecuciones por consulta (2026-12-16):

| Promedio por consulta | MCP oficial (`-d core work work-items`) | Skill `ado-board` |
|---|---|---|
| Costo | USD 0,138 | USD 0,094 (−32 %) |
| Costo con la caché caliente | USD 0,075 | USD 0,034 (−55 %) |
| Caracteres devueltos por la herramienta | 4.208 | 400 (unas 10 veces menos) |
| Definiciones de herramientas | unos 7.600 tokens (15 herramientas) si el IDE no las carga bajo demanda | unos 50 tokens fijos (la descripción) y unos 350 al usarlo |

Para **escribir** (crear Tasks, ramas, PRs) sigue usando el MCP: este skill no escribe.

## Requisitos

- Python 3.8 o superior (sin dependencias externas).
- Acceso a la organización, de una de estas dos formas:
  - **Azure CLI** con sesión: `az login --allow-no-subscriptions` (opción por defecto), o
  - **PAT** con el scope *Work Items: Read* en la variable `ADO_PAT`.
- La variable **`ADO_ORG`** con el nombre de la organización (lo que va después de `https://dev.azure.com/`).

```powershell
# Windows (PowerShell), para la sesión actual
$env:ADO_ORG = "mi-org"
```

```bash
# macOS / Linux / Git Bash
export ADO_ORG=mi-org
```

> Nunca guardes el PAT en un archivo del repo. Defínelo solo en tu sesión, igual que con `scripts/set-pat.*` del taller.

## Instalación

Copia la carpeta `skills/ado-board/` completa (con `scripts/`) al directorio de skills de tu agente.

| Agente | Solo para un proyecto | Para todos tus proyectos |
|---|---|---|
| Claude Code | `.claude/skills/ado-board/` | `~/.claude/skills/ado-board/` |
| Otros agentes compatibles con `SKILL.md` | según la documentación del agente | según la documentación del agente |

Con el CLI de skills (`npx skills`), desde este repo:

```bash
npx skills add darkmtrance/azure-devops-mcp --skill ado-board
```

### Permisos en Claude Code

El agente ejecuta `python …/ado.py`. Para que no pida confirmación cada vez, permite solo ese comando en `.claude/settings.json`:

```json
{
  "permissions": {
    "allow": ["Bash(python:*)", "PowerShell(python *)"]
  }
}
```

## Uso

Pregunta en lenguaje natural, nombrando el proyecto:

```text
En el proyecto task-api-workshop, ¿qué User Stories del Sprint 1 no tienen ninguna Task hija?
```

El agente carga el skill y ejecuta, por ejemplo:

```text
$ python .claude/skills/ado-board/scripts/ado.py stories --project task-api-workshop --sprint "Sprint 1"
id      estado  tasks   asignado        título
66      Closed  1/1     -               List tasks
67      Active  1/2     Ana Pérez       Create a task
68      Active  0/0     Ana Pérez       Mark task as done
69      New     0/0     -               Add due date to tasks
```

También puedes usar el script directamente:

| Comando | Devuelve |
|---|---|
| `sprints --project P [--team T]` | sprints del equipo con fechas y `current`/`past`/`future` |
| `stories --project P [--sprint S] [--state E]` | historias con el conteo de Tasks cerradas/total |
| `story ID [ID…] --project P` | detalle: descripción, criterios, padre e hijos |
| `wiql "SELECT …" --project P` | cualquier consulta WIQL (máx. 200 resultados) |

## Errores frecuentes

| Mensaje | Qué hacer |
|---|---|
| `ERROR: falta la variable ADO_ORG` | Define `ADO_ORG` en la terminal desde la que abres el agente. |
| `ERROR: la sesión de Azure CLI no es válida o caducó` | `az login --allow-no-subscriptions`, o define `ADO_PAT`. |
| `ERROR: HTTP 404 … TF200016` | El nombre del proyecto no existe en esa organización. |
| `ERROR: HTTP 404` en `sprints` | El equipo no se llama `"<Proyecto> Team"`: pásalo con `--team`. |
| `ERROR: Azure DevOps no devolvió JSON` | El PAT es inválido o no tiene acceso a la organización. |
