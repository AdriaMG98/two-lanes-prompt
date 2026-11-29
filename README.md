# two-lanes-prompt — segundo cerebro y repos con revisor, en un prompt

**Castellano** · [English](README.en.md)

## El problema

Cuando trabajas con agentes de IA a diario acabas con dos tipos de cosas en git y las tratas
igual de mal:

- **Notas, memoria, planes e instrucciones de los agentes.** Cambian cada minuto, desde varias
  máquinas y varios agentes. Pasarlas por ramas y PR es burocracia; no versionarlas es perderlas.
- **Código.** Aquí un agente que empuja directo a `main`, o una PR que nadie revisa contra lo que
  pediste, sí sale caro.

Montar las dos cosas bien (sync automático con red de seguridad, fichas de encargo, CI, un
revisor IA en sombra antes de dejarle fusionar) son días de prueba y error.

## La solución

Un prompt que le pegas a tu agente de código (Claude Code, Codex, OpenCode o el que uses) en la
carpeta donde quieras montarlo. El agente **primero te pregunta** (repos, máquinas, plataforma,
CI, arnés) y te propone un plan por fases; no pasa de fase sin tu OK.

| Carril | Qué es | Qué le pide el prompt al agente |
|---|---|---|
| 1 · Contexto | El segundo cerebro: notas, memoria, planes, `AGENTS.md`… | Directo en `main`. Sync cada ~1 min (commit → `pull --rebase` → push) que ante un conflicto no pierde nada y te avisa. Antes de cada commit: sintaxis, escáner de secretos y tope de tamaño. Notas con frontmatter y búsqueda determinista (un MCP sencillo). Los repos de código dentro, pero en `.gitignore`. |
| 2 · Código | Tus repos de verdad | Un worktree por tarea y PR. Ficha en cada PR (Encargo, Bien, Mal, No tocar, Evidencia) exigida por hook y por CI. CI completo. Revisor IA que solo corre con CI verde y devuelve un veredicto en JSON citando criterios. Niveles de riesgo por ruta, dos semanas en sombra y fusión automática solo de lo bajo cuando acierta ≥90 %. Todo lo que actúa hacia fuera, en seco salvo flag. |

La idea de fondo cabe en una línea: el esfuerzo va primero a que el error sea imposible (código,
lint, tests, ejecutar de verdad) y lo último y poco a reglas en prosa; cada corrección que le
hagas a un agente acaba siendo una comprobación automática.

## Contenido

| Fichero | Qué es |
|---|---|
| [`prompt.es.md`](prompt.es.md) | El prompt en castellano. Se pega tal cual: sin cercas de código. |
| [`prompt.en.md`](prompt.en.md) | El mismo prompt en inglés, con la misma estructura. |
| [`demo/demo.sh`](demo/demo.sh) | Se lo pasa a `codex` o `claude` sin permisos de escritura ni tu configuración y enseña su primera respuesta. |
| [`pruebas/comprobar.sh`](pruebas/comprobar.sh) | Comprueba que los dos prompts dicen lo mismo y se pueden pegar sin romperse. |

## Instalación

No hay nada que instalar: es texto.

```bash
git clone https://github.com/AdriaMG98/two-lanes-prompt.git
```

## Uso

1. Abre tu agente en la carpeta que será la raíz (la del repo de contexto).
2. Pega el contenido de `prompt.es.md` (o `prompt.en.md`).
3. Contesta sus preguntas y da el OK fase a fase. Cada fase tiene que acabar con evidencia: un
   conflicto provocado entre dos clones, un secreto falso que el sync frena, una PR de prueba.

Con un agente no interactivo también vale: `codex exec - < prompt.es.md` o
`claude -p "$(cat prompt.es.md)"`.

Tócalo a tu gusto antes de pegarlo: el umbral del 90 %, las dos semanas en sombra o los 20 MB son
puntos de partida, no dogma.

## Demostración

Salida real de `bash demo/demo.sh es codex`, en una carpeta vacía, con `HOME` y
`GIT_CONFIG_GLOBAL` vacíos (el agente no ve ninguna configuración tuya). Fíjate en lo primero que
hace: preguntar y esperar el OK, sin escribir un solo fichero. La respuesta exacta cambia en cada
ejecución.

La demo aísla al agente por su cuenta: no carga tus ajustes, MCP, hooks ni instrucciones globales
(`AGENTS.md`, `CLAUDE.md`), y solo reutiliza tu inicio de sesión. Si el agente falla (por ejemplo,
porque no has iniciado sesión), la demo sale con su código de error y te enseña las últimas líneas
de su registro. Un agente colgado se corta a los 600 s (`DEMO_TIMEOUT=<segundos>` lo cambia).

