extends Node
class_name RoundManager

# Señales para comunicar eventos
signal round_started(round_number: int)
signal round_completed(round_number: int)
signal round_failed(round_number: int)
signal boss_round_started()
signal all_rounds_completed()
signal game_over()

# Configuración de rondas
@export_group("Round Settings")
## Número total de rondas normales antes del boss
@export var total_rounds: int = 10

## Número de ronda en la que aparece el boss (después de las normales)
@export var boss_round: int = 11

## Duración base de cada ronda en segundos
@export var round_duration: float = 60.0

# Escalado de dificultad por ronda
@export_group("Difficulty Scaling")
## Tasa de spawn inicial (enemigos por segundo)
@export var base_spawn_rate: float = 2.0

## Incremento de spawn rate por cada ronda
@export var spawn_rate_per_round: float = 0.5

## Número máximo inicial de enemigos simultáneos
@export var base_max_enemies: int = 20

## Incremento de máximo de enemigos por cada ronda
@export var max_enemies_per_round: int = 5

## Incremento de duración de ronda por cada nivel (en segundos)
@export var duration_increase_per_round: float = 5.0

# Configuración de enemigos por ronda
@export_group("Enemy Types")
## Rondas en las que se desbloquean nuevos tipos de enemigos
@export var enemy_unlock_rounds: Array[int] = [1, 3, 5, 7]

# Configuración de Boss
@export_group("Boss Settings")
## Si el boss está disponible para spawneo
@export var boss_available: bool = false

## Tiempo límite para derrotar al boss (0 = sin límite)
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
## Duración del descanso entre rondas en segundos
@export var break_duration: float = 10.0

## Habilitar descansos entre rondas
@export var enable_breaks: bool = true

var is_active: bool = false

# Variables para detectar muerte del jugador
var player_alive: bool = true
var active_character: Character = null
var character_setup_complete: bool = false

# Estadísticas del juego
var game_start_time: float = 0.0
var total_enemies_killed: int = 0
var server_round_start_time: float = 0.0
var server_round_duration: float = 0.0

func _ready() -> void:
	#  CRÍTICO: Solo activar en servidor o single player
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
	
	var main_scene = get_tree().current_scene
	if main_scene and main_scene.has_signal("character_spawned"):
		main_scene.character_spawned.connect(_on_character_spawned)
		print("RoundManager:  Connected to character_spawned signal")
	else:
		push_error("RoundManager: ❌ Main scene has no character_spawned signal!")
	
	print("RoundManager initialized (Active: ", is_active, ") - Total rounds: ", total_rounds, " + Boss round")

#  Búsqueda retrasada como fallback
func _delayed_character_search() -> void:
	await get_tree().create_timer(2.0).timeout
	
	if not active_character:
		print("⚠️ RoundManager: Signal failed, searching manually...")
		_connect_to_player()
		
		
func _on_character_spawned(character: Character) -> void:
	print("═══════════════════════════════════════")
	print("🎯 RoundManager: character_spawned signal received")
	print("   Name: ", character.name)
	print("   Type: ", character.get_class())
	print("   Is AI: ", character.is_in_group("ai_character"))
	print("   Is valid: ", is_instance_valid(character))
	print("   In tree: ", character.is_inside_tree())
	print("═══════════════════════════════════════")
	
	#  Permitir reemplazo si el anterior murió
	if active_character and is_instance_valid(active_character):
		if not active_character.is_dead:
			print("   → Already has valid character, ignoring")
			return
		else:
			print("   → Previous character is dead, replacing")
	
	#  Verificar si es el personaje correcto
	var is_target_char = false
	
	if multiplayer.has_multiplayer_peer():
		var local_id = multiplayer.get_unique_id()
		is_target_char = (character.name == str(local_id))
		print("   → Multiplayer check: ", character.name, " vs ", local_id, " = ", is_target_char)
	else:
		# Single player: primer personaje NO-IA
		is_target_char = not character.is_in_group("ai_character")
		print("   → Single player check: not AI = ", is_target_char)
	
	if not is_target_char:
		print("   ❌ Not target character, ignoring")
		return
	
	#  ASIGNACIÓN
	active_character = character
	character_setup_complete = true
	player_alive = true
	
	print("    ASSIGNING as active_character")
	
	#  CONECTAR SEÑAL DE MUERTE
	if active_character.death.is_connected(_on_player_died):
		print("   → Death signal already connected")
	else:
		active_character.death.connect(_on_player_died)
		print("   → Death signal connected")
	
	print("═══════════════════════════════════════")
	print(" RoundManager: CONNECTED to player")
	print("   Name: ", active_character.name)
	print("   HP: ", active_character.current_hp, "/", active_character.combat_stats.max_hp)
	print("═══════════════════════════════════════")
		
