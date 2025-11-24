extends Node2D

## 🎮 MAIN - Escena principal del juego
## REFACTORIZADO: Usa CharacterSpawner para spawning unificado

# ==================== 🔧 TOGGLE DE SISTEMA DE NIVELES ====================

## ⚙️ ACTIVA/DESACTIVA el sistema de generación procedural de niveles
## Si está en FALSE, usa el sistema antiguo (TileMap estático)
@export var use_procedural_levels: bool = false

# ===========================================================================

# Señal para notificar cuando se spawneen personajes
signal character_spawned(character: Character)

@onready var round_manager: RoundManager = $RoundManager
@onready var player_spawn_point: Marker2D = get_node_or_null("PlayerSpawnPoint")

# Referencia al LevelManager
var level_manager: LevelManager = null

func _ready() -> void:
	print("🎮 MAIN._READY() STARTED")
	
	# Centrar ventana
	_center_window()
	
	#  CONFIGURAR SPAWN PARENT
	CharacterSpawner.set_spawn_parent(self)
	
	#  CONECTAR SEÑALES DEL SPAWNER
	CharacterSpawner.character_fully_initialized.connect(_on_character_fully_initialized)
	CharacterSpawner.all_characters_spawned.connect(_on_all_characters_spawned)
	
	#  INICIALIZAR Y SPAWNEAR EN ORDEN
	call_deferred("_initialize_and_spawn")

func _center_window() -> void:
	var screen_size: Vector2 = DisplayServer.screen_get_size()
	var window_size: Vector2 = DisplayServer.window_get_size()
	var new_position: Vector2 = screen_size * 0.5 - window_size * 0.5
	DisplayServer.window_set_position(new_position)

# ====================  INICIALIZACIÓN ====================

func _initialize_and_spawn() -> void:
	print("╔═══════════════════════════════════════════╗")
	print("  🔨 INITIALIZING GAME")
	print("╚═══════════════════════════════════════════╝")

	#  VERIFICAR SI USAMOS SISTEMA DE NIVELES
	if use_procedural_levels:
		print("  ℹ️  Using PROCEDURAL LEVEL SYSTEM")
		await _initialize_level_system()
	else:
		print("  ℹ️  Using STATIC TILEMAP (procedural disabled)")
		_setup_static_tilemap()
	
	# 2. Calcular cuántos personajes vamos a spawnear
	var expected_count = _calculate_expected_character_count()
	CharacterSpawner.set_expected_spawn_count(expected_count)
	
	print("╔═══════════════════════════════════════════╗")
	print("   SPAWNING CHARACTERS")
	print("  Expected: ", expected_count)
	print("╚═══════════════════════════════════════════╝")
	
	# 3. Spawnear personajes según modo de juego
	if not multiplayer.has_multiplayer_peer():
		# Single player: jugador + IA
		await _spawn_single_player_characters()
	else:
		if multiplayer.is_server():
			# Servidor en multiplayer: jugador + IA
			await _spawn_multiplayer_server_characters()
		else:
			# Cliente en multiplayer: solo jugador local
			await _spawn_multiplayer_client_characters()
	
	# 4. Esperar a que todos terminen
	if CharacterSpawner.completed_spawns < expected_count:
		await CharacterSpawner.all_characters_spawned
	
	print("╔═══════════════════════════════════════════╗")
	print("   ALL CHARACTERS SPAWNED")
	print("╚═══════════════════════════════════════════╝")
	
	# 5. Iniciar el juego
	await get_tree().create_timer(0.5).timeout
	_start_game()

# ====================  SETUP DE TILEMAP ESTÁTICO ====================

func _setup_static_tilemap() -> void:
	"""Activa el TileMap estático cuando no se usa generación procedural"""
	var static_tilemap = $NavigationRegion2D/TileMapLayer
	
	if static_tilemap:
		static_tilemap.visible = true
		static_tilemap.process_mode = Node.PROCESS_MODE_INHERIT
		print("   Static TileMap activated")
	else:
		push_error("  ❌ Static TileMap not found!")

func _calculate_expected_character_count() -> int:
	if not multiplayer.has_multiplayer_peer():
		# Single player: 1 jugador + IA del AIPartyManager
		var ai_count = AIPartyManager.get_total_ai_count()
		return 1 + ai_count
	else:
		if multiplayer.is_server():
			# Servidor: 1 jugador + IA + otros peers conectados
			var human_players = 1 + multiplayer.get_peers().size()
			var ai_count = AIPartyManager.get_total_ai_count()
			return human_players + ai_count
		else:
			# Cliente: solo 1 jugador local
			return 1

# ====================  SPAWNING SEGÚN MODO ====================

## Single player: Jugador + IA
func _spawn_single_player_characters() -> void:
	print("  → Single Player Mode")
	
	# Spawn position
	var spawn_pos = _get_spawn_position()
	
	# 1. Spawnear jugador
	var player_type = PlayerManager.get_selected_character()
	var player = await CharacterSpawner.spawn_local_player(
		player_type,
		spawn_pos
	)
	
	if player:
		print("   Player spawned: ", player.name)
	
	# 2. Spawnear IA
	var ai_composition = AIPartyManager.get_composition()
	if AIPartyManager.get_total_ai_count() > 0:
		var ai_spawn_pos = spawn_pos + Vector2(150, 0)
		await CharacterSpawner.spawn_ai_party(ai_composition, ai_spawn_pos)

