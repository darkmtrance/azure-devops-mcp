# task-api · Workshop Azure DevOps + MCP

Repo base del workshop **"Tu Azure DevOps, consultado por un agente"**.

- 📘 Guía del participante: [`workshop.md`](workshop.md)
- 🎤 Guía del facilitador: [`FACILITATOR.md`](FACILITATOR.md)

## Contenido

| Ruta | Para qué |
|---|---|
| `src/` | API de tareas mínima (Node/Express) que el agente modifica en el taller |
| `.vscode/mcp.json` | Configuración del servidor MCP oficial de Azure DevOps para VS Code |
| `scripts/verify-setup.*` | Verifica los requisitos del Paso 0 |
| `scripts/seed-backlog.*` | Precarga sprints, Epic, Features, User Stories y Tasks con `az boards` |
| `scripts/set-pat.*` | Plan B de autenticación: carga un PAT solo en la sesión de terminal |
| [`skills/ado-board/`](skills/ado-board/README.md) | Skill de solo lectura para consultar el board con menos tokens que el MCP |

## Arrancar la API

```bash
npm install
npm start   # http://localhost:3000/tasks
```
