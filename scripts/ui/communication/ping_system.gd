extends Node
class_name PingSystem

## Sistema de pings en el mapa
## Permite a los jugadores marcar ubicaciones con click derecho

signal ping_created(position: Vector2, player_name: String)

@export var config: CommunicationConfig

var ping_marker_scene: PackedScene = preload("res://scenes/ui/communication/ping_marker.tscn")

func _ready() -> void:
	if not config:
		push_warning("PingSystem: No config assigned")
		config = CommunicationConfig.new()
	
	add_to_group("ping_system")
	print("PingSystem initialized")

func _input(event: InputEvent) -> void:
	if not config or not config.enable_ping_system:
		return
	
	# Verificar input según modo configurado
	var should_ping = false
	
	if event is InputEventMouseButton:
		match config.ping_input_mode:
			1:  # Right Click
				should_ping = event.button_index == MOUSE_BUTTON_RIGHT and event.pressed
			2:  # Middle Click
				should_ping = event.button_index == MOUSE_BUTTON_MIDDLE and event.pressed
			3:  # Alt+Click
				should_ping = event.button_index == MOUSE_BUTTON_LEFT and event.pressed and Input.is_key_pressed(KEY_ALT)
	
	if should_ping:
		var mouse_pos = get_viewport().get_mouse_position()
		create_ping(mouse_pos)
		get_viewport().set_input_as_handled()

func create_ping(world_position: Vector2) -> void:
	# Obtener jugador local
	var player = _get_local_player()
	if not player:
		return
	
	var player_name = player.name
	
	# Verificar distancia máxima
	var distance = player.global_position.distance_to(world_position)
	if distance > config.ping_max_distance:
		print("Ping too far! Max distance: ", config.ping_max_distance)
		return
	
	# Crear marker localmente
	_spawn_ping_marker(world_position)
	
	# Sincronizar con otros jugadores
	if multiplayer.has_multiplayer_peer():
		rpc("sync_ping", world_position, player_name)
	
	# Emitir señal
	ping_created.emit(world_position, player_name)
	
	print("Ping created at: ", world_position)

@rpc("any_peer", "call_local", "reliable")
func sync_ping(world_position: Vector2, player_name: String) -> void:
	_spawn_ping_marker(world_position)
	ping_created.emit(world_position, player_name)

func _spawn_ping_marker(world_position: Vector2) -> void:
	var marker = ping_marker_scene.instantiate()
	marker.config = config
	marker.global_position = world_position
	
	# Agregar al mundo
	get_tree().current_scene.add_child(marker)

func _get_local_player() -> Character:
	if has_node("/root/PlayerManager"):
		var pm = get_node("/root/PlayerManager")
		return pm.get_active_character()
	return null
