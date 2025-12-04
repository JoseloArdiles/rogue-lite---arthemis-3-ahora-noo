extends Node2D

## 🎮 MAIN - Escena principal del juego
## ACTUALIZADO: Soporte para niveles custom sin afectar sistema existente

# ==================== 🔧 TOGGLE DE SISTEMA DE NIVELES ====================

## ⚙️ ACTIVA/DESACTIVA el sistema de generación procedural de niveles
## Si está en FALSE, usa el sistema antiguo (TileMap estático)
@export var use_procedural_levels: bool = false

## 🆕 ACTIVA/DESACTIVA el sistema de niveles custom (creados manualmente)
## Tiene prioridad sobre procedural y estático si está activado
@export var use_custom_level: bool = false

## 🗺️ Nivel custom a cargar (arrastra un LevelData resource aquí)
@export var custom_level_data: LevelData = null

# ===========================================================================

# Señal para notificar cuando se spawneen personajes
signal character_spawned(character: Character)

@onready var round_manager: RoundManager = $RoundManager
@onready var player_spawn_point: Marker2D = get_node_or_null("PlayerSpawnPoint")
var in_game_menu: InGameMenu = null
# Referencia al LevelManager (procedural)
var level_manager: LevelManager = null

# 🆕 Sistema de niveles custom
var custom_level_loader: CustomLevelLoader = null
var custom_level_instance: Node2D = null

func _ready() -> void:
	print("🎮 MAIN._READY() STARTED")
	
	# Centrar ventana
	_center_window()
	
	# ✅ CONFIGURAR SPAWN PARENT
	CharacterSpawner.set_spawn_parent(self)
	
	# ✅ CONECTAR SEÑALES DEL SPAWNER
	CharacterSpawner.character_fully_initialized.connect(_on_character_fully_initialized)
	CharacterSpawner.all_characters_spawned.connect(_on_all_characters_spawned)
	
	# ✅ INICIALIZAR Y SPAWNEAR EN ORDEN
	call_deferred("_initialize_and_spawn")
	_create_in_game_menu()

func _center_window() -> void:
	var screen_size: Vector2 = DisplayServer.screen_get_size()
	var window_size: Vector2 = DisplayServer.window_get_size()
	var new_position: Vector2 = screen_size * 0.5 - window_size * 0.5
	DisplayServer.window_set_position(new_position)

# ====================  INICIALIZACIÓN ====================

func _initialize_and_spawn() -> void:
	print("╔════════════════════════════════════════╗")
	print("  🔨 INITIALIZING GAME")
	print("╚════════════════════════════════════════╝")

	# 🆕 PASO 0: DETERMINAR QUÉ SISTEMA DE NIVELES USAR
	var level_system = _determine_level_system()
	print("  ℹ️  Level System: ", level_system)
	
	# ✅ PASO 1: INICIALIZAR EL SISTEMA DE NIVELES CORRESPONDIENTE
	match level_system:
		"CUSTOM":
			await _initialize_custom_level()
		"PROCEDURAL":
			await _initialize_level_system()
		"STATIC":
			_setup_static_tilemap()
	
	# 2. Calcular cuántos personajes vamos a spawnear
	var expected_count = _calculate_expected_character_count()
	CharacterSpawner.set_expected_spawn_count(expected_count)
	
	print("╔════════════════════════════════════════╗")
	print("  🎭 SPAWNING CHARACTERS")
	print("  Expected: ", expected_count)
	print("╚════════════════════════════════════════╝")
	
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
	
	print("╔════════════════════════════════════════╗")
	print("  ✅ ALL CHARACTERS SPAWNED")
	print("╚════════════════════════════════════════╝")
	
	# 5. Iniciar el juego
	await get_tree().create_timer(0.5).timeout
	_start_game()

# ==================== 🆕 DETERMINAR SISTEMA DE NIVELES ====================

