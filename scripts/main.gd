extends Node2D

## 🎮 MAIN - Escena principal del juego
## ✅ CORREGIDO: Solo generación procedural, sin custom levels

# ==================== 📡 SEÑALES ====================

signal character_spawned(character: Character)

# ==================== 🎯 REFERENCIAS ====================

@onready var round_manager: RoundManager = $RoundManager
@onready var player_spawn_point: Marker2D = get_node_or_null("PlayerSpawnPoint")

var in_game_menu: InGameMenu = null
var level_manager: LevelManager = null

# ==================== 🚀 INICIALIZACIÓN ====================

func _ready() -> void:
	print("🎮 MAIN._READY() STARTED")
	
	_center_window()
	CharacterSpawner.set_spawn_parent(self)
	CharacterSpawner.character_fully_initialized.connect(_on_character_fully_initialized)
	CharacterSpawner.all_characters_spawned.connect(_on_all_characters_spawned)
	
	call_deferred("_initialize_and_spawn")
	_create_in_game_menu()

func _center_window() -> void:
	var screen_size: Vector2 = DisplayServer.screen_get_size()
	var window_size: Vector2 = DisplayServer.window_get_size()
	var new_position: Vector2 = screen_size * 0.5 - window_size * 0.5
	DisplayServer.window_set_position(new_position)

# ==================== 🔨 INICIALIZACIÓN Y SPAWN ====================

func _initialize_and_spawn() -> void:
	print("╔═══════════════════════════════════╗")
	print("  🔨 INITIALIZING GAME")
	print("╚═══════════════════════════════════╝")
	
	# ✅ PASO 1: Inicializar sistema de niveles
	await _initialize_level_system()
	
	# ✅ PASO 1.5: ACTIVAR EL PRIMER NIVEL ANTES DE SPAWNEAR
	if level_manager:
		level_manager.activate_level(0)
		# ⏳ Esperar a que la navegación esté lista
		await get_tree().create_timer(0.3).timeout
		print("  ✅ Level 0 activated and navigation ready")
	
	# ✅ PASO 2: Calcular cantidad de personajes
	var expected_count = _calculate_expected_character_count()
	CharacterSpawner.set_expected_spawn_count(expected_count)
	
	print("╔═══════════════════════════════════╗")
	print("  🎭 SPAWNING CHARACTERS")
	print("  Expected: ", expected_count)
	print("╚═══════════════════════════════════╝")
	
	# ✅ PASO 3: Spawnear personajes según modo
	if not multiplayer.has_multiplayer_peer():
		await _spawn_single_player_characters()
	else:
		if multiplayer.is_server():
			await _spawn_multiplayer_server_characters()
		else:
			await _spawn_multiplayer_client_characters()
	
	# ✅ PASO 4: Esperar a que todos terminen
	if CharacterSpawner.completed_spawns < expected_count:
		await CharacterSpawner.all_characters_spawned
	
	print("╔═══════════════════════════════════╗")
	print("  ✅ ALL CHARACTERS SPAWNED")
	print("╚═══════════════════════════════════╝")
	
	# ✅ PASO 5: Iniciar juego
	await get_tree().create_timer(0.5).timeout
	_start_game()

# ==================== 🗺️ LEVEL SYSTEM (PROCEDURAL) ====================

func _initialize_level_system() -> void:
	print("╔═════════════════════════════════════╗")
	print("  🔨 Initializing Level System")
	print("╚═════════════════════════════════════╝")
	
	# ✅ Verificar LevelManager
	if has_node("/root/LevelManager"):
		level_manager = get_node("/root/LevelManager")
	else:
		push_error("LevelManager not found! Add it as Autoload")
		return
	
	# ✅ Conectar señales ANTES de pregenerar
	_connect_level_signals()
	
	# ✅ Inicializar LevelManager
	level_manager.initialize(self)
	
	# ✅ Pregenerar niveles
	var player_count = _calculate_expected_character_count()
	level_manager.pregenerate_all_levels(player_count)
	
	# ✅ Esperar generación con timeout
	var target_level_count = 11  # 10 pisos + 1 boss arena
	if round_manager and "boss_round" in round_manager:
		target_level_count = round_manager.boss_round
	
	var timeout = 15.0
	var elapsed = 0.0
	
	while level_manager.get_level_count() < target_level_count and elapsed < timeout:
		await get_tree().create_timer(0.1).timeout
		elapsed += 0.1
	
	if elapsed >= timeout:
		push_warning("  ⚠️ Level generation timeout! Generated: ", level_manager.get_level_count())
	else:
		print("  ✅ All levels generated: ", level_manager.get_level_count())
	
	# ✅ Activar primer nivel
	level_manager.activate_level(0)
	print("  ✅ Level system initialized")

