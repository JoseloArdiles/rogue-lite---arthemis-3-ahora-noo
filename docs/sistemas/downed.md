# Estado Downed — Detalle

Propósito

- Definir comportamiento cuando un personaje entra en estado `downed` (incapacitado) y las reglas para revivir, penalizaciones y sincronización en multiplayer.

Responsabilidades

- Detectar condición de downed (HP ≤ 0 o condición específica).
- Gestionar temporizador de downed y opciones (revivir por aliado, muerte definitiva, dejar loot).
- Aplicar penalizaciones temporales (pérdida de recursos, tiempo de espera).
- Sincronización en multiplayer: estado del jugador debe replicarse y eventos permitidos controlarse por el host.

Mapeo a archivos del repo

- `scripts/downed/` (si existe) o `scripts/downed.gd` — lógica del estado.
- `scenes/downed_ui` o uso de HUD para mostrar contador de downed.

Reglas sugeridas (MVP)

- Al entrar en downed:
	- Emitir `player_downed(player_id)`.
	- Desactivar inputs de jugador y habilitar interacción de revivir por aliados.
	- Mostrar contador `revive_time` (ej. 10s).
- Si un aliado usa la acción `revive` dentro del tiempo:
	- Consumir recurso (p. ej. item de cura o stamina) si aplica.
	- Restaurar jugador a `revived` con HP reducido y temporales de invulnerabilidad.
- Si el tiempo expira o se recibe daño letal adicional:
	- Emitir `player_dead` y procesar fin de run / respawn según reglas.

Consideraciones multijugador

- El host (server) debe validar acciones de revive para evitar cheatos.
- Solo el host aplica la transición `downed -> dead` y notifica a los clientes.
- Mostrar feedback a todos los clientes sobre el estado del jugador (p. ej. icono sobre el personaje).

Ejemplo mínimo (pseudocódigo)

```
func enter_downed():
		emit_signal("player_downed", self)
		set_process_input(false)
		start_timer(revive_time)

func on_revive_attempt(by_player):
		if can_revive(by_player):
				restore_player(min_hp)
				emit_signal("player_revived", self, by_player)

func on_revive_timeout():
		emit_signal("player_dead", self)
		process_death()
```

Tests de aceptación

- Estado downed se replica correctamente en una sesión LAN.
- Aliado puede revivir dentro del tiempo; HP y efectos aplican.
- Muerte definitiva notifica pantalla de resultados y afecta persistencia correctamente.

Próximos pasos

- Revisar implementaciones existentes en `scripts/` para enlazar funciones concretas.
- Añadir escenarios de edge-cases (p. ej. revive interrumpido, daño en tiempo de revive).
