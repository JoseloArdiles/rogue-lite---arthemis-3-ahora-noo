extends Node2D
class_name EnemySpawner

## Sistema de generación de enemigos con escalado de dificultad

# Escenas de enemigos disponibles
## Array de escenas de enemigos que pueden ser spawneadas aleatoriamente
@export var enemy_scenes: Array[PackedScene] = []

# Configuración de spawn
@export_group("Spawn Settings")
## Tasa inicial de spawn en enemigos por segundo
@export var spawn_rate: float = 2.0

## Número máximo de enemigos activos simultáneamente
@export var max_enemies: int = 50

## Si el sistema de spawn está activado
@export var spawn_enabled: bool = true

# Distancia desde el borde de la pantalla
@export_group("Spawn Area")
## Margen adicional fuera de la pantalla donde spawnear enemigos (en píxeles)
@export var spawn_margin: float = Constants.SPAWNING.spawn_margin

## Distancia mínima del jugador para spawnear enemigos (en píxeles)
@export var min_distance_from_player: float = Constants.SPAWNING.min_distance_from_player

# Dificultad progresiva
@export_group("Difficulty Scaling")
## Habilitar aumento automático de dificultad con el tiempo
@export var enable_difficulty_scaling: bool = true

## Incremento de spawn rate cada minuto (enemigos/segundo)
@export var spawn_rate_increase: float = 0.1

## Tasa máxima de spawn permitida (enemigos/segundo)
@export var max_spawn_rate: float = 10.0

# Referencias
@onready var spawn_timer: Timer = $SpawnTimer
@onready var difficulty_timer: Timer = $DifficultyTimer
var active_character: Character = null
var camera: Camera2D = null

# Variables internas
var enemies_spawned: int = 0
var current_enemies: Array[Node2D] = []
var current_spawn_rate: float = 0.0

# Variables para reintentos
var character_search_attempts: int = 0
var max_search_attempts: int = 20

#  CRÍTICO: Variable para controlar si este spawner está activo
var is_active: bool = false

func _ready() -> void:
	add_to_group("enemy_spawner")
	
	#  CRÍTICO: Solo activar en servidor o single player
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			is_active = true
			print("EnemySpawner: ACTIVE (Server)")
		else:
			is_active = false
			set_process(false)
			print("EnemySpawner: DISABLED (Client)")
			return
	else:
		is_active = true
		print("EnemySpawner: ACTIVE (Single Player)")
	
	# Encontrar la cámara
	camera = get_viewport().get_camera_2d()
	
	# Configurar timer de spawn
	if not spawn_timer:
		spawn_timer = Timer.new()
		add_child(spawn_timer)
		spawn_timer.name = "SpawnTimer"
	
	spawn_timer.one_shot = false
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	
	# Configurar timer de dificultad
	if not difficulty_timer:
		difficulty_timer = Timer.new()
		add_child(difficulty_timer)
		difficulty_timer.name = "DifficultyTimer"
	
	difficulty_timer.wait_time = 60.0
	difficulty_timer.one_shot = false
	difficulty_timer.timeout.connect(_on_difficulty_timer_timeout)
	
	# Inicializar
	current_spawn_rate = Constants.SPAWNING.base_spawn_rate
	update_spawn_rate()
	
	# Buscar personaje con reintentos
	call_deferred("_find_active_character_with_retry")

func _find_active_character_with_retry() -> void:
	# Solo si estamos activos
	if not is_active:
		return
	
	await get_tree().create_timer(1.0).timeout
	
	while character_search_attempts < max_search_attempts:
		_find_active_character()
		
		if active_character and is_instance_valid(active_character):
			print("EnemySpawner: Character found after ", character_search_attempts, " attempts")
			
			# Iniciar timers ahora que encontramos el personaje
			if spawn_enabled:
				spawn_timer.start()
				if enable_difficulty_scaling:
					difficulty_timer.start()
			
			return
		
		character_search_attempts += 1
		await get_tree().create_timer(0.5).timeout
	
	push_error("EnemySpawner: No se pudo encontrar el personaje después de ", max_search_attempts, " intentos")

func _find_active_character() -> void:
	# Primero: Usar PlayerManager
	if has_node("/root/PlayerManager"):
		var player_manager = get_node("/root/PlayerManager")
		active_character = player_manager.get_active_character()
		
		if active_character and is_instance_valid(active_character):
			print("EnemySpawner: Found character via PlayerManager: ", active_character.name)
			return
	
	# Segundo: Buscar en grupo
	var characters = get_tree().get_nodes_in_group("playable_character")
	
	if not characters.is_empty():
		if multiplayer.has_multiplayer_peer():
			# En multiplayer, buscar cualquier personaje (el servidor necesita un objetivo)
			for c in characters:
				if c is Character and not c.is_dead:
					active_character = c
					print("EnemySpawner: Found character: ", c.name)
					return
		else:
			# Single player
			if characters[0] is Character:
				active_character = characters[0]
				print("EnemySpawner: Found character in single player: ", active_character.name)
				return
	
	if character_search_attempts % 5 == 0:
		print("EnemySpawner: Character not found yet (attempt ", character_search_attempts, ")")

func _process(_delta: float) -> void:
	# Solo procesar si estamos activos
	if not is_active:
		return
	
	# Limpiar enemigos muertos
	current_enemies = current_enemies.filter(func(enemy): return is_instance_valid(enemy))
	
	# Re-encontrar personaje si se perdió
	if not is_instance_valid(active_character):
		if character_search_attempts < max_search_attempts:
			call_deferred("_find_active_character")

