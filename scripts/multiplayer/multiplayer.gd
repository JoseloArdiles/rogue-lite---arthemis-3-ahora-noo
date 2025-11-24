extends Node

## Script simple para escenas de multiplayer
## La mayor parte del trabajo lo hace MultiplayerManager

@onready var multiplayer_manager: MultiplayerManager = $MultiplayerManager

func _ready() -> void:
	# Si ya hay una conexión activa (venimos del lobby)
	if multiplayer.has_multiplayer_peer():
		print("Multiplayer: Connection detected")
		# MultiplayerManager se encarga del resto
	else:
		print("Multiplayer: No connection, running in single player mode")
		set_process(false)

# Opcional: Métodos de utilidad para la escena

func get_local_player() -> Character:
	if multiplayer_manager:
		return multiplayer_manager.get_local_player()
	return null

func get_all_players() -> Array[Character]:
	if multiplayer_manager:
		return multiplayer_manager.get_all_players()
	return []

func broadcast_game_event(event_name: String, data: Variant = null) -> void:
	if multiplayer_manager:
		multiplayer_manager.broadcast_event(event_name, data)
