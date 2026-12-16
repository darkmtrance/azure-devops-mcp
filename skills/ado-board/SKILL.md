---
name: ado-board
description: "Consulta (solo lectura) el board de Azure DevOps: sprints, User Stories, Tasks, estados, asignados y criterios de aceptación. Úsalo cuando pregunten por historias de usuario, tareas, sprints o el estado del board de un proyecto de Azure DevOps."
---

# ado-board

Ejecuta el script `scripts/ado.py` de **este skill** (ruta relativa al directorio de este `SKILL.md`) con Python 3, usando la ruta completa y `/` como separador:

```
python <directorio-del-skill>/scripts/ado.py [--org <organización>] <comando> --project "<Proyecto>"
```

La salida es compacta (TSV); no hace falta leer el script.

| Comando | Devuelve |
|---|---|
| `sprints --project P [--team T]` | sprints del equipo: nombre, inicio, fin, `current`/`past`/`future` |
| `stories --project P [--sprint "Sprint 1"] [--state Active]` | `id  estado  tasks(cerradas/total)  asignado  título` |
| `story ID [ID…] --project P` | estado, sprint, asignado, padre, descripción, criterios de aceptación y Tasks hijas |
| `wiql "SELECT [System.Id] FROM WorkItems WHERE …" --project P` | `id  tipo  estado  título` (máx. 200) |

Reglas:
- **Organización:** si el usuario la nombra, pásala con `--org` (va antes del comando). Si no, el script usa `ADO_ORG` o el valor por defecto de `az devops configure`. Si responde `ERROR: no sé qué organización usar`, pregúntale al usuario el nombre y repite con `--org`.
- Empieza por `stories` (o `sprints` si no sabes cuál es el sprint actual). Pide `story` solo para las historias cuyo detalle necesites; acepta varios IDs en una llamada.
- `--team` es opcional: por defecto se usa `"<Proyecto> Team"`.
- Responde solo con datos de la salida. Si el script imprime `ERROR:`, muéstralo y explica la causa probable (sesión, organización o proyecto).
- Es de solo lectura: para crear o modificar work items usa otra herramienta (por ejemplo, el servidor MCP de Azure DevOps).
