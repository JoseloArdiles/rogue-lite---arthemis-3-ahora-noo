# Flujo del Juego — Detalle

Este documento detalla las escenas principales, transiciones y los eventos clave dentro de una partida.

Escenas principales

- `character_selection.tscn` — selección y configuración de personajes.
- `main.tscn` — escena principal que inicializa managers y carga el nivel.
- `level` (generado) — escenas/instancias que componen la arena de juego.
- `boss` — escena de jefe y arena especial.
- `multiplayer_lobby.tscn` — lobby para conexión LAN/partida.
- `party_composition.tscn` — configuración de equipo en multiplayer.

Flujo típico (MVP)

1. Menú principal → `character_selection.tscn`.
2. Selección de personaje → `main.tscn` inicia el generador de niveles.
3. Generador crea layout, coloca spawners y objetos (ítems, props).
4. Spawn de jugador(es) → loop de juego.
	- Entrada del jugador procesa a través de la FSM del personaje.
	- AI y enemigos actualizan su estado.
	- Sistema de combate procesa colisiones y aplica daño.
5. Transiciones de nivel (cuando condiciones de spawn/completado se cumplen).
6. Encuentro con jefe → transición a escena `boss`.
7. Fin de run → `results` / persistencia de progreso y retorno al menú.

Eventos clave

- `run_started` — emite Core al iniciar el generador.
- `player_damaged` — para actualizar HUD y efectos.
- `enemy_spawned` / `enemy_died` — para estadísticas y XP.
- `run_finished` — para pantalla de resultados y guardado.

Notas de integración

- Los managers principales deben ser `autoloads` para acceso global.
- Mantener transiciones de escena limpias: usar `yield` / await para completar animaciones.

Próximos pasos

- Añadir secuencia UML de estados (diagrama de estados del flujo de run).
- Mapear eventos a signals concretos en `referencia/signals.md`.