func _determine_level_system() -> String:
	# Prioridad 1: Custom Level (si está activado Y configurado)
	if use_custom_level and custom_level_data != null and custom_level_data.is_valid():
		return "CUSTOM"
	
	# Prioridad 2: Procedural (si está activado)
	if use_procedural_levels:
		return "PROCEDURAL"
	
	# Prioridad 3: Static (por defecto)
	return "STATIC"

# ==================== 🆕 INICIALIZACIÓN DE NIVEL CUSTOM ====================

func _initialize_custom_level() -> void:
	print("╔════════════════════════════════════════╗")
	print("  🗺️  Initializing Custom Level System")
	print("╚════════════════════════════════════════╝")
	
	if not custom_level_data:
		push_error("Custom level enabled but no LevelData provided!")
		_setup_static_tilemap()
		return
	
	if not custom_level_data.is_valid():
		push_error("Invalid custom level data!")
		_setup_static_tilemap()
		return
	
	# Crear loader si no existe
	if not custom_level_loader:
		custom_level_loader = CustomLevelLoader.new()
		add_child(custom_level_loader)
	
	# Cargar el nivel
	custom_level_instance = await custom_level_loader.load_level(custom_level_data, self)
	
	if not custom_level_instance:
		push_error("Failed to load custom level!")
		_setup_static_tilemap()
		return
	
	# Ocultar el TileMap estático si existe
	_hide_static_tilemap()
	
	# Aplicar configuración personalizada de rondas si está definida
	if custom_level_data.override_round_duration and round_manager:
		round_manager.round_duration = custom_level_data.custom_round_duration
		print("  → Custom round duration: ", custom_level_data.custom_round_duration)
	
	if custom_level_data.override_round_count and round_manager:
		round_manager.total_rounds = custom_level_data.custom_round_count
		print("  → Custom round count: ", custom_level_data.custom_round_count)
	
	print("  ✅ Custom level initialized")

# ====================  SETUP DE TILEMAP ESTÁTICO ====================

func _setup_static_tilemap() -> void:
	"""Activa el TileMap estático cuando no se usa generación procedural ni custom"""
	var static_tilemap = $NavigationRegion2D/TileMapLayer
	
	if static_tilemap:
		static_tilemap.visible = true
		static_tilemap.process_mode = Node.PROCESS_MODE_INHERIT
		print("  ✅ Static TileMap activated")
	else:
		push_error("  ❌ Static TileMap not found!")

func _hide_static_tilemap() -> void:
	"""Oculta el TileMap estático cuando se usa otro sistema"""
	var static_tilemap = $NavigationRegion2D/TileMapLayer
	if static_tilemap:
		static_tilemap.visible = false
		static_tilemap.process_mode = Node.PROCESS_MODE_DISABLED
		print("  → Static TileMap hidden")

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
		print("  ✅ Player spawned: ", player.name)
	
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
		print("  ✅ Server player spawned: ", player.name)
	
	# 2. Spawnear IA
	var ai_composition = AIPartyManager.get_composition()
	if AIPartyManager.get_total_ai_count() > 0:
		var ai_spawn_pos = spawn_pos + Vector2(150, 0)
		await CharacterSpawner.spawn_ai_party(ai_composition, ai_spawn_pos)
	
	# 🆕 3. Los otros jugadores se spawnearán automáticamente cuando se conecten
	# (manejado por MultiplayerManager + CharacterSpawner)
	print("  ℹ️ Waiting for other players to connect...")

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
		print("  ✅ Client player spawned: ", player.name)

# ==================== 🗺️ LEVEL SYSTEM (PROCEDURAL) ====================

func _initialize_level_system() -> void:
	print("╔════════════════════════════════════════╗")
	print("  🔨 Initializing Level System")
	print("╚════════════════════════════════════════╝")
	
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
	if level_manager.get_level_count() < (round_manager.boss_round):
		print("  ⏳ Waiting for levels to generate...")
		await level_manager.all_levels_ready
	else:
		print("  ✅ Levels already generated")
	
	# Activar nivel 0 (primera ronda)
	level_manager.activate_level(0)
	
	# 🆕 CONECTAR SEÑALES IMPORTANTES
	_connect_level_signals()
	
	print("  ✅ Level system initialized")

