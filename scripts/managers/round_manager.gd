extends Node
class_name RoundManager

## 🆕 ROUND MANAGER - Con sincronización de tiempo correcta

# Señales para comunicar eventos
signal round_started(round_number: int)
signal round_completed(round_number: int)
signal round_failed(round_number: int)
signal boss_round_started()
signal all_rounds_completed()
signal game_over()

# Configuración de rondas
@export_group("Round Settings")
@export var total_rounds: int = 10
@export var boss_round: int = 11
@export var round_duration: float = 60.0

# Escalado de dificultad por ronda
@export_group("Difficulty Scaling")
@export var base_spawn_rate: float = 2.0
@export var spawn_rate_per_round: float = 0.5
@export var base_max_enemies: int = 20
@export var max_enemies_per_round: int = 5
@export var duration_increase_per_round: float = 5.0

# Configuración de enemigos por ronda
@export_group("Enemy Types")
@export var enemy_unlock_rounds: Array[int] = [1, 3, 5, 7]

# Configuración de Boss
@export_group("Boss Settings")
@export var boss_available: bool = false
@export var boss_timeout_duration: float = 10.0

# Referencias
@onready var spawner: EnemySpawner = null
@onready var round_timer: Timer = $RoundTimer
@onready var break_timer: Timer = $BreakTimer
@onready var game_over_screen: GameOverScreen = null

# Variables de estado
var current_round: int = 0
var is_round_active: bool = false
var is_break_time: bool = false
var time_remaining: float = 0.0
var rounds_completed: int = 0

# Configuración de descanso entre rondas
@export_group("Break Time")
@export var break_duration: float = 10.0
@export var enable_breaks: bool = true

var is_active: bool = false

# Variables para detectar muerte del jugador
var player_alive: bool = true
var active_character: Character = null
var character_setup_complete: bool = false

# Estadísticas del juego
var game_start_time: float = 0.0
var total_enemies_killed: int = 0

# 🆕 VARIABLES DE SINCRONIZACIÓN DE TIEMPO
var server_round_start_time: float = 0.0  # Timestamp del servidor
var server_round_duration: float = 0.0
var client_round_offset: float = 0.0      # Diferencia entre servidor y cliente

func _ready() -> void:
	# 🆕 CRÍTICO: Solo activar en servidor o single player
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			is_active = true
			print("RoundManager: ACTIVE (Server)")
		else:
			is_active = false
			set_process(false)
			print("RoundManager: DISABLED (Client) - Listening for server events")
			return
	else:
		is_active = true
		print("RoundManager: ACTIVE (Single Player)")
	
	# Buscar EnemySpawner
	spawner = get_tree().get_first_node_in_group("enemy_spawner")
	
	if not spawner:
		spawner = get_parent().get_node_or_null("EnemySpawner")
	
	if not spawner:
		push_error("RoundManager: No se encontró EnemySpawner en la escena")
		return
	
	# Configurar timers
	if not round_timer:
		round_timer = Timer.new()
		add_child(round_timer)
		round_timer.name = "RoundTimer"
	
	round_timer.one_shot = true
	round_timer.timeout.connect(_on_round_timer_timeout)
	
	if not break_timer:
		break_timer = Timer.new()
		add_child(break_timer)
		break_timer.name = "BreakTimer"
	
	break_timer.one_shot = true
	break_timer.timeout.connect(_on_break_timer_timeout)
	
	# Detener el spawner hasta que comience la primera ronda
	spawner.stop_spawning()
	
	# Encontrar la pantalla de Game Over
	game_over_screen = get_tree().get_first_node_in_group("game_over_screen")
	if not game_over_screen:
		game_over_screen = get_parent().get_node_or_null("GameOverScreen")
	
	if not game_over_screen:
		push_warning("RoundManager: GameOverScreen no encontrada")
	
	# ✅ SOLUCIÓN: Conectar directamente al CharacterSpawner (autoload)
	if has_node("/root/CharacterSpawner"):
		var character_spawner = get_node("/root/CharacterSpawner")
		if character_spawner.has_signal("character_fully_initialized"):
			character_spawner.character_fully_initialized.connect(_on_character_spawned_from_spawner)
			print("RoundManager: ✅ Connected to CharacterSpawner.character_fully_initialized")
		else:
			push_error("RoundManager: ❌ CharacterSpawner has no character_fully_initialized signal!")

	
	print("RoundManager initialized (Active: ", is_active, ") - Total rounds: ", total_rounds, " + Boss round")
