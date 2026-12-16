# Por qué usar un skill y no el servidor MCP para consultar Azure Boards

> **Decisión:** para que un agente de IA **consulte** el board de Azure DevOps (sprints, historias de usuario, tareas, estados y criterios de aceptación) usamos el skill [`ado-board`](../skills/ado-board/README.md): un `SKILL.md` más un script en Python que llama a la API REST. El [servidor MCP oficial](https://github.com/microsoft/azure-devops-mcp) queda para **escribir** (crear work items, ramas y PRs).
>
> **Motivo principal:** con las mismas consultas y el mismo agente, el skill costó **un 32 % menos** en promedio (un 55 % menos con la caché caliente) y su herramienta devolvió **unas 10 veces menos texto** al contexto del modelo.

Fecha de la medición: 2026-12-16 · `@azure-devops/mcp` 2.11.1 · Claude Code 2.1.337 · Azure CLI 2.94.1 · Windows 11.

---

## 1. Contexto y objetivo

El objetivo es que un agente (GitHub Copilot, Claude Code u otro) responda preguntas sobre el board en lenguaje natural:

- ¿Qué historias hay en el sprint y en qué estado están?
- ¿Qué historias no tienen tareas?
- ¿Cuáles son los criterios de aceptación de la historia X?

Son consultas de **solo lectura**, frecuentes y repetitivas. En este escenario el costo en tokens importa: cada consulta se paga, y lo que entra al contexto también ocupa el espacio que el modelo necesita para razonar.

Hay dos formas de dar al agente acceso al board:

| | Servidor MCP oficial | Skill `ado-board` |
|---|---|---|
| Qué es | Un proceso (`npx @azure-devops/mcp`) que expone herramientas tipadas (`wit_query`, `wit_work_item`…) | Un `SKILL.md` con instrucciones y un script (`ado.py`) que el agente ejecuta en la terminal |
| Qué ve el agente | Las definiciones de las herramientas y el **JSON completo** de la API | Una tabla de comandos y una **salida TSV compacta** |
| Quién lo mantiene | Microsoft | Nosotros (unas 190 líneas de Python, sin dependencias) |

## 2. Metodología

- **Mismo agente y mismo modelo:** Claude Code sin interfaz (`claude -p`).
- **Mismo board:** el backlog del taller (2 sprints, 1 Epic, 2 Features, 6 historias y 4 tareas), creado con `scripts/seed-backlog.*`.
- **Tres consultas** ([`benchmark/prompts.txt`](benchmark/prompts.txt)):
  1. Historias del Sprint 1 y su estado.
  2. Historias del Sprint 1 sin tareas hijas (requiere relaciones padre-hijo).
  3. Descripción y criterios de aceptación de una historia.
- **Dos configuraciones aisladas:**
  - **MCP:** solo el servidor `ado` con `-d core work work-items` (los grupos de herramientas mínimos para el board) y permiso solo para `mcp__ado`.
  - **Skill:** sin MCP, con el skill instalado y permiso solo para `Skill` y `Bash(python:*)`.
- **Dos ejecuciones** por consulta y configuración (12 en total). La primera suele escribir la caché del prompt y la segunda la reutiliza.
- **Métricas** (de `--output-format stream-json`):
  - Costo en USD.
  - Tokens de contexto procesados (entrada + escritura de caché + lectura de caché).
  - Tokens de salida.
  - Turnos.
  - **Caracteres devueltos por las herramientas**, que es lo que entra al contexto.
- **Validación:** las 12 respuestas fueron correctas. Ambas configuraciones identificaron las mismas historias y los mismos criterios.

Datos crudos: [`benchmark/results.jsonl`](benchmark/results.jsonl). Para reproducirlo, ver la sección 8.

## 3. Resultados

### 3.1 Promedio general (6 ejecuciones por configuración)

| Métrica | MCP | Skill | Diferencia |
|---|---:|---:|---:|
| Costo por consulta | USD 0,138 | USD 0,094 | **−32 %** |
| Costo con la caché caliente (2.ª ejecución) | USD 0,075 | USD 0,034 | **−55 %** |
| Tokens de contexto procesados | 152.023 | 104.973 | −31 % |
| Tokens de salida | 909 | 541 | −40 % |
| Turnos | 4,8 | 4,3 | −0,5 |
| Caracteres devueltos por las herramientas | 4.208 | 400 | **unas 10 veces menos** |

### 3.2 Por consulta

| Consulta | Config. | Costo (USD) | Contexto (tokens) | Salida (tokens) | Turnos | Caracteres devueltos |
|---|---|---:|---:|---:|---:|---:|
| 1 · Historias del sprint | MCP | 0,145 | 169.150 | 796 | 5,0 | 3.417 |
| | Skill | 0,097 | 94.259 | 606 | 4,0 | 251 |
| 2 · Historias sin tareas | MCP | 0,152 | 153.772 | 1.246 | 5,5 | 6.696 |
| | Skill | 0,087 | 94.185 | 385 | 4,0 | 251 |
| 3 · Detalle de una historia | MCP | 0,117 | 133.146 | 686 | 4,0 | 2.510 |
| | Skill | 0,098 | 126.476 | 633 | 5,0 | 698 |

La consulta 2 es la que más separa a las dos opciones. Con el MCP, el agente necesitó varias consultas WIQL y una lectura de work items, y recibió unos 6.700 caracteres de JSON. El skill la resuelve con un solo comando (`stories --sprint`), que ya trae el conteo de tareas por historia.

### 3.3 Costo fijo de las definiciones de herramientas

Además del costo por consulta, el MCP envía al modelo la definición de cada herramienta (nombre, descripción y esquema JSON):

| Configuración del MCP | Herramientas | Tamaño de las definiciones |
|---|---:|---:|
| `-d core work work-items` | 15 | 26.491 caracteres, unos **7.600 tokens** |
| `-d core work work-items repositories` | 26 | 46.913 caracteres, unos 13.400 tokens |
| Sin `-d` (todas) | 44 | 76.706 caracteres, unos 21.900 tokens |
| **Skill `ado-board`** | — | unos **70 tokens** fijos (la descripción) y unos 500 cuando se usa (`SKILL.md`) |

Claude Code carga las herramientas MCP bajo demanda (por eso aparece `ToolSearch` en sus llamadas), así que en esta medición ese costo fijo casi no apareció. **Un agente que envía todas las definiciones en cada turno paga esos miles de tokens siempre**, incluso cuando no consulta el board. El skill solo ocupa su descripción hasta que se usa.

## 4. Por qué el skill gasta menos

1. **La salida está pensada para el modelo, no para un programa.** La API devuelve URLs, revisiones, la definición de columnas de la consulta y objetos anidados, y el MCP lo pasa todo. El script devuelve solo lo que responde la pregunta:

   ```text
   # MCP (fragmento de 1 de las 2 respuestas de la consulta 1: 1.883 caracteres)
   { "queryType": 1, "queryResultType": 1, "asOf": "…",
     "columns": [ { "referenceName": "System.Id", "name": "ID",
                    "url": "https://dev.azure.com/…/_apis/wit/fields/System.Id" }, …

   # Skill (respuesta completa de la consulta 1: 225 caracteres; nombre anonimizado)
   id  estado  tasks  asignado     título
   53  Closed  1/1    -            List tasks
   54  Active  1/2    Ana Pérez    Create a task
   55  Active  0/0    Ana Pérez    Mark task as done
   56  New     0/0    -            Add due date to tasks
   ```

2. **La lógica vive en el script, no en el razonamiento del modelo.** Saber qué historias no tienen tareas exige cruzar historias con sus relaciones. Con el MCP el agente lo resuelve en varios pasos (WIQL, lectura de work items, recuento), y cada paso es un turno que vuelve a procesar todo el contexto. El script lo hace en una llamada y entrega el conteo hecho.

3. **Menos turnos por la misma respuesta.** En esta medición cada turno procesó entre 25.000 y 35.000 tokens de contexto base del agente. Ahorrar un turno pesa más que acortar una respuesta.

4. **El costo fijo es mínimo.** Una descripción de unos 250 caracteres frente a miles de tokens de esquemas.

## 5. Qué se gana y qué se pierde con el skill

| Aspecto | Servidor MCP | Skill `ado-board` |
|---|---|---|
| Tokens por consulta | Más (JSON completo) | **Menos** (TSV, lógica en el script) |
| Costo fijo de definiciones | 7.600 a 21.900 tokens, según el agente | Unos 70 tokens |
| Escritura (crear tareas, PRs, enlaces) | **Sí** | No, es de solo lectura por diseño |
| Mantenimiento | **Microsoft** | Nosotros (autenticación, cambios de la API) |
| Protección contra *prompt injection* | **Marca los datos como `UNTRUSTED`** | Devuelve texto plano; el agente debe tratarlo como datos |
| Permisos necesarios | Solo sus herramientas | Ejecutar `python` en la terminal (hay que aprobarlo o permitir solo ese comando) |
| Portabilidad | Cualquier IDE con soporte MCP | Agentes compatibles con `SKILL.md` (GitHub Copilot, Claude Code y otros) más Python 3 |
| Autenticación | Interactiva, Azure CLI o PAT | Azure CLI o PAT |
| Predictibilidad | El agente decide cómo combinar herramientas | Comandos fijos con salida estable |

## 6. Variantes consideradas

| Opción | Tokens | Valoración |
|---|---|---|
| **Skill con script en Python y API REST** (elegida) | Los más bajos medidos | Una llamada trae hasta 200 work items con sus relaciones. Funciona igual en Windows, macOS y Linux. |
| Skill con script en bash que llama a `az` | Casi iguales, porque el agente ve lo mismo | Más lento: cada `az` tardó unos 1,5 s, frente a unos 0,6 s por llamada REST. Necesita una llamada por work item para leer relaciones, y bash en Windows. |
| `SKILL.md` con comandos `az` que el agente arma cada vez | Más que el MCP (no medido) | Más turnos, errores de comillas en JMESPath y rutas `Proyecto\Sprint` (los vimos en las pruebas), y una llamada por historia. |
| Servidor MCP oficial | Los más altos medidos | Lo mejor para escribir y para no mantener código. |

## 7. Recomendación

- **Para consultar el board, usar el skill `ado-board`.** Es más barato, más predecible y su salida es más fácil de revisar.
- **Para escribir, usar el MCP** con el filtro `-d` mínimo necesario (por ejemplo, `-d core work-items repositories`).
- **Si se necesitan ambas cosas, combinarlos.** El agente puede usar el skill para leer y el MCP para escribir. El costo fijo del MCP solo vale la pena cuando realmente se escribe.
- **Revisar la decisión** cuando cambie el MCP (el servidor remoto de Microsoft, en vista previa, podría cambiar el formato de las respuestas) o cuando el agente que se use cargue las herramientas de otra forma.

## 8. Cómo reproducir la medición

Requisitos:
- Claude Code, Node 20 o superior, Python 3 y Azure CLI con `az login`.
- Un proyecto `task-api-workshop` con el backlog del taller (Pasos 1.1 y 1.3 de [`workshop.md`](../workshop.md)).

```bash
./docs/benchmark/run.sh <tu-organizacion> 2      # unos USD 3 con 2 ejecuciones
python docs/benchmark/summarize.py docs/benchmark/results.jsonl
```

El script crea un directorio temporal con las dos configuraciones aisladas, ejecuta cada consulta con `claude -p` y guarda una línea JSON por ejecución en `docs/benchmark/results.jsonl`.

## 9. Límites de la medición

- **Muestra pequeña:** 2 ejecuciones por consulta y un board de 13 work items. Con boards grandes, se espera que la ventaja del skill **crezca**, porque el JSON del MCP crece con cada work item y la salida del script crece una línea por historia. Esto no se midió.
- **Un solo agente:** Claude Code. No se pudo medir GitHub Copilot (cupo agotado al momento de la prueba). En agentes que envían todas las definiciones MCP en cada turno, se espera una diferencia mayor por el costo fijo de la sección 3.3.
- **Valores absolutos:** incluyen el contexto base del agente (instrucciones del sistema y skills instalados), que es igual en ambas configuraciones. Lo comparable son las **diferencias**, no los totales.
- **Versión del skill:** la medición usó la primera versión de `ado-board`. La versión publicada tiene el mismo script de consultas y la misma salida, más la opción `--org`, mejores mensajes de error y un `SKILL.md` más largo (unos 500 tokens al usarse, antes unos 300).
- **Tokens de las definiciones:** se estimaron a partir de caracteres (unos 3,5 caracteres por token).