func _connect_to_player() -> void:
	print("⚠️ RoundManager: Fallback _connect_to_player() called")
	
	if active_character and is_instance_valid(active_character):
		if not active_character.is_dead:
			print("   → Already connected to valid character")
			return
	
	if character_setup_complete:
		print("   → Setup already complete")
		return
	
	# Esperar más tiempo
	await get_tree().create_timer(1.0).timeout
	
	print("   → Manual search for player character...")
	
	# Usar PlayerManager si está disponible
	if has_node("/root/PlayerManager"):
		var player_manager = get_node("/root/PlayerManager")
		active_character = player_manager.get_active_character()
		
		if active_character:
			print("    Found via PlayerManager: ", active_character.name)
	
	# Fallback: buscar en grupo playable_character
	if not active_character:
		var characters = get_tree().get_nodes_in_group("playable_character")
		print("   → Found ", characters.size(), " characters in group")
		
		for c in characters:
			print("      - Checking: ", c.name, " (AI: ", c.is_in_group("ai_character"), ")")
			
			if multiplayer.has_multiplayer_peer():
				var local_id = multiplayer.get_unique_id()
				if c.name == str(local_id):
					active_character = c
					print("    Found via multiplayer ID match")
					break
			else:
				# Single player: primer NO-IA
				if not c.is_in_group("ai_character"):
					active_character = c
					print("    Found via single player search")
					break
	
	# Configurar si se encontró
	if active_character and is_instance_valid(active_character):
		character_setup_complete = true
		player_alive = true
		
		# Conectar señal de muerte
		if not active_character.death.is_connected(_on_player_died):
			active_character.death.connect(_on_player_died)
		
		print(" RoundManager: Conectado al personaje: ", active_character.name)
	else:
		push_error("❌ RoundManager: FAILED to find player character")

#  Debug helper
func _debug_print_tree(node: Node, indent: int = 0) -> void:
	var prefix = ""
	for i in indent:
		prefix += "  "
	
	var info = prefix + "- " + node.name + " (" + node.get_class() + ")"
	
	if node is Character:
		info += " [Character, HP: " + str(node.current_hp) + "]"
		if node.is_in_group("playable_character"):
			info += " [PLAYABLE]"
		if node.is_in_group("ai_character"):
			info += " [AI]"
	
	print(info)
	
	for child in node.get_children():
		_debug_print_tree(child, indent + 1)

func _process(_delta: float) -> void:
	# Solo procesar en servidor/single player
	if not is_active:
		return
	
	if is_round_active:
		time_remaining = round_timer.time_left
		check_player_status()

func check_player_status() -> void:
	if not active_character or not is_instance_valid(active_character):
		# Intentar re-encontrar el personaje
		if has_node("/root/PlayerManager"):
			var player_manager = get_node("/root/PlayerManager")
			active_character = player_manager.get_active_character()
		
		if not active_character:
			var characters = get_tree().get_nodes_in_group("playable_character")
			if not characters.is_empty():
				active_character = characters[0]
	
	#  CRÍTICO: Verificar TAMBIÉN si está derribado
	if active_character:
		var downed_sys = get_tree().get_first_node_in_group("downed_system")
		
		# Solo considerar muerto si está muerto Y NO está derribado
		if active_character.is_dead and player_alive:
			if downed_sys and downed_sys.is_character_downed(active_character):
				print("RoundManager: Player is downed but not dead, continuing")
				return
			
			player_alive = false
			_on_player_died()

func _on_player_died() -> void:
	print("RoundManager: ¡Jugador ha muerto!")
	
	# Detener la ronda actual
	if is_round_active:
		fail_round()
	
	# Emitir señal de game over
	game_over.emit()
	
	# Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		rpc("sync_game_over")
	
	# Calcular estadísticas
	var time_survived = Time.get_ticks_msec() / 1000.0 - game_start_time
	
	# Mostrar pantalla de Game Over
	if game_over_screen:
		game_over_screen.show_game_over(current_round, time_survived, total_enemies_killed)
	else:
		await get_tree().create_timer(3.0).timeout
		get_tree().reload_current_scene()

func start_game() -> void:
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
	
	# Verificar si es la ronda del jefe
	if current_round == boss_round:
		start_boss_round()
		return
	
	# Calcular duración de la ronda
	var round_time = round_duration + (duration_increase_per_round * (current_round - 1))
	time_remaining = round_time
	
	# Configurar spawner según la ronda
	configure_spawner_for_round(current_round)
	
	# Limpiar enemigos de la ronda anterior
	if spawner:
		spawner.clear_all_enemies()
	
	# Iniciar spawner
	spawner.start_spawning()
	
	# Iniciar timer de ronda
	round_timer.start(round_time)
	
	# Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		var timestamp = Time.get_unix_time_from_system()
		sync_round_start.rpc(current_round, round_time, timestamp)
	
	# Emitir señal
	round_started.emit(current_round)
	
	print("┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓")
	print("    ROUND ", current_round, " STARTED!")
	print("    Duration: ", round_time, " seconds")
	if spawner:
		print("    Spawn Rate: ", spawner.spawn_rate)
		print("    Max Enemies: ", spawner.max_enemies)
	print("┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛")

