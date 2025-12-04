
# Visión General

Este documento ofrece una visión de alto nivel del juego: objetivos, público, alcance y los subsistemas principales. Es un punto de entrada para entender la dirección técnica y de diseño.

Objetivo

- Definir el propósito del juego: un rogue-lite con progresión entre partidas, énfasis en combate táctico y generación procedural de niveles.
- Aclarar límites técnicos y alcance de la primera versión (MVP).

Público objetivo de la documentación

- Desarrolladores que implementan sistemas y AI.
- Diseñadores que crean niveles, enemigos y equilibrio.
- Colaboradores nuevos que necesitan entender la arquitectura general.

Subsistemas principales (resumen)

- Core: `main.gd`, gestor de escenas y flujo de juego.
- Motor de niveles: generador procedural (configurable por `level_generator_config.tres`).
- Combat System: entrada, detección de colisiones, cálculo de daño, estados (FSM).
- Enemigos y Spawners: definición de enemigos, patrones y control de aparición.
- IA: controllers y party manager para comportamientos compañeros/enemigos.
- Multiplayer: sincronización, lobby y sincronía de estado (LAN y online).
- UI: HUD, menús y comunicación entre sistemas mediante signals.
- Efectos: VFX y feedback (hit effects, screen shake, floating damage).

Flujo general (resumen)

1. Inicio de partida → configuración del generador de niveles.
2. Spawn de jugadores y enemigos según reglas de spawn.
3. Loop de juego: entrada del jugador, actualización de AI, detección de colisiones, resolución de combate.
4. Muerte/Downed → manejo de caída y respawn/fin de run.
5. Fin de run → resumen, persistencia de progreso y regreso al menú.

Diagramas y recursos

- Se sugiere añadir un diagrama de sistemas en `arquitectura/diagrama-sistemas.md` o una imagen en `docs/assets/arquitectura/vision_overview.png`.

Próximos pasos para esta sección

- Añadir diagrama de alto nivel.
- Linkear con `arquitectura/diagrama-sistemas.md` y `arquitectura/flujo-juego.md`.
- Expandir descripciones técnicas con ejemplos y rutas a archivos relevantes.
