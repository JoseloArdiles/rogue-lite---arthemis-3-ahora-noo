extends Node

## Singleton para gestionar el estado global del juego
## Debe ser agregado como Autoload con el nombre "GameState"

enum GameMode {
	NONE,
	SOLO_PLAYER,
	MULTIPLAYER
}

# Estado actual del juego
var current_mode: GameMode = GameMode.NONE

# Para debugging
var mode_history: Array[String] = []

func _ready() -> void:
	print("GameState Manager initialized")

## Establecer modo de juego
func set_mode(mode: GameMode) -> void:
	var old_mode = current_mode
	current_mode = mode
	
	# Registrar en historial
	var mode_name = _get_mode_name(mode)
	mode_history.append("Changed from %s to %s" % [_get_mode_name(old_mode), mode_name])
	
	print("═══════════════════════════════════════")
	print("GameState: Mode changed")
	print("  From: ", _get_mode_name(old_mode))
	print("  To: ", mode_name)
	print("═══════════════════════════════════════")

## Obtener modo actual
func get_mode() -> GameMode:
	return current_mode

## Verificar si estamos en modo solo
func is_solo_mode() -> bool:
	return current_mode == GameMode.SOLO_PLAYER

## Verificar si estamos en modo multiplayer
func is_multiplayer_mode() -> bool:
	return current_mode == GameMode.MULTIPLAYER

## Resetear estado (útil al volver al menú principal)
func reset() -> void:
	print("GameState: Resetting to NONE")
	current_mode = GameMode.NONE
	
	# Limpiar conexión multiplayer si existe
	if multiplayer.multiplayer_peer:
		print("  → Closing multiplayer peer")
		multiplayer.multiplayer_peer.close()

## Helper para obtener nombre del modo
func _get_mode_name(mode: GameMode) -> String:
	match mode:
		GameMode.NONE:
			return "NONE"
		GameMode.SOLO_PLAYER:
			return "SOLO_PLAYER"
		GameMode.MULTIPLAYER:
			return "MULTIPLAYER"
		_:
			return "UNKNOWN"

## Debug: Mostrar historial
func print_history() -> void:
	print("═══════════════════════════════════════")
	print("GameState History:")
	for entry in mode_history:
		print("  ", entry)
	print("═══════════════════════════════════════")