func _connect_level_signals() -> void:
	"""Conectar señales entre RoundManager y LevelManager"""
	
	# Ya conectado en LevelManager.initialize(), pero verificar
	if not round_manager:
		push_error("RoundManager not found!")
		return
	
	# LevelManager ya se conecta a round_completed en su initialize()
	# Aquí podríamos conectar señales adicionales si necesitamos
	
	# Ejemplo: Conectar transición de nivel para efectos visuales
	if level_manager.round_completed_transition.is_connected(_on_level_transition):
		print("  ⚠️ Level transition already connected")
	else:
		level_manager.round_completed_transition.connect(_on_level_transition)
		print("  ✅ Connected to level transition")

func _on_level_transition() -> void:
	"""Ejecutar efectos visuales o lógica especial al cambiar de nivel"""
	print("  🌀 Level transition in progress...")
	
	# Aquí añadir:
	# - Efectos de pantalla (flash, shake o algo asi)
	# - Música de transición
	# - Curar a los jugadores parcialmente
	# - etc.
			
func _on_round_started(round_number: int) -> void:
	if not level_manager or not use_procedural_levels:
		return
	
	# Solo activar nivel si es la primera ronda
	if round_number == 1:
		level_manager.activate_level(0)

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
	print("╔════════════════════════════════════════╗")
	print("  🎮 STARTING GAME")
	print("╚════════════════════════════════════════╝")
	AudioManager.play_music("game_theme", 2.0)
	# Iniciar el juego
	if round_manager:
		round_manager.start_game()
	
	# Debug info
	var level_info = "STATIC"
	if use_custom_level and custom_level_loader and custom_level_loader.has_level():
		level_info = "CUSTOM: " + custom_level_data.level_name
	elif use_procedural_levels and level_manager:
		level_info = "PROCEDURAL (" + str(level_manager.get_level_count()) + " levels)"
	
	print("╔════════════════════════════════════════╗")
	print("  ✅ Game Ready")
	print("  Mode: ", "MULTIPLAYER" if multiplayer.has_multiplayer_peer() else "SOLO")
	print("  Characters: ", CharacterSpawner.get_character_count())
	print("  AI Characters: ", CharacterSpawner.get_ai_characters().size())
	print("  Level System: ", level_info)
	print("╚════════════════════════════════════════╝")

# ==================== 📡 CALLBACKS DEL SPAWNER ====================

func _on_character_fully_initialized(character: Character, character_id: String) -> void:
	# Emitir señal tradicional para compatibilidad
	character_spawned.emit(character)
	
	print("  ✅ Character ready for gameplay: ", character_id)

func _on_all_characters_spawned() -> void:
	print("  🎉 All characters initialization complete!")

# ==================== 🛠️ HELPERS ====================

func _get_spawn_position() -> Vector2:
	var spawn_pos = Vector2(500, 300)
	
	# 🆕 Prioridad 1: Custom Level
	if use_custom_level and custom_level_loader and custom_level_loader.has_level():
		spawn_pos = custom_level_loader.get_player_spawn_position(spawn_pos)
		return spawn_pos
	
	# Prioridad 2: Procedural Level
	if use_procedural_levels and level_manager:
		spawn_pos = level_manager.get_random_spawn_position()
		return spawn_pos
	
	# Prioridad 3: Marker2D estático
	if player_spawn_point:
		spawn_pos = player_spawn_point.global_position
	
	return spawn_pos
# ==================== 🎮 MENÚ IN-GAME ====================

func _create_in_game_menu() -> void:
	var menu_scene = load("res://scenes/ui/menus/in_game_menu.tscn")
	if menu_scene:
		in_game_menu = menu_scene.instantiate()
		add_child(in_game_menu)
		print("✅ In-game menu created")
	else:
		push_error("❌ Failed to load in-game menu scene!")
