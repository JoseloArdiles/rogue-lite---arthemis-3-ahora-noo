extends Node
class_name MultiplayerManager

## 🌐 MULTIPLAYER MANAGER - REFACTORIZADO
## Ahora SOLO coordina conexiones, CharacterSpawner maneja el spawning

# ==================== CONFIGURACIÓN ====================

@export_group("Spawn Settings")
@export var spawn_points: Array[Vector2] = [
	Vector2(200, 300),
	Vector2(800, 300),
	Vector2(200, 500),
	Vector2(800, 500)
]

@export var random_spawn_range: Vector2 = Vector2(100, 100)

# ==================== ESTADO ====================

var next_spawn_index: int = 0

# ==================== SETUP ====================

func _ready() -> void:
	# Solo funcionar si hay conexión multiplayer
	if not multiplayer.has_multiplayer_peer():
		print("MultiplayerManager: No multiplayer peer, disabled")
		set_process(false)
		return
	
	# Conectar señales de multiplayer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	
	print("╔═══════════════════════════════════════╗")
	print("  MultiplayerManager Initialized")
	print("  Mode: ", "SERVER" if multiplayer.is_server() else "CLIENT")
	print("  Peer ID: ", multiplayer.get_unique_id())
	print("╚═══════════════════════════════════════╝")

# ==================== 📡 CALLBACKS DE RED ====================

func _on_peer_connected(id: int) -> void:
	print("📡 Peer connected: ", id)
	
	# 🆕 MEJORADO: Solo el servidor spawna nuevos jugadores
	if multiplayer.is_server():
		print("  └─ [SERVER] Spawning character for new peer...")
		await get_tree().create_timer(0.5).timeout  # Dar tiempo para que el cliente se estabilice
		
		# Obtener tipo de personaje (por ahora default KNIGHT)
		# TODO: Sincronizar selección de personaje del lobby
		var player_type = PlayerManager.CharacterType.KNIGHT
		var spawn_pos = get_spawn_position()
		
		# 🔴 CRÍTICO: CharacterSpawner maneja el spawn Y la sincronización
		var character = await CharacterSpawner.spawn_remote_player(
			player_type,
			spawn_pos,
			id
		)
		
		if character:
			print("  └─ [SERVER] ✅ Remote player spawned and synced: ", character.name)
		else:
			push_error("  └─ [SERVER] ❌ Failed to spawn remote player!")

func _on_peer_disconnected(id: int) -> void:
	print("📡 Peer disconnected: ", id)
	
	# CharacterSpawner maneja la limpieza automáticamente
	print("  └─ CharacterSpawner will handle cleanup")

func _on_server_disconnected() -> void:
	print("⚠️ Server disconnected!")
	
	# Limpiar y volver al menú
	SceneManager.return_to_main_menu()

# ==================== 🗺️ SPAWN POSITIONS ====================

func get_spawn_position() -> Vector2:
	if spawn_points.is_empty():
		return Vector2(500, 300) + Vector2(
			randf_range(-random_spawn_range.x, random_spawn_range.x),
			randf_range(-random_spawn_range.y, random_spawn_range.y)
		)
	
	# Rotar entre spawn points
	var base_pos = spawn_points[next_spawn_index]
	next_spawn_index = (next_spawn_index + 1) % spawn_points.size()
	
	# Agregar variación aleatoria
	return base_pos + Vector2(
		randf_range(-random_spawn_range.x, random_spawn_range.x),
		randf_range(-random_spawn_range.y, random_spawn_range.y)
	)

# ==================== 🔍 API PÚBLICA ====================

## Obtener todos los jugadores activos (delegado a CharacterSpawner)
func get_all_players() -> Array[Character]:
	return CharacterSpawner.get_all_characters()

## Obtener jugador por ID (delegado a CharacterSpawner)
func get_player_by_id(peer_id: int) -> Character:
	return CharacterSpawner.get_character(str(peer_id))

## Obtener el jugador local (delegado a CharacterSpawner)
func get_local_player() -> Character:
	return CharacterSpawner.get_local_character()

## Obtener cantidad de jugadores (delegado a CharacterSpawner)
func get_player_count() -> int:
	return CharacterSpawner.get_character_count()

## Verificar si un peer está conectado (delegado a CharacterSpawner)
func is_peer_connected(peer_id: int) -> bool:
	return CharacterSpawner.has_character(str(peer_id))

# ==================== 📊 DEBUG ====================

func print_status() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  MultiplayerManager Status")
	print("  Server: ", multiplayer.is_server())
	print("  Local ID: ", multiplayer.get_unique_id())
	print("  Players: ", get_player_count())
	
	for character in get_all_players():
		var ai_marker = " [AI]" if character.is_ai_controlled else ""
		print("    - ", character.name, ai_marker)
	
	print("╚═══════════════════════════════════════╝")