# round_manager.gd - Función para configurar conexiones de manera segura
# ✅ NUEVA FUNCIÓN: Para manejar señales del CharacterSpawner
func _on_character_spawned_from_spawner(character: Character, character_id: String) -> void:
	print("🎯 RoundManager: Received from CharacterSpawner: ", character_id)
	_on_character_spawned_simple(character)
func _on_character_spawned_simple(character: Character) -> void:
	# Versión simplificada para main.gd
	print("🎯 RoundManager: Direct character signal received")
	
	if not active_character or not is_instance_valid(active_character):
		var is_target_char = false
		
		if multiplayer.has_multiplayer_peer():
			var local_id = multiplayer.get_unique_id()
			is_target_char = (character.name == str(local_id))
		else:
			is_target_char = not character.is_in_group("ai_character")
		
		if is_target_char:
			active_character = character
			character_setup_complete = true
			player_alive = true
			
			if not active_character.death.is_connected(_on_player_died):
				active_character.death.connect(_on_player_died)
			
			print("   ✅ Direct assignment successful for: ", character.name)


func _on_character_spawned(character: Character) -> void:
	print("╔═══════════════════════════════════════╗")
	print("🎯 RoundManager: character_spawned signal received")
	print("   Name: ", character.name)
	print("   Type: ", character.get_class())
	print("   Is AI: ", character.is_in_group("ai_character"))
	print("╚═══════════════════════════════════════╝")
	
	if active_character and is_instance_valid(active_character):
		if not active_character.is_dead:
			print("   → Already has valid character, ignoring")
			return
		else:
			print("   → Previous character is dead, replacing")
	
	var is_target_char = false
	
	if multiplayer.has_multiplayer_peer():
		var local_id = multiplayer.get_unique_id()
		is_target_char = (character.name == str(local_id))
	else:
		is_target_char = not character.is_in_group("ai_character")
	
	if not is_target_char:
		print("   ❌ Not target character, ignoring")
		return
	
	active_character = character
	character_setup_complete = true
	player_alive = true
	
	print("   ✅ ASSIGNING as active_character")
	
	if active_character.death.is_connected(_on_player_died):
		print("   → Death signal already connected")
	else:
		active_character.death.connect(_on_player_died)
		print("   → Death signal connected")

func _process(_delta: float) -> void:
	# Solo procesar en servidor/single player
	if not is_active:
		return
	
	if is_round_active:
		time_remaining = round_timer.time_left
		check_player_status()

func check_player_status() -> void:
	if not active_character or not is_instance_valid(active_character):
		if has_node("/root/PlayerManager"):
			var player_manager = get_node("/root/PlayerManager")
			active_character = player_manager.get_active_character()
		
		if not active_character:
			var characters = get_tree().get_nodes_in_group("playable_character")
			if not characters.is_empty():
				active_character = characters[0]
	
	if active_character:
		var downed_sys = get_tree().get_first_node_in_group("downed_system")
		
		if active_character.is_dead and player_alive:
			if downed_sys and downed_sys.is_character_downed(active_character):
				return
			
			player_alive = false
			_on_player_died()