func start_boss_round() -> void:
	if not is_active:
		return
	
	is_round_active = true
	
	# Detener spawner normal
	if spawner:
		spawner.stop_spawning()
		spawner.clear_all_enemies()
	
	#  Spawnear Deadline
	var boss_scene = preload("res://enemies/boss/deadline_boss.tscn")
	var boss = boss_scene.instantiate()
	
	# Buscar spawn point del boss (opcional)
	var boss_spawn = get_tree().get_first_node_in_group("boss_spawn")
	if boss_spawn:
		boss.global_position = boss_spawn.global_position
	else:
		boss.global_position = Vector2(500, 300)  # Posición por defecto
	
	get_parent().add_child(boss)
	
	# Conectar señal de muerte del boss
	boss.death.connect(_on_boss_defeated)
	
	# Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		sync_boss_round.rpc()
	
	boss_round_started.emit()
	
	print("╔════════════════════════════════════════╗")
	print("    ⚔️  BOSS ROUND: DEADLINE! ⚔️")
	print("╚════════════════════════════════════════╝")

func _on_boss_defeated() -> void:
	print(" Boss defeated!")
	complete_boss_round()

func complete_boss_round() -> void:
	if not is_active:
		return
	
	is_round_active = false
	
	# Detener spawner
	if spawner:
		spawner.stop_spawning()
		spawner.clear_all_enemies()
	
	# Sincronizar con clientes
	if multiplayer.has_multiplayer_peer():
		sync_all_rounds_complete.rpc()
	
	# Emitir señal
	all_rounds_completed.emit()
	
	print("┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓")
	print("    🎉 ¡TODAS LAS RONDAS COMPLETADAS!")
	print("    ¡VICTORIA!")
	print("┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛")
	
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
	
	is_round_active = false
	rounds_completed += 1
	
	if spawner:
		spawner.stop_spawning()
	
	if multiplayer.has_multiplayer_peer():
		sync_round_complete.rpc(current_round)
	
	round_completed.emit(current_round)
	
	print("┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓")
	print("    ROUND ", current_round, " COMPLETED!")
	print("    Rounds completed: ", rounds_completed, "/", total_rounds)
	print("┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛")
	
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
	
	if multiplayer.has_multiplayer_peer():
		sync_break_start.rpc(break_duration)
	
	print("────────────────────────────────────────────────────────────")
	print("    😴 BREAK TIME - ", break_duration, " seconds")
	print("────────────────────────────────────────────────────────────")
	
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
	
	if multiplayer.has_multiplayer_peer():
		sync_round_failed.rpc(current_round)
	
	round_failed.emit(current_round)
	
	print("┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓")
	print("    ☠️  ROUND ", current_round, " FAILED!")
	print("┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛")

func skip_to_round(round_number: int) -> void:
	if not is_active:
		return
	
	if round_number < 1 or round_number > boss_round:
		push_error("Invalid round number: ", round_number)
		return
	
	if is_round_active:
		round_timer.stop()
		if spawner:
			spawner.stop_spawning()
	
	start_round(round_number)

# ==================== RPCs para sincronización ====================

@rpc("authority", "call_local")
func sync_round_start(round_number: int, duration: float, start_timestamp: float) -> void:
	current_round = round_number
	is_round_active = true
	is_break_time = false
	time_remaining = duration
	
	server_round_start_time = start_timestamp
	server_round_duration = duration
	
	round_started.emit(current_round)
	
	print("Cliente: Round ", round_number, " iniciada - Duración: ", duration, "s")

@rpc("authority", "call_local")
func sync_boss_round() -> void:
	current_round = boss_round
	is_round_active = true
	
	boss_round_started.emit()
	
	print("Cliente: Boss Round iniciada!")

@rpc("authority", "call_local")
func sync_round_complete(round_number: int) -> void:
	is_round_active = false
	rounds_completed += 1
	
	round_completed.emit(round_number)
	
	print("Cliente: Round ", round_number, " completada!")

@rpc("authority", "call_local")
func sync_break_start(duration: float) -> void:
	is_break_time = true
	
	print("Cliente: Break time - ", duration, "s")

@rpc("authority", "call_local")
func sync_round_failed(round_number: int) -> void:
	is_round_active = false
	
	round_failed.emit(round_number)
	
	print("Cliente: Round ", round_number, " fallida!")

@rpc("authority", "call_local")
func sync_game_over() -> void:
	player_alive = false
	game_over.emit()
	
	print("Cliente: Game Over!")

@rpc("authority", "call_local")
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

func register_enemy_kill() -> void:
	total_enemies_killed += 1

# Debug (solo servidor)
func _input(event: InputEvent) -> void:
	if not is_active:
		return
	
	if event.is_action_pressed("ui_page_up"):
		start_game()
	
	if event.is_action_pressed("ui_page_down"):
		if is_round_active:
			complete_round()
	
	if event.is_action_pressed("toggle_b"):
		skip_to_round(boss_round)