func _hide_static_tilemap() -> void:
	var static_tilemap = $NavigationRegion2D/TileMapLayer
	if static_tilemap:
		# Ocultar visualmente
		static_tilemap.visible = false
		static_tilemap.process_mode = Node.PROCESS_MODE_DISABLED
		
		# ✅ CRÍTICO: Desactivar físicamente (Godot 4.x TileMapLayer)
		# TileMapLayer usa el enabled property del TileSet, no del layer
		static_tilemap.enabled = false
		
		# Alternativa: remover el TileSet temporalmente
		var original_tileset = static_tilemap.tile_set
		if original_tileset:
			static_tilemap.tile_set = null
			# Guardar referencia si necesitamos restaurarlo
			static_tilemap.set_meta("_original_tileset", original_tileset)
		
		print("  ✅ Static TileMap hidden AND physics disabled")
	else:
		push_warning("  ⚠️ Static TileMap not found!")

func _connect_level_signals() -> void:
	if not round_manager:
		push_error("RoundManager not found!")
		return
	
	if not level_manager:
		push_error("LevelManager not found!")
		return
	
	if not round_manager.round_completed.is_connected(_on_round_completed):
		round_manager.round_completed.connect(_on_round_completed)
		print("  ✅ Connected to round_completed")
	
	if not round_manager.round_started.is_connected(_on_round_started):
		round_manager.round_started.connect(_on_round_started)
		print("  ✅ Connected to round_started")

# ==================== 🎮 ROUND CALLBACKS ====================

func _on_round_completed(round_number: int) -> void:
	if not level_manager or not is_instance_valid(level_manager):
		return
		
	print("🎮 Round ", round_number, " completed - Preparing level transition...")
	
	var next_level = round_number
	
	if next_level >= level_manager.get_level_count():
		print("  ⚠️ No more levels to activate")
		return
		
	# 🔴 IMPORTANTE: Pausar temporizadores de enemigos ANTES de la transición
	_pause_all_enemy_timers()
	
	# Crear portales de transición
	_create_transition_portals()
	
	await get_tree().create_timer(3.0).timeout
	
	# Activar siguiente nivel
	if is_instance_valid(level_manager):
		level_manager.activate_level(next_level)
		
		# ✅ ESPERAR a que la navegación esté lista
		await get_tree().create_timer(0.3).timeout
		
		# 🔴 NUEVO: Reconectar navegación de enemigos ANTES de reposicionar
		_reconnect_all_enemy_navigation()
		
		_reposition_characters_to_new_level()
		
		# 🔴 NUEVO: Reactivar enemigos DESPUÉS de cambiar de nivel
		await get_tree().create_timer(0.5).timeout
		_reactivate_all_enemies_for_new_level()
		
		print("  ✅ Transitioned to level ", next_level)

func _on_round_started(round_number: int) -> void:
	if level_manager:
		print("🎮 Round ", round_number, " started on level ", level_manager.get_active_level_index())


# main.gd - Añadir estas funciones
func _pause_all_enemy_timers() -> void:
	print("⏸️ Pausing all enemy timers...")
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.has_method("pause_path_timer"):
			enemy.pause_path_timer()

func _reconnect_all_enemy_navigation() -> void:
	print("🔄 Reconnecting all enemy navigation...")
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.has_method("reconnect_navigation_region"):
			enemy.reconnect_navigation_region()

func _reactivate_all_enemies_for_new_level() -> void:
	print("▶️ Reactivating all enemies...")
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if is_instance_valid(enemy):
			# Resetear navegación
			if enemy.has_method("reset_navigation_for_new_level"):
				enemy.reset_navigation_for_new_level()
				
			# Reactivar timers
			if enemy.has_method("resume_path_timer"):
				enemy.resume_path_timer()
				
			# Forzar búsqueda de objetivo
			if enemy.has_method("_find_target_character"):
				enemy.call_deferred("_find_target_character")