func _on_player_died() -> void:
	print("RoundManager: ¡Jugador ha muerto!")
	
	_stop_all_game_systems()
	
	if is_round_active:
		fail_round()
	
	if AudioManager.is_boss_music_active:
		AudioManager.stop_boss_music(0.5)
	else:
		AudioManager.stop_music(0.5)
	
	game_over.emit()
	
	# 🆕 Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		_sync_game_over_to_clients()
	
	var time_survived = Time.get_ticks_msec() / 1000.0 - game_start_time
	
	if game_over_screen:
		game_over_screen.show_game_over(current_round, time_survived, total_enemies_killed)
	else:
		await get_tree().create_timer(3.0).timeout
		get_tree().reload_current_scene()

func _stop_all_game_systems() -> void:
	print("🛑 Stopping all game systems...")
	
	var downed_sys = get_tree().get_first_node_in_group("downed_system")
	if downed_sys and downed_sys.has_method("stop_processing"):
		downed_sys.stop_processing()
		print("  ✓ DownedSystem stopped")
	
	if spawner:
		spawner.stop_spawning()
		spawner.set_process(false)
		spawner.set_physics_process(false)
		print("  ✓ EnemySpawner stopped")
	
	var ai_characters = get_tree().get_nodes_in_group("ai_character")
	for ai_char in ai_characters:
		if ai_char.get("ai_controller") != null and ai_char.ai_controller:
			ai_char.ai_controller.set_process(false)
	print("  ✓ AIControllers stopped (", ai_characters.size(), ")")
	
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.set_process(false)
			enemy.set_physics_process(false)
	print("  ✓ Enemies stopped (", enemies.size(), ")")
	
	var characters = get_tree().get_nodes_in_group("playable_character")
	for character in characters:
		if is_instance_valid(character):
			character.set_physics_process(false)
	print("  ✓ Characters stopped (", characters.size(), ")")

func start_game() -> void:
	AudioManager.play_music("game_theme", 2.0)
	if not is_active:
		return
	
	current_round = 0
	rounds_completed = 0
	player_alive = true
	total_enemies_killed = 0
	game_start_time = Time.get_ticks_msec() / 1000.0
	start_round(1)

func start_round(round_number: int) -> void:
	if not is_active:
		return
	
	current_round = round_number
	is_round_active = true
	is_break_time = false
	AudioManager.play_round_start()
	
	if current_round == boss_round:
		start_boss_round()
		return
	
	var round_time = round_duration + (duration_increase_per_round * (current_round - 1))
	time_remaining = round_time
	
	configure_spawner_for_round(current_round)
	
	if spawner:
		spawner.clear_all_enemies()
	
	spawner.start_spawning()
	
	round_timer.start(round_time)
	
	# 🆕 Sincronizar con clientes (con timestamp del servidor)
	if multiplayer.has_multiplayer_peer():
		var timestamp = Time.get_unix_time_from_system()
		_sync_round_start_to_clients(current_round, round_time, timestamp)
	
	round_started.emit(current_round)
	
	print("┌────────────────────────────────────────┐")
	print("    ROUND ", current_round, " STARTED!")
	print("    Duration: ", round_time, " seconds")
	if spawner:
		print("    Spawn Rate: ", spawner.spawn_rate)
		print("    Max Enemies: ", spawner.max_enemies)
	print("└────────────────────────────────────────┘")