<details>
<summary>Ver la respuesta completa</summary>

Empezaría por acordar el entorno y elegir un repo piloto. Por ahora solo te dejo las preguntas y el plan. Cada fase termina con evidencia y un punto de parada. **Esperaré tu OK explícito antes de empezar cada fase, incluida la primera.**

## Preguntas

1. **Repos y plataforma.** ¿Qué repos quieres incluir y cuál usarías como piloto? ¿Dónde están alojados —GitHub, GitLab u otra plataforma— y quién puede configurar la protección de `main` y los checks obligatorios? ¿Ya existe el repo de contexto?
2. **Máquinas.** ¿En qué máquinas trabajas y con qué sistema operativo y versión? ¿Desde cuáles quieres escribir en el repo de contexto? ¿En qué ruta quieres alojarlo?
3. **CI.** ¿Qué CI y runners usas? Para el piloto, ¿cuáles son los comandos de lint, tipos, tests y build, y qué checks exige hoy `main`? ¿Recibe PR de forks o de colaboradores externos?
4. **Agentes.** ¿Qué arnés y CLI usas para trabajar, y cuál quieres usar para la revisión no interactiva? ¿Tienes un modelo preferido y credenciales disponibles en CI? Con el nombre y la versión puedo comprobar si el arnés ofrece el hook que necesitamos.
5. **Riesgo y muestra.** ¿Qué rutas del piloto consideras de riesgo alto además de las que ya citas? Para salir de sombra, propongo un mínimo de **20 PR distintas de riesgo bajo**, dos semanas de observación y al menos **90 % de acuerdo** con tu decisión, registrada antes de ver la del agente. ¿Te encaja esa muestra? Propongo dejar `APROBADO_CON_AVISOS` en revisión manual durante el primer despliegue.

## Plan por fases

| Fase | Trabajo | Evidencia para darte el OK siguiente |
|---|---|---|
| **1. Diseñar el piloto** | Inventariar el entorno y fijar, para cada encargo, **Bien**, **Mal**, **No tocar** y evidencia exigida. Definir los permisos, los niveles de riesgo y cómo convertir cada corrección en un guardia, lint, tipo o test. | Diseño del piloto, rutas de riesgo y pruebas de aceptación acordadas. |
| **2. Montar el carril de contexto** | Configurar el sync directo en `main`, aproximadamente cada minuto, con sintaxis, secretos, tamaño y detección de repos anidados **antes del commit**. Si el rebase entra en conflicto, abortarlo, conservar los commits, pausar la sincronización remota y seguir permitiendo commits locales. Dejar un aviso persistente para la siguiente sesión. Añadir búsqueda determinista por MCP y el flujo de borrador, revisión por otro agente y promoción. | Conflicto provocado entre dos clones y recuperación verificada, con un commit local posterior al conflicto. Secreto falso bloqueado antes de entrar en el historial. Prueba del rechazo de un repo anidado sin ignorar, de la búsqueda y de la promoción. README corto con instrucciones para apagar el sync. |
| **3. Montar los guardias de código** | Proteger `main` y establecer un worktree por tarea. Validar en CI la ficha completa, con el encargo en tus palabras, Bien, Mal, No tocar y Evidencia. Añadir el hook de apertura de PR si el arnés lo admite. Hacer obligatorios lint, tipos, tests y build. | PR reales de prueba con ficha válida y sin ficha, incluida una abierta desde la web. Comprobación de que `main` rechaza el push directo y de que una PR con CI rojo queda bloqueada. |
| **4. Activar el revisor en sombra** | Arrancar solo con CI verde para el commit vigente. Ejecutar el agente no interactivo con contexto limpio, ficha, diff y `criterios.md`. Validar el JSON y la tabla criterio → evidencia. Publicar con flag explícito e invalidar el veredicto al llegar un commit nuevo. Medir el acuerdo durante dos semanas y registrar criterios repetidos para proponer su automatización y retirarlos de la prosa cuando el control esté operativo. | PR de prueba con veredicto publicado, invalidación y nueva revisión tras un commit. Informe de acuerdo, tamaño de muestra y discrepancias. README corto con instrucciones para apagar el revisor y la publicación. |
| **5. Habilitar la fusión automática de riesgo bajo** | Activarla con tu OK y solo si se alcanza el umbral acordado. Exigir ficha válida, CI verde, veredicto elegible para el commit vigente y clasificación de todas las rutas. Una ruta sin clasificar exige revisión manual. Comentar, fusionar y desplegar parten en seco y cada acción externa exige su flag explícito. | Fusión real de una PR de prueba de riesgo bajo, comprobación de que un veredicto obsoleto y una ruta de riesgo alto bloquean la fusión automática, y prueba del interruptor de apagado. |
| **6. Evaluar el riesgo medio** | Acordar una muestra y un umbral propios para riesgo medio, medirlos en sombra y activar la fusión automática solo con otro OK. El riesgo alto queda bajo tu control. | Informe de acuerdo para riesgo medio. Si autorizas la activación, prueba real y README actualizado con los controles de apagado. |

