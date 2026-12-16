# Skill `ado-board` · consultas al board de Azure DevOps con pocos tokens

Skill de **solo lectura** para que un agente (GitHub Copilot, Claude Code u otro compatible con `SKILL.md`) consulte sprints, User Stories, Tasks y criterios de aceptación de Azure Boards.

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

Justificación completa, con metodología, resultados por consulta y límites: [`docs/skill-vs-mcp.md`](../../docs/skill-vs-mcp.md).

## Requisitos

- Python 3.8 o superior (sin dependencias externas).
- Acceso a la organización, de una de estas dos formas:
  - **Azure CLI** con sesión: `az login --allow-no-subscriptions` (opción por defecto), o
  - **PAT** con el scope *Work Items: Read* en la variable `ADO_PAT`.
- Saber qué **organización** usar (lo que va después de `https://dev.azure.com/`). El script la busca en este orden:
  1. `--org <nombre>`: el agente lo pasa si nombras la organización en tu pregunta.
  2. La variable de entorno `ADO_ORG`.
  3. El valor por defecto de Azure CLI. **Es la opción recomendada**, porque es persistente, sirve para cualquier agente o IDE y no es un secreto:

```bash
az devops configure --defaults organization=https://dev.azure.com/mi-org
```

> Nunca guardes el PAT en un archivo del repo. Defínelo solo en tu sesión, igual que con `scripts/set-pat.*` del taller.

## Instalación

Copia la carpeta `skills/ado-board/` completa (con `scripts/`) al directorio de skills de tu agente. El nombre de la carpeta debe ser `ado-board`, igual que el `name` del `SKILL.md`.

| Agente | Solo para un proyecto | Para todos tus proyectos |
|---|---|---|
| **GitHub Copilot** (VS Code, Visual Studio, JetBrains, Copilot CLI, agente en la nube) | `.github/skills/ado-board/` | `~/.copilot/skills/ado-board/` |
| **Claude Code** | `.claude/skills/ado-board/` | `~/.claude/skills/ado-board/` |
| Otros agentes compatibles con `SKILL.md` | según la documentación del agente | según la documentación del agente |

### GitHub Copilot

Para un proyecto (lo comparte todo el equipo al hacer commit):

```bash
# desde la raíz de tu repo
git clone --depth 1 https://github.com/darkmtrance/azure-devops-mcp.git /tmp/ado-mcp
mkdir -p .github/skills && cp -r /tmp/ado-mcp/skills/ado-board .github/skills/
```

```powershell
# Windows (PowerShell)
git clone --depth 1 https://github.com/darkmtrance/azure-devops-mcp.git $env:TEMP\ado-mcp
New-Item -ItemType Directory -Force .github\skills | Out-Null
Copy-Item -Recurse $env:TEMP\ado-mcp\skills\ado-board .github\skills\
```

Solo para ti, en todos tus proyectos: copia la carpeta a `~/.copilot/skills/ado-board/` (en Windows, `%USERPROFILE%\.copilot\skills\ado-board\`).

Después:

1. Configura la organización una vez: `az devops configure --defaults organization=https://dev.azure.com/mi-org`. Copilot no documenta ninguna forma de pasar variables de entorno a un skill, así que es la opción más simple.
2. Abre el chat de Copilot en modo **Agent** y pregunta por tu board. Copilot carga el skill según su descripción, o puedes invocarlo con `/ado-board`.
3. Copilot pide confirmación antes de ejecutar `python …/ado.py` en la terminal. Apruébalo. No añadas `allowed-tools: shell` al `SKILL.md`: eso aprobaría **cualquier** comando de terminal sin preguntar.

> En el agente en la nube de Copilot (GitHub.com) no hay `az login`: usa un PAT de solo lectura como secreto `ADO_PAT` del entorno del agente, y `ADO_ORG`.

### Con el CLI de skills (`npx skills`)

```bash
npx skills add darkmtrance/azure-devops-mcp --skill ado-board                    # detecta tu agente
npx skills add darkmtrance/azure-devops-mcp --skill ado-board -a github-copilot  # para Copilot
```

Con `-a github-copilot` el CLI lo instala en `.agents/skills/`. La documentación de GitHub dice que Copilot lee esa carpeta, pero la de VS Code solo garantiza `.github/skills/`. Si Copilot no lo detecta, muévelo a `.github/skills/`.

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
| `ERROR: no sé qué organización usar` | `az devops configure --defaults organization=https://dev.azure.com/mi-org`, o nombra la organización en tu pregunta. |
| `ERROR: la sesión de Azure CLI no es válida o caducó` | `az login --allow-no-subscriptions`, o define `ADO_PAT`. |
| `ERROR: HTTP 404 … TF200016` | El nombre del proyecto no existe en esa organización. |
| `ERROR: HTTP 404` en `sprints` | El equipo no se llama `"<Proyecto> Team"`: pásalo con `--team`. |
| `ERROR: Azure DevOps no devolvió JSON` | El PAT es inválido o no tiene acceso a la organización. |
