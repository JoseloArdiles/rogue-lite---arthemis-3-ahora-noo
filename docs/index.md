 # Documentación - Rogue-lite Arthemis

 Bienvenido a la documentación del proyecto. Aquí encontrarás la descripción arquitectónica, sistemas de juego, generación de niveles, multijugador, IA, UI, enemigos, efectos, decisiones de diseño y referencia técnica.

 Objetivo: Proveer una referencia clara y navegable para desarrolladores y diseñadores que trabajan en el proyecto.

 Alcance: Documentación técnica y de diseño que cubre subsistemas, flujos de juego, ejemplos de uso y referencias de código/escenas.

 Estructura principal

 - Arquitectura: `arquitectura/vision-general.md`, `arquitectura/diagrama-sistemas.md`, `arquitectura/flujo-juego.md`
 - Sistemas: `sistemas/` (combate, personajes, FSM, downed)
 - Generación: `generacion/` (generador de niveles, temas, arenas)
 - Enemigos: `enemigos/` (bases, spawners, jefes)
 - IA: `ia/` (controladores, managers)
 - Multiplayer: `multiplayer/` (sincronización, LAN, party)
 - UI: `ui/` (HUD, menús, barras de vida)
 - Efectos: `efectos/` (daño flotante, hit effects, screen shake)
 - Decisiones: `decisiones/` (patrones y opciones de diseño)
 - Referencia: `referencia/` (autoloads, constantes, mapa de archivos, signals)

 Cómo usar esta documentación

 - Empieza por `arquitectura/vision-general.md` para entender el objetivo y los subsistemas.
 - Sigue con los archivos de `sistemas/` para las mecánicas centrales.
 - Usa `referencia/` para ejemplos de código y constantes del proyecto.

 Contribuir

 - Mantén las páginas cortas y orientadas a acción (qué, por qué, cómo).
 - Cuando añadas diagramas, guarda imágenes en `docs/assets/` y referencia la ruta relativa.
 - Incluye ejemplos mínimos reproducibles (escenas .tscn o fragmentos de GDScript) en `referencia/`.