# ==================== 🌀 TRANSICIÓN DE NIVELES ====================

func _reposition_characters_to_new_level() -> void:
	if not level_manager or not is_instance_valid(level_manager):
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
		character.scale = Vector2.ONE
		character.visible = true
		
		# 🔥 NUEVO: Reinicializar IA después del cambio de nivel
		if character.is_ai_controlled and character.ai_controller:
			character.ai_controller.call_deferred("reinitialize_after_level_change")
			
		if character.has_node("AnimatedSprite2D"):
			var sprite = character.get_node("AnimatedSprite2D")
			sprite.modulate.a = 1.0
			
		used_positions.append(spawn_pos)
		print("  ↗ ", character.name, " repositioned to ", spawn_pos)
func _reset_all_enemies_for_new_level() -> void:
	print("🔄 Resetting enemies for new level...")
	
	var enemies = get_tree().get_nodes_in_group("enemies")
	print("  Found ", enemies.size(), " enemies to reset")
	
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.has_method("reset_navigation_for_new_level"):
			enemy.call_deferred("reset_navigation_for_new_level")
		elif is_instance_valid(enemy):
			# Si el enemigo no tiene el método, forzar una actualización
			enemy.call_deferred("_find_target_character")
func _create_transition_portals() -> void:
	if not has_node("/root/CharacterSpawner"):
		return
	
	var character_spawner = get_node("/root/CharacterSpawner")
	var characters = character_spawner.get_all_characters()
	
	for character in characters:
		if not is_instance_valid(character) or character.is_dead:
			continue
		
		var portal = _create_transition_portal_node(character.global_position)
		add_child(portal)
		_animate_character_succion(character, portal)

func _create_transition_portal_node(pos: Vector2) -> Node2D:
	var portal = Node2D.new()
	portal.name = "TransitionPortal"
	portal.global_position = pos + Vector2(100, 0)
	
	var outer_circle = _create_circle_visual(60, Color(0.3, 0.8, 1.0, 0.6))
	portal.add_child(outer_circle)
	
	var inner_circle = _create_circle_visual(40, Color(1.0, 1.0, 1.0, 0.8))
	portal.add_child(inner_circle)
	
	var tween = portal.create_tween()
	tween.set_loops()
	tween.tween_property(portal, "rotation", TAU, 2.0)
	
	var scale_tween = portal.create_tween()
	scale_tween.set_loops()
	scale_tween.tween_property(portal, "scale", Vector2(1.2, 1.2), 0.5)
	scale_tween.tween_property(portal, "scale", Vector2(1.0, 1.0), 0.5)
	
	return portal

