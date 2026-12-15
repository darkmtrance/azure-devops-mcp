# Guía del facilitador · Azure DevOps + MCP (90 min)

La guía del participante es [`workshop.md`](workshop.md). Aquí van los tiempos, la preparación y los planes B. **Los tiempos no aparecen en la guía del participante a propósito.**

## Antes de publicar el material

- [x] Repo publicado en <https://github.com/darkmtrance/azure-devops-mcp> (rama `main`). Si lo mueves, actualiza la URL en `workshop.md` (Pasos 0.6 y 1.2).
- [ ] Revisa que el repo no contenga nada de clientes, de Indra ni credenciales.
- [ ] Haz el taller completo tú mismo en una organización limpia la semana anterior. El servidor MCP local cambia seguido y el remoto está en vista previa.

## 48 horas antes

- Envía el **Paso 0** con el enlace a `workshop.md` y pide que cada participante responda con la captura del Checkpoint 0 (`verify-setup` sin ❌).
- Recuerda: **cuenta Microsoft personal**, no la corporativa. Es la causa número 1 de problemas de login.
- Quien no pueda instalar en su equipo corporativo (proxy, permisos) debe saberlo antes: seguirá en pareja.

## Agenda

| Tiempo | Bloque | Checkpoint | Notas |
|---|---|---|---|
| −10 a 0 | Reloj apagado: re-verificación | 0 | Todos ejecutan `verify-setup`. Quien tenga ❌ se empareja ya. |
| 0–5 | Bienvenida y resultado final | — | Muestra en pantalla el Checkpoint 7 terminado (tu PR creado por el agente). Empieza por el final. |
| 5–15 | Parte 1: proyecto, import y seed | 1 | El seed tarda 1–2 minutos. Mientras corre, explica Epic → Feature → Story → Task. |
| 15–25 | Parte 1: work item a mano + "el dolor" | 2 | Cronometra el Paso 1.5 en voz alta. Pregunta cuántos clics hicieron. |
| 25–40 | Parte 2: MCP y primer prompt | 3 | El bloque más frágil (login). Ten el Plan B listo. Explica `-d` con el número de herramientas antes y después. |
| 40–52 | Parte 3: prompts 2 y 3 | 4 | Compara en voz alta la respuesta del agente con la del Checkpoint 2. |
| 52–62 | Parte 4.1: prompt 4 (crear Tasks) | 5 | Insiste en leer el diálogo de confirmación antes de aprobar escrituras. |
| 62–80 | Parte 4.2: prompt 5 (rama → commit → PR) | 6 | Es el momento central. Revisad juntos el diff del PR. |
| 80–86 | Parte 5: prompt 6 (resumen para el daily) | 7 | — |
| 86–90 | Cierre | — | Las 3 ideas, la pregunta para su caso y la tarea de la semana. Menciona los Extras y la Limpieza. |

**Si vas atrasado:** recorta la Parte 5 (el prompt 6 se puede hacer en casa). **Nunca** recortes el prompt 5.

**Si vas adelantado:** Extra B en vivo (el mismo MCP en Claude Code o Cursor) o Extra A.

## Qué esperar en cada checkpoint

- **CP2 / CP4:** `Mark task as done` y `Add due date to tasks`. Si el participante le puso Task a otra historia, su respuesta cambia; vale igual mientras agente y humano coincidan.
- **CP5:** el prompt 3 repetido devuelve solo `Add due date to tasks`.
- **CP6:** el PR modifica solo `src/tasks.js`. Valida en voz alta que `updateStatus` siga existiendo en el diff (`repo_file_write` reemplaza el archivo completo) y que no haya líneas `<</…>>` al final: son marcadores de seguridad del servidor copiados por error. En la prueba E2E pasó, y es un buen ejemplo de por qué se revisa el PR.

## Última prueba de punta a punta

**2026-12-15**, con `@azure-devops/mcp` 2.11.1, Azure CLI 2.94.1 y la extensión `azure-devops` 1.0.12, en Windows 11.

| Qué | Resultado |
|---|---|
| `verify-setup` .sh y .ps1 (PowerShell 7 y 5.1) | ✅ (se corrigió: daba ✅ con una sesión caducada) |
| Crear proyecto Agile + **Import** desde GitHub (interfaz web) | ✅ |
| `seed-backlog` .sh y .ps1 | ✅ 13 work items, jerarquía, estados, Sprint 1 como `current` |
| Herramientas MCP de los prompts 1–6, llamadas directamente (`-a azcli`) | ✅ todos los checkpoints; 26 herramientas con `-d`, 44 sin `-d` |
| El código del PR generado funciona | ✅ tras quitar el marcador `<</…>>` con un segundo commit |
| Agente real: los 6 prompts de la guía con **Claude Code** (sin interfaz) + MCP `ado` | ✅ todos los checkpoints; PR #2 correcto, sin marcadores; unos USD 1,70 en total |
| Copilot en VS Code | ⛔ no probado: el Copilot corporativo tenía el presupuesto agotado (*Usage Blocked*). La carpeta abrió en **Restricted Mode**, que impide arrancar el MCP (ya está en la guía) |
| Login interactivo del MCP en el navegador | ⏳ no probado (se usó `-a azcli`) |

Repite esta prueba antes de cada edición del taller: el servidor cambia seguido.

## Problemas frecuentes y solución rápida

| Síntoma | Causa probable | Acción |
|---|---|---|
| Login MCP con la cuenta corporativa | Sesión de navegador en caché | Ventana privada, o Plan B (PAT). |
| `npx` cuelga o da ETIMEDOUT | Proxy corporativo | Red alternativa (hotspot) o `npm config set proxy`. En el peor caso, en pareja. |
| `az login` sin suscripciones | Cuenta personal sin Azure | `az login --allow-no-subscriptions`. |
| Seed: los sprints no se asignan al equipo | Equipo renombrado | Asignarlos a mano en Team configuration → Iterations. |
| El agente edita archivos locales en el prompt 5 | El modelo eligió herramientas nativas | Repetir la instrucción "solo herramientas de Azure DevOps". Úsalo como lección. |
| Copilot Free alcanza su límite | Cupo mensual | Cambiar de modelo o seguir en pareja. |
| El servidor queda en "Error" tras actualizar | Cambio de versión de `@azure-devops/mcp` | Restart. Si persiste, fijar una versión probada en `mcp.json` (`@azure-devops/mcp@<versión>`). |

## Plan B general

Si la conexión MCP falla para más de un tercio de la sala, pasad todos al **PAT** (sección "Plan B" de `workshop.md`): unos 5 minutos y sin dependencia del navegador. Si el problema es la red, haz tú la Parte 2 en adelante proyectando tu pantalla, y que los participantes repitan los prompts después en casa.

## Recordatorio de seguridad para la sala

- PAT con caducidad de 1 día y scopes mínimos. Revocarlo al terminar.
- `-d` limita lo que el agente puede hacer. En proyectos reales, empezad solo con lectura (`core work work-items`) y añadid `repositories` cuando haga falta.
- Nada de proyectos de clientes en la organización personal.
