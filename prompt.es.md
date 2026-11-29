Quiero montar un sistema de trabajo con agentes de IA con DOS CARRILES. Antes de escribir nada,
hazme las preguntas que necesites (qué repos tengo, en qué máquinas y sistema operativo, si uso
GitHub u otra plataforma, qué CI, qué arnés de agente uso) y propónme un plan por fases. No empieces
la fase siguiente sin mi OK.

## Idea de fondo
- El esfuerzo va, por orden: 1) código y arquitectura que impidan el error, 2) lint, tipos y tests,
  3) verificar ejecutando de verdad, 4) y lo último y poco: reglas en prosa (AGENTS.md, skills).
- Cada corrección que le haga a un agente debe acabar siendo una comprobación automática.
- "Autonomía sin validación es teatro": todo encargo dice qué es BIEN, qué es MAL y qué NO TOCAR.
- Libertad según el peor caso: lo inocuo se fusiona solo, lo peligroso lo apruebo yo.

## Carril 1 — Repo de CONTEXTO (el segundo cerebro)
Un repo git con notas, memoria, planes y los ficheros de instrucciones de los agentes.
- Se trabaja DIRECTO en main. Sin ramas, sin PR, sin CI pesado.
- Un sync automático (timer de systemd, cron o launchd; cada ~1 min) hace: commit de lo cambiado
  → pull --rebase → push. Si hay un conflicto que no se mezcla solo, NO pierde nada: deja el
  rebase sin aplicar, sigue commiteando en local y me avisa al abrir la próxima sesión.
- Red mínima ANTES del commit automático (no solo antes del push, o el secreto ya queda en el
  historial): comprobación de sintaxis de los scripts que cambian (bash -n, node --check…),
  escáner de secretos (si un fichero parece una clave, no se commitea y avisa) y tope de tamaño
  (p. ej. 20 MB; lo grande va a otro almacenamiento).
- Notas en Markdown con frontmatter (name, description, type). Una búsqueda determinista en código
  (un MCP sencillo: grep + ranking por frontmatter) para que los agentes PREGUNTEN en vez de leerse
  índices enteros. Lo nuevo que aprenden entra como borrador y otro agente lo revisa y lo promueve.
- Los repos de código viven DENTRO de esta carpeta pero están en el .gitignore del repo de contexto:
  así los agentes ven todo desde un sitio, pero cada repo tiene su propio git. El sync se niega a
  commitear un repo anidado que no esté ignorado.

## Carril 2 — Repos de CÓDIGO
- Nunca directo a main: rama (un git worktree por tarea) → PR (o merge request). main protegida
  en la plataforma, no solo por costumbre.
- Toda PR lleva en el cuerpo una FICHA: Encargo (mis palabras), Bien, Mal, No tocar, Evidencia
  (capturas, salida de tests). Dos frenos: un hook del arnés que deniega abrir la PR si falta la
  ficha (si tu arnés no tiene hooks, sáltalo) y un check de CI que falla si falta, que cubre
  también las PR abiertas desde la web.
- CI en cada PR: lint, tipos, tests, build. Si sale rojo, ni se revisa.
- Revisor IA que SOLO corre con CI verde: un agente en modo no interactivo (`claude -p`,
  `codex exec` o el que uses), con el mejor modelo y contexto limpio. Lee la ficha, el diff y un
  fichero corto `criterios.md` del repo. Devuelve JSON: APROBADO / APROBADO_CON_AVISOS /
  BLOQUEADO (tiene que citar qué criterio incumple) / SIN_ENCARGO, con una tabla
  criterio → evidencia. Comenta el veredicto en la PR. Un commit nuevo invalida el veredicto
  anterior y se vuelve a revisar.
- Niveles de riesgo por ruta (`niveles.json` con globs bajo/medio/alto). Lo alto (auth, pagos,
  despliegue, el propio revisor, los guardias) siempre lo fusiono yo.
- Fases: primero EN SOMBRA (comenta pero no fusiona) dos semanas, midiendo cuánto coincide con lo
  que yo habría hecho; apunto mi decisión ANTES de ver la del revisor. Con ≥90 % en riesgo bajo y
  una muestra mínima que acordemos, se enciende la fusión automática de lo bajo; luego medio.
- Si el revisor señala lo mismo dos veces, propone convertirlo en lint/test y ese criterio sale de
  `criterios.md` (poda). El objetivo es que cada vez quede menos que revisar en prosa.
- Toda herramienta que actúe hacia fuera (comentar, fusionar, desplegar) es en seco por defecto y
  solo actúa con un flag explícito (p. ej. `--publicar`).

## Reglas para ti mientras lo montas
- Secretos nunca en git (.env fuera del repo).
- Prueba cada pieza con un caso real (una PR de prueba, un conflicto provocado entre dos clones,
  un secreto falso que el sync debe frenar) y enséñame la evidencia.
- Al acabar, déjame un README corto de cada carril y cómo se apaga cada automatismo.