func _on_spawn_timer_timeout() -> void:
	if not is_active:
		return
	
	if not active_character or not is_instance_valid(active_character):
		return
	
	if spawn_enabled and current_enemies.size() < max_enemies:
		spawn_enemy()

func _on_difficulty_timer_timeout() -> void:
	if not is_active:
		return
	
	if enable_difficulty_scaling:
		increase_difficulty()

#  FUNCIÓN spawn_enemy CORREGIDA
func spawn_enemy() -> void:
	# Solo el servidor o single player puede spawnear
	if not is_active:
		return
	
	if enemy_scenes.is_empty():
		push_error("EnemySpawner: No hay escenas de enemigos asignadas")
		return
	
	# Verificar personaje activo
	if not active_character or not is_instance_valid(active_character):
		print("EnemySpawner: Cannot spawn - no valid character")
		return
	
	# Seleccionar enemigo aleatorio
	var enemy_scene = enemy_scenes[randi() % enemy_scenes.size()]
	var enemy = enemy_scene.instantiate()
	
	# Calcular posición de spawn
	var spawn_pos = get_random_spawn_position()
	
	# Verificar distancia del personaje
	var attempts = 0
	while spawn_pos.distance_to(active_character.global_position) < min_distance_from_player and attempts < 10:
		spawn_pos = get_random_spawn_position()
		attempts += 1
	
	enemy.global_position = spawn_pos
	
	# Asignar nombre único
	var enemy_id = "enemy_" + str(enemies_spawned)
	enemy.name = enemy_id
	
	# Agregar al mundo
	get_parent().add_child(enemy, true)
	
	# Agregar a la lista
	current_enemies.append(enemy)
	enemies_spawned += 1
	
	if enemies_spawned % 10 == 0:
		print("EnemySpawner: ", enemies_spawned, " enemies spawned | Active: ", current_enemies.size())

func get_random_spawn_position() -> Vector2:
	var viewport_size = get_viewport_rect().size
	var camera_pos = Vector2.ZERO
	
	if camera:
		camera_pos = camera.global_position
	elif active_character:
		camera_pos = active_character.global_position
	
	var half_viewport = viewport_size / 2
	var spawn_area_min = camera_pos - half_viewport - Vector2(spawn_margin, spawn_margin)
	var spawn_area_max = camera_pos + half_viewport + Vector2(spawn_margin, spawn_margin)
	
	var side = randi() % 4
	var spawn_pos = Vector2.ZERO
	
	match side:
		0:  # Arriba
			spawn_pos = Vector2(
				randf_range(spawn_area_min.x, spawn_area_max.x),
				spawn_area_min.y
			)
		1:  # Derecha
			spawn_pos = Vector2(
				spawn_area_max.x,
				randf_range(spawn_area_min.y, spawn_area_max.y)
			)
		2:  # Abajo
			spawn_pos = Vector2(
				randf_range(spawn_area_min.x, spawn_area_max.x),
				spawn_area_max.y
			)
		3:  # Izquierda
			spawn_pos = Vector2(
				spawn_area_min.x,
				randf_range(spawn_area_min.y, spawn_area_max.y)
			)
	
	return spawn_pos

func update_spawn_rate() -> void:
	if not is_active:
		return
	
	if spawn_timer:
		spawn_timer.wait_time = 1.0 / current_spawn_rate
		print("Spawn rate updated: ", current_spawn_rate, " enemies/sec")

func increase_difficulty() -> void:
	if not is_active:
		return
	
	if current_spawn_rate < max_spawn_rate:
		current_spawn_rate = min(current_spawn_rate + spawn_rate_increase, max_spawn_rate)
		update_spawn_rate()
		print("Difficulty increased! New spawn rate: ", current_spawn_rate)

# Métodos públicos
func start_spawning() -> void:
	if not is_active:
		return
	
	spawn_enabled = true
	
	if active_character and is_instance_valid(active_character):
		if spawn_timer:
			spawn_timer.start()
		if enable_difficulty_scaling and difficulty_timer:
			difficulty_timer.start()
		print("EnemySpawner: Spawning started")
	else:
		print("EnemySpawner: Waiting for character before starting spawn...")

func stop_spawning() -> void:
	if not is_active:
		return
	
	spawn_enabled = false
	if spawn_timer:
		spawn_timer.stop()
	if difficulty_timer:
		difficulty_timer.stop()
	print("EnemySpawner: Spawning stopped")

func clear_all_enemies() -> void:
	if not is_active:
		return
	
	for enemy in current_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	current_enemies.clear()
	print("All enemies cleared")

func set_spawn_rate(new_rate: float) -> void:
	if not is_active:
		return
	
	current_spawn_rate = clamp(new_rate, 0.1, max_spawn_rate)
	update_spawn_rate()

func get_enemy_count() -> int:
	return current_enemies.size()

# Debug
func _input(event: InputEvent) -> void:
	if not is_active:
		return
	
	# F1 para spawnear manualmente
	if event.is_action_pressed("ui_home"):
		if active_character and is_instance_valid(active_character):
			spawn_enemy()
		else:
			print("Cannot spawn - no valid character")
	
	# F2 para limpiar enemigos
	if event.is_action_pressed("ui_end"):
		clear_all_enemies()