func _create_circle_visual(radius: float, color: Color) -> Polygon2D:
	var circle = Polygon2D.new()
	var points = PackedVector2Array()
	var segments = 32
	
	for i in segments:
		var angle = (i / float(segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	circle.polygon = points
	circle.color = color
	
	return circle

func _animate_character_succion(character: Character, portal: Node2D) -> void:
	await get_tree().create_timer(0.5).timeout
	
	if not is_instance_valid(character) or not is_instance_valid(portal):
		return
	
	var tween = character.create_tween()
	tween.set_parallel(true)
	
	tween.tween_property(character, "global_position", portal.global_position, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(character, "scale", Vector2(0.1, 0.1), 1.5).set_ease(Tween.EASE_IN)
	
	if character.has_node("AnimatedSprite2D"):
		var sprite = character.get_node("AnimatedSprite2D")
		tween.tween_property(sprite, "modulate:a", 0.0, 1.5)
	
	await tween.finished
	
	character.visible = false
	
	if is_instance_valid(portal):
		var fade_tween = portal.create_tween()
		fade_tween.tween_property(portal, "modulate:a", 0.0, 0.5)
		await fade_tween.finished
		portal.queue_free()

# ==================== 🎭 SPAWNING SEGÚN MODO ====================

func _calculate_expected_character_count() -> int:
	if not multiplayer.has_multiplayer_peer():
		var ai_count = AIPartyManager.get_total_ai_count()
		return 1 + ai_count
	else:
		if multiplayer.is_server():
			var human_players = 1 + multiplayer.get_peers().size()
			var ai_count = AIPartyManager.get_total_ai_count()
			return human_players + ai_count
		else:
			return 1

func _spawn_single_player_characters() -> void:
	print("  → Single Player Mode")
	
	var spawn_pos = _get_spawn_position()
	var player_type = PlayerManager.get_selected_character()
	var player = await CharacterSpawner.spawn_local_player(player_type, spawn_pos)
	
	if player:
		print("  ✅ Player spawned: ", player.name)
	
	var ai_composition = AIPartyManager.get_composition()
	if AIPartyManager.get_total_ai_count() > 0:
		var ai_spawn_pos = spawn_pos + Vector2(150, 0)
		await CharacterSpawner.spawn_ai_party(ai_composition, ai_spawn_pos)

func _spawn_multiplayer_server_characters() -> void:
	print("  → Multiplayer Server Mode")
	
	var spawn_pos = _get_spawn_position()
	var player_type = PlayerManager.get_selected_character()
	var player = await CharacterSpawner.spawn_local_player(player_type, spawn_pos)
	
	if player:
		print("  ✅ Server player spawned: ", player.name)
	
	var ai_composition = AIPartyManager.get_composition()
	if AIPartyManager.get_total_ai_count() > 0:
		var ai_spawn_pos = spawn_pos + Vector2(150, 0)
		await CharacterSpawner.spawn_ai_party(ai_composition, ai_spawn_pos)
	
	print("  ℹ️ Waiting for other players to connect...")

func _spawn_multiplayer_client_characters() -> void:
	print("  → Multiplayer Client Mode")
	
	var spawn_pos = _get_spawn_position()
	var player_type = PlayerManager.get_selected_character()
	var player = await CharacterSpawner.spawn_local_player(player_type, spawn_pos)
	
	if player:
		print("  ✅ Client player spawned: ", player.name)

# ==================== 🎮 GAME START ====================

func _start_game() -> void:
	print("╔═════════════════════════════════════╗")
	print("  🎮 STARTING GAME")
	print("╚═════════════════════════════════════╝")
	AudioManager.play_music("game_theme", 2.0)
	
	var current_mode = GameModeManager.get_current_mode()
	
	if current_mode and current_mode is InfiniteMode:
		print("  ♾️ INFINITE MODE DETECTED")
		if round_manager:
			round_manager.set_process(false)
		current_mode.start_next_wave()
	else:
		if round_manager:
			round_manager.start_game()
	
	var mode_name = "UNKNOWN"
	if current_mode:
		mode_name = GameModeManager.get_current_mode_id().to_upper()
	
	print("╔═════════════════════════════════════╗")
	print("  ✅ Game Ready")
	print("  Mode: ", mode_name)
	print("  Characters: ", CharacterSpawner.get_character_count())
	print("  AI Characters: ", CharacterSpawner.get_ai_characters().size())
	print("  Level System: PROCEDURAL (", level_manager.get_level_count() if level_manager else 0, " levels)")
	print("╚═════════════════════════════════════╝")

# ==================== 📡 CALLBACKS DEL SPAWNER ====================



func _on_character_fully_initialized(character: Character, character_id: String) -> void:
	character_spawned.emit(character)
	print("  ✅ Character ready for gameplay: ", character_id)
	
	# 🔴 NUEVO: Notificar directamente al RoundManager
	
	if round_manager and round_manager.has_method("_on_character_spawned_simple"):
		round_manager.call_deferred("_on_character_spawned_simple", character)

func _on_all_characters_spawned() -> void:
	print("  🎉 All characters initialization complete!")

# ==================== 🛠️ HELPERS ====================

func _get_spawn_position() -> Vector2:
	var spawn_pos = Vector2(500, 300)
	
	if level_manager:
		spawn_pos = level_manager.get_random_spawn_position()
		return spawn_pos
	
	if player_spawn_point:
		spawn_pos = player_spawn_point.global_position
	
	return spawn_pos

func _create_in_game_menu() -> void:
	var menu_scene = load("res://scenes/ui/menus/in_game_menu.tscn")
	if menu_scene:
		in_game_menu = menu_scene.instantiate()
		add_child(in_game_menu)
		print("✅ In-game menu created")
	else:
		push_error("❌ Failed to load in-game menu scene!")
