 # Diagrama de Sistemas — Detalle

 Este documento acompaña el diagrama visual del sistema y explica las responsabilidades de cada subsistema, interfaces y dependencias.

 Resumen de componentes

 - Core / Flow
	 - `main.gd`: gestor del flujo de juego y cambio de escenas.
	 - `HUDManager` y otros managers globales (autoloads) para estados persistentes.

 - Generador de niveles
	 - Usa `level_generator_config.tres` para parámetros de generación.
	 - Responsabilidades: composición de salas/tiles, spawners y temas de terreno.

 - Sistema de Combate
	 - Input → FSM del personaje → detección de colisiones → resolución de daño.
	 - Componentes: `character.gd`, `combat/*`, `projectiles/`.

 - Enemigos / AI
	 - Controllers por clase (`ia/`) y `party_manager` para aliados.
	 - Spawners gestionan oleadas y reglas de aparición.

 - Multiplayer
	 - Lobby y sincronización de estado (scenes and object state sync).
	 - Manager de red en `multiplayer/` con rutas para LAN y pot. online.

 - UI y Efectos
	 - HUD, menús y efectos (vfx, screen shake, floating damage).
	 - Comunicación mediante `signals` definidos en `referencia/signals.md`.

 Interfaces y contractos

 - Signals: lista corta de signals importantes (ej. `player_damaged`, `run_finished`).
 - Config files: `*.tres` para ajustar parámetros sin cambiar código.

 Lugar recomendado para el diagrama

 - Añadir archivo `docs/assets/arquitectura/diagrama_sistemas.png` y referenciarlo desde este documento.

 Ejemplo de diagrama ASCII (temporal)

 Player --input--> Core --spawns/levels--> LevelGenerator
 Core --events--> HUD
 Enemies --ai--> AIController --signals--> Core

 Próximos pasos

 - Crear el diagrama visual (SVG preferible) y exportarlo a `docs/assets/arquitectura/`.
 - Añadir notas de integración para cada manager y rutas a archivos de la repo.