## Servidor multiplayer: Jugador local + IA
func _spawn_multiplayer_server_characters() -> void:
	print("  → Multiplayer Server Mode")
	
	var spawn_pos = _get_spawn_position()
	
	# 1. Spawnear jugador local del servidor
	var player_type = PlayerManager.get_selected_character()
	var player = await CharacterSpawner.spawn_local_player(
		player_type,
		spawn_pos
	)
	
	if player:
		print("   Server player spawned: ", player.name)
	
	# 2. Spawnear IA
	var ai_composition = AIPartyManager.get_composition()
	if AIPartyManager.get_total_ai_count() > 0:
		var ai_spawn_pos = spawn_pos + Vector2(150, 0)
		await CharacterSpawner.spawn_ai_party(ai_composition, ai_spawn_pos)
	
	# Nota: Los otros peers se spawnearán cuando se conecten
	# (manejado por MultiplayerManager)

## Cliente multiplayer: Solo jugador local
func _spawn_multiplayer_client_characters() -> void:
	print("  → Multiplayer Client Mode")
	
	var spawn_pos = _get_spawn_position()
	
	# Solo spawnear jugador local
	var player_type = PlayerManager.get_selected_character()
	var player = await CharacterSpawner.spawn_local_player(
		player_type,
		spawn_pos
	)
	
	if player:
		print("   Client player spawned: ", player.name)

# ==================== 🗺️ LEVEL SYSTEM ====================

func _initialize_level_system() -> void:
	print("╔═══════════════════════════════════════════╗")
	print("  🔨 Initializing Level System")
	print("╚═══════════════════════════════════════════╝")
	
	# Obtener LevelManager desde Autoload
	if has_node("/root/LevelManager"):
		level_manager = get_node("/root/LevelManager")
	else:
		push_error("LevelManager not found! Add it as Autoload")
		return
	
	# Inicializar con esta escena
	level_manager.initialize(self)
	
	# Pre-generar todos los niveles
	var player_count = _calculate_expected_character_count()
	level_manager.pregenerate_all_levels(player_count)
	
	# ⚠️ FIX: En lugar de await, verificar directamente si ya terminó
	# porque LevelManager es Autoload y puede emitir señales antes del await
	if level_manager.get_level_count() < 11:
		print("  ⏳ Waiting for levels to generate...")
		await level_manager.all_levels_ready
	else:
		print("   Levels already generated")
	
	# Activar nivel 0 (primera ronda)
	level_manager.activate_level(0)
	
	# Conectar señales de RoundManager para cambiar niveles
	if round_manager:
		round_manager.round_started.connect(_on_round_started)
	
	print("   Level system initialized")

func _on_round_started(round_number: int) -> void:
	if not level_manager or not use_procedural_levels:
		return
	
	var level_index = round_number - 1
	
	if level_manager.is_level_ready(level_index):
		level_manager.activate_level(level_index)
		_reposition_characters()

func _reposition_characters() -> void:
	if not level_manager or not use_procedural_levels:
		return
	
	var characters = CharacterSpawner.get_all_characters()
	var spawn_positions = level_manager.get_spawn_positions()
	
	if spawn_positions.is_empty():
		return
	
	var used_positions: Array = []
	
	for character in characters:
		if not is_instance_valid(character) or character.is_dead:
			continue
		
		var spawn_pos = level_manager.get_separated_spawn_position(used_positions, 100.0)
		character.global_position = spawn_pos
		used_positions.append(spawn_pos)
		
		print("  → ", character.name, " repositioned to ", spawn_pos)

# ==================== 🎮 GAME START ====================

func _start_game() -> void:
	print("╔═══════════════════════════════════════════╗")
	print("  🎮 STARTING GAME")
	print("╚═══════════════════════════════════════════╝")
	
	# Iniciar el juego
	if round_manager:
		round_manager.start_game()
	
	# Ocultar tilemap estático SOLO si usamos procedural
	if use_procedural_levels:
		var static_tilemap = $NavigationRegion2D/TileMapLayer
		if static_tilemap:
			static_tilemap.visible = false
			static_tilemap.process_mode = Node.PROCESS_MODE_DISABLED
	
	# Debug info
	print("╔═══════════════════════════════════════════╗")
	print("   Game Ready")
	print("  Mode: ", "MULTIPLAYER" if multiplayer.has_multiplayer_peer() else "SOLO")
	print("  Characters: ", CharacterSpawner.get_character_count())
	print("  AI Characters: ", CharacterSpawner.get_ai_characters().size())
	print("  Levels: ", level_manager.get_level_count() if (level_manager and use_procedural_levels) else "STATIC")
	print("╚═══════════════════════════════════════════╝")

# ==================== 📡 CALLBACKS DEL SPAWNER ====================

func _on_character_fully_initialized(character: Character, character_id: String) -> void:
	# Emitir señal tradicional para compatibilidad
	character_spawned.emit(character)
	
	print("   Character ready for gameplay: ", character_id)

func _on_all_characters_spawned() -> void:
	print("  🎉 All characters initialization complete!")

# ==================== 🛠️ HELPERS ====================

func _get_spawn_position() -> Vector2:
	var spawn_pos = Vector2(500, 300)
	
	# Solo usar LevelManager si está activo
	if use_procedural_levels and level_manager:
		spawn_pos = level_manager.get_random_spawn_position()
	elif player_spawn_point:
		spawn_pos = player_spawn_point.global_position
	
	return spawn_pos