func start_boss_round() -> void:
	if not is_active:
		return
		
	is_round_active = true
	
	AudioManager.play_boss_warning()
	await get_tree().create_timer(1.5).timeout

	AudioManager.play_boss_music(1, 3.0)
	
	if spawner:
		spawner.stop_spawning()
		spawner.clear_all_enemies()
	
	var boss_scene = preload("res://enemies/boss/deadline_boss.tscn")
	var boss = boss_scene.instantiate()
	
	# ==================== CÓDIGO CORREGIDO: CALCULAR POSICIÓN CENTRAL ====================
	# Obtener todos los personajes jugables
	var characters = get_tree().get_nodes_in_group("playable_character")
	var valid_positions: Array[Vector2] = []
	
	for node in characters:
		# Verificar que el nodo sea válido y sea un Character
		if not is_instance_valid(node):
			continue
			
		# Solo procesar si es un Character
		if not node is Character:
			continue
			
		var character = node as Character
		if not character.is_dead:
			valid_positions.append(character.global_position)
	
	var boss_position: Vector2
	
	if valid_positions.size() > 0:
		# Calcular promedio de posiciones
		var sum = Vector2.ZERO
		for pos in valid_positions:
			sum += pos
		boss_position = sum / valid_positions.size()
		
		# Ajustar un poco hacia arriba para mejor visibilidad
		boss_position.y -= 50
	else:
		# Fallback: usar posición predeterminada
		boss_position = Vector2(500, 300)
	
	boss.global_position = boss_position
	
	get_parent().add_child(boss)
	
	boss.death.connect(_on_boss_defeated)
	
	# 🆕 Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		_sync_boss_round_to_clients()
	
	boss_round_started.emit()
	
	print("╔═══════════════════════════════════════╗")
	print("    ⚔️  BOSS ROUND: DEADLINE! ⚔️")
	print("    Spawn at: ", boss.global_position)
	print("    Valid positions found: ", valid_positions.size())
	print("╚═══════════════════════════════════════╝")

func _on_boss_defeated() -> void:
	print("✅ Boss defeated!")
	complete_boss_round()

func complete_boss_round() -> void:
	if not is_active:
		return
	
	is_round_active = false
	
	_stop_all_game_systems()

	AudioManager.stop_boss_music(1.0)
	AudioManager.play_victory()

	await get_tree().create_timer(3.0).timeout
	AudioManager.return_to_normal_music(2.0)
	
	if spawner:
		spawner.stop_spawning()
		spawner.clear_all_enemies()
	
	# 🆕 Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		_sync_all_rounds_complete_to_clients()
	
	all_rounds_completed.emit()
	
	var time_survived = Time.get_ticks_msec() / 1000.0 - game_start_time
	
	if game_over_screen:
		game_over_screen.show_victory(total_rounds, time_survived, total_enemies_killed)
	else:
		await get_tree().create_timer(5.0).timeout
		get_tree().reload_current_scene()

func configure_spawner_for_round(round_number: int) -> void:
	if not spawner or not is_active:
		return
	
	var new_spawn_rate = base_spawn_rate + (spawn_rate_per_round * (round_number - 1))
	spawner.set_spawn_rate(new_spawn_rate)
	
	var new_max_enemies = base_max_enemies + (max_enemies_per_round * (round_number - 1))
	spawner.max_enemies = new_max_enemies

func _on_round_timer_timeout() -> void:
	if is_active:
		complete_round()

func complete_round() -> void:
	if not is_active:
		return
	AudioManager.play_round_complete()
	
	is_round_active = false
	rounds_completed += 1
	
	if spawner:
		spawner.stop_spawning()
	
	# 🆕 Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		_sync_round_complete_to_clients(current_round)
	
	round_completed.emit(current_round)
	
	if current_round >= total_rounds:
		if enable_breaks:
			start_break_time()
		else:
			start_round(boss_round)
	else:
		if enable_breaks:
			start_break_time()
		else:
			start_round(current_round + 1)

func start_break_time() -> void:
	if not is_active:
		return
	
	is_break_time = true
	
	if spawner:
		spawner.clear_all_enemies()
	
	# 🆕 Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		_sync_break_start_to_clients(break_duration)
	
	print("────────────────────────────────────────")
	print("    😴 BREAK TIME - ", break_duration, " seconds")
	print("────────────────────────────────────────")
	
	break_timer.start(break_duration)

func _on_break_timer_timeout() -> void:
	if not is_active:
		return
	
	is_break_time = false
	
	if current_round >= total_rounds:
		start_round(boss_round)
	else:
		start_round(current_round + 1)