Con tus respuestas puedo ajustar el plan al piloto. Con tu OK para la fase 1, empiezo el inventario y el diseño.

</details>

## Probado de verdad

No basta con que el agente conteste bien a la primera. El prompt se ha probado entero en una
máquina limpia: Codex (`codex exec`), en una carpeta vacía con un `HOME` temporal, dentro de un
sandbox que solo le dejaba escribir ahí, con el OK dado de antemano para todas las fases y sin
GitHub ni CI en la nube (remotos `git --bare` locales y CI como script).

| Pieza | Qué se comprobó |
|---|---|
| Sync entre dos clones | Conflicto provocado en el mismo fichero: `main` conservó los commits locales, el siguiente ciclo siguió commiteando y, al resolverlo, el rebase entró limpio. Un cambio remoto que no se solapa se mezcló solo. |
| Red antes del commit | Un secreto falso, un fichero de más de 20 MiB, un `.js` y un `.sh` con errores de sintaxis y un repo anidado sin ignorar se quedaron fuera; el secreto no llegó ni a la base de objetos de git. |
| Notas y MCP | Una sesión real del agente consultó el MCP de búsqueda; un borrador lo promovió una segunda identidad. |
| Ficha de PR | El hook del arnés denegó abrir una PR con la ficha incompleta; el check de CI dio `SIN_ENCARGO`. |
| CI y revisor | El remoto rechazó un push directo a `main`. Una regresión puso el CI en rojo y el revisor no corrió; tras revertirla, el revisor (otro `codex exec` con contexto limpio) dio `APROBADO` para el commit nuevo. La PR de riesgo alto salió `BLOQUEADO`. Comentarios solo en seco. |
| Umbrales | En una copia aislada, 80 % de acierto no encendió la fusión automática y 90 % con la muestra mínima sí. |

Lo que no se pudo probar ahí: las dos semanas reales en sombra y los timers activos (no había
systemd de usuario; las unidades pasaron `systemd-analyze verify` y el sync se lanzó a mano).

La primera prueba, con la versión anterior del prompt, sirvió para corregirlo: ahora pide la red
de seguridad **antes** del commit (no antes del push, cuando el secreto ya está en el historial),
un check de CI para la ficha además del hook (cubre arneses sin hooks y las PR abiertas desde la
web), apuntar tu decisión antes de ver la del revisor, que un commit nuevo invalide el veredicto,
y no da por hecho ni Claude Code, ni GitHub, ni systemd.

## Pruebas

`bash pruebas/comprobar.sh` revisa 58 cosas: que los dos prompts tienen las mismas
secciones, en el mismo orden y con el mismo número de puntos; que ninguno tiene líneas de más de
100 caracteres, tabuladores ni cercas de código (para que se peguen sin romperse); que los dos
piden lo que promete este README (sync con `pull --rebase`, red antes del commit, ficha,
veredictos, niveles, sombra, `--publicar`…); y que los enlaces de los README existen.

## Comprobar la instalación

```bash
cd two-lanes-prompt
bash pruebas/comprobar.sh | tail -1
# RESUMEN: 58/58

bash demo/demo.sh es codex | head -3     # o: bash demo/demo.sh es claude
# (el agente te hace preguntas y propone fases; no escribe nada)
```

¿Prefieres que lo monte tu agente? En [adriamartinez.es](https://adriamartinez.es) hay una guía paso a paso para Claude Code, Codex y otros agentes (próximamente).

## De dónde salen las ideas

- Lauren Tan, «All Code Is Slop (Except Mine)»: https://www.youtube.com/watch?v=O_zcc6Xl12g —
  la prosa es la última capa; cada corrección, una comprobación.
- «How Ramp engineers work with AI agents at every step»: https://www.youtube.com/watch?v=i4odXOmgMLw
  — criterios por equipo que se podan, autonomía según el peor caso, modelos en sombra.
- «How Salesforce uses Claude Code»: https://www.youtube.com/watch?v=4ZsVR-6YOzs — «autonomía
  sin validación es teatro», la tabla criterio → evidencia.

## Licencia

MIT. Ver [LICENSE](LICENSE). Hecho por Adrià Martínez.