func fail_round() -> void:
	if not is_active:
		return
	
	is_round_active = false
	if spawner:
		spawner.stop_spawning()
	
	# 🆕 Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		_sync_round_failed_to_clients(current_round)
	
	round_failed.emit(current_round)

func register_enemy_kill() -> void:
	total_enemies_killed += 1

# ==================== 🆕 HELPERS PARA SINCRONIZACIÓN ====================

func _sync_round_start_to_clients(round_num: int, duration: float, timestamp: float) -> void:
	for connected_peer in multiplayer.get_peers():
		sync_round_start.rpc_id(connected_peer, round_num, duration, timestamp)

func _sync_boss_round_to_clients() -> void:
	for connected_peer in multiplayer.get_peers():
		sync_boss_round.rpc_id(connected_peer)

func _sync_round_complete_to_clients(round_num: int) -> void:
	for connected_peer in multiplayer.get_peers():
		sync_round_complete.rpc_id(connected_peer, round_num)

func _sync_break_start_to_clients(duration: float) -> void:
	for connected_peer in multiplayer.get_peers():
		sync_break_start.rpc_id(connected_peer, duration)

func _sync_round_failed_to_clients(round_num: int) -> void:
	for connected_peer in multiplayer.get_peers():
		sync_round_failed.rpc_id(connected_peer, round_num)

func _sync_game_over_to_clients() -> void:
	for connected_peer in multiplayer.get_peers():
		sync_game_over.rpc_id(connected_peer)

func _sync_all_rounds_complete_to_clients() -> void:
	for connected_peer in multiplayer.get_peers():
		sync_all_rounds_complete.rpc_id(connected_peer)

# ==================== 🆕 RPCs CORREGIDOS ====================

@rpc("authority", "reliable")
func sync_round_start(round_number: int, duration: float, start_timestamp: float) -> void:
	current_round = round_number
	is_round_active = true
	is_break_time = false
	
	# 🆕 CRÍTICO: Calcular tiempo restante basado en timestamp del servidor
	server_round_start_time = start_timestamp
	server_round_duration = duration
	
	var current_time = Time.get_unix_time_from_system()
	var elapsed_time = current_time - server_round_start_time
	time_remaining = max(0.0, server_round_duration - elapsed_time)
	
	round_started.emit(current_round)
	
	print("Cliente: Round ", round_number, " iniciada - Duración: ", duration, "s - Restante: ", time_remaining, "s")

@rpc("authority", "reliable")
func sync_boss_round() -> void:
	current_round = boss_round
	is_round_active = true
	
	boss_round_started.emit()
	
	print("Cliente: Boss Round iniciada!")

@rpc("authority", "reliable")
func sync_round_complete(round_number: int) -> void:
	is_round_active = false
	rounds_completed += 1
	
	round_completed.emit(round_number)
	
	print("Cliente: Round ", round_number, " completada!")

@rpc("authority", "reliable")
func sync_break_start(duration: float) -> void:
	is_break_time = true
	
	print("Cliente: Break time - ", duration, "s")

@rpc("authority", "reliable")
func sync_round_failed(round_number: int) -> void:
	is_round_active = false
	
	round_failed.emit(round_number)
	
	print("Cliente: Round ", round_number, " fallida!")

@rpc("authority", "reliable")
func sync_game_over() -> void:
	player_alive = false
	game_over.emit()
	
	print("Cliente: Game Over!")

@rpc("authority", "reliable")
func sync_all_rounds_complete() -> void:
	is_round_active = false
	all_rounds_completed.emit()
	
	print("Cliente: ¡Todas las rondas completadas!")

# ==================== Getters ====================

func get_current_round() -> int:
	return current_round

func get_time_remaining() -> float:
	return time_remaining

func is_boss_round() -> bool:
	return current_round == boss_round

func get_rounds_completed() -> int:
	return rounds_completed

func get_total_rounds() -> int:
	return total_rounds
