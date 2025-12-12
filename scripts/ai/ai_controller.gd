extends Node
class_name AIController

##  AI CONTROLLER - INICIALIZACIÓN MEJORADA
## Ahora maneja correctamente el orden de inicialización

# Referencias
var controlled_character: Character = null
var update_timer: Timer = null
var navigation_agent: NavigationAgent2D = null
var path_timer: Timer = null
var downed_system: DownedSystem = null

# Estado
var is_reviving: bool = false
var revive_target: Character = null
var is_initialized: bool = false

# Configuración
@export var update_interval: float = 0.2
@export var detection_range: float = 1500.0
@export var attack_range: float = 150.0
@export var path_update_interval: float = 0.3

# Estado de navegación
var current_navigation_target: Vector2 = Vector2.ZERO
var is_navigating: bool = false
var current_target: Node2D = null
var last_decision_time: float = 0.0

func _ready() -> void:
	#  NO HACER NADA AQUÍ
	# Todo se hará en initialize()
	pass

##  INICIALIZACIÓN ROBUSTA
func initialize(character: Character) -> void:
	if is_initialized:
		push_warning("AIController already initialized for: ", character.name)
		return
	
	print(" Initializing AIController for: ", character.name)
	
	controlled_character = character
	
	#  ESPERAR A ESTAR EN EL ÁRBOL (ya deberíamos estarlo, pero por si acaso)
	if not is_inside_tree():
		print("  ├─ Waiting for tree_entered...")
		await tree_entered
	
	#  ESPERAR UN FRAME PARA QUE TODO SE ESTABILICE
	await get_tree().process_frame
	
	#  CREAR TIMERS
	_create_timers()
	
	#  CREAR NAVIGATIONAGENT2D COMO HIJO DEL CHARACTER
	_create_navigation_agent()
	
	#  BUSCAR DOWNED SYSTEM
	_find_downed_system()
	
	#  INICIAR TIMERS
	if update_timer:
		update_timer.start()
		print("  ├─ Update timer started")
	
	if path_timer:
		path_timer.start()
		print("  ├─ Path timer started")
	
	is_initialized = true
	print("  └─  AIController fully initialized")

## Crear timers
func _create_timers() -> void:
	# Update timer
	update_timer = Timer.new()
	update_timer.wait_time = update_interval
	update_timer.one_shot = false
	update_timer.timeout.connect(_on_update_timer_timeout)
	update_timer.name = "UpdateTimer"
	add_child(update_timer)
	
	# Path timer
	path_timer = Timer.new()
	path_timer.wait_time = path_update_interval
	path_timer.one_shot = false
	path_timer.timeout.connect(_on_path_timer_timeout)
	path_timer.name = "PathTimer"
	add_child(path_timer)
	
	print("  ├─ Timers created")

## Crear NavigationAgent2D
func _create_navigation_agent() -> void:
	if not controlled_character or not is_instance_valid(controlled_character):
		push_error("Cannot create NavigationAgent2D: controlled_character is invalid")
		return
	
	#  CREAR COMO HIJO DEL CHARACTER (no del AIController)
	navigation_agent = NavigationAgent2D.new()
	navigation_agent.name = "AINavigationAgent"
	
	# Configurar
	navigation_agent.path_desired_distance = 10.0
	navigation_agent.target_desired_distance = 15.0
	navigation_agent.path_max_distance = 50.0
	navigation_agent.avoidance_enabled = true
	navigation_agent.radius = 20.0
	navigation_agent.max_speed = 100.0
	
	#  AGREGAR COMO HIJO DEL CHARACTER
	controlled_character.add_child(navigation_agent)
	
	#  ESPERAR A QUE ESTÉ EN EL ÁRBOL
	if not navigation_agent.is_inside_tree():
		await navigation_agent.tree_entered
	
	#  ESPERAR OTRO FRAME
	await get_tree().process_frame
	
	print("  ├─ NavigationAgent2D created and ready")

## Buscar downed system
func _find_downed_system() -> void:
	downed_system = get_tree().get_first_node_in_group("downed_system")
	
	if downed_system:
		print("  ├─ DownedSystem found")
	else:
		print("  ├─ ⚠️ DownedSystem not found")

# ==================== 🧭 NAVEGACIÓN ====================

func navigate_to(target_position: Vector2) -> void:
	if not navigation_agent or not is_instance_valid(navigation_agent):
		return
	
	if not navigation_agent.is_inside_tree():
		return
	
	current_navigation_target = target_position
	navigation_agent.target_position = target_position
	is_navigating = true

func navigate_to_node(target: Node2D) -> void:
	if not is_instance_valid(target):
		is_navigating = false
		return
	
	navigate_to(target.global_position)

func stop_navigation() -> void:
	is_navigating = false
	current_navigation_target = Vector2.ZERO

func get_navigation_direction() -> Vector2:
	if not navigation_agent or not is_instance_valid(navigation_agent):
		return Vector2.ZERO
	
	if not is_navigating:
		return Vector2.ZERO
	
	if not controlled_character or not is_instance_valid(controlled_character):
		return Vector2.ZERO
	
	if not navigation_agent.is_inside_tree():
		return Vector2.ZERO
	
	if navigation_agent.is_navigation_finished():
		return Vector2.ZERO
	
	var next_point = navigation_agent.get_next_path_position()
	var direction = (next_point - controlled_character.global_position).normalized()
	
	return direction

func _on_path_timer_timeout() -> void:
	if not is_navigating or current_navigation_target == Vector2.ZERO:
		return
	
	if not navigation_agent or not is_instance_valid(navigation_agent):
		return
	
	if not navigation_agent.is_inside_tree():
		return
	
	navigation_agent.target_position = current_navigation_target

# ====================  MÉTODOS ABSTRACTOS ====================

func get_movement_direction() -> Vector2:
	push_warning("get_movement_direction() not implemented in ", get_class())
	return Vector2.ZERO

func should_attack() -> bool:
	push_warning("should_attack() not implemented in ", get_class())
	return false

func get_attack_target() -> Node2D:
	push_warning("get_attack_target() not implemented in ", get_class())
	return null

func update_ai_logic() -> void:
	pass

# ====================  UTILIDADES ====================
## Método para reinicializar después de cambio de nivel
func reinitialize_after_level_change() -> void:
	print("🔄 Reinicializando AIController después de cambio de nivel")
	
	# 1. Detener navegación actual
	stop_navigation()
	
	# 2. Resetear estados
	is_navigating = false
	current_navigation_target = Vector2.ZERO
	current_target = null
	
	# 3. Reiniciar timers
	if update_timer:
		update_timer.stop()
		update_timer.start()
	
	if path_timer:
		path_timer.stop()
		path_timer.start()
	
	# 4. Forzar nueva decisión
	if update_timer:
		update_timer.emit_signal("timeout")
	
	print("✅ AIController reinicializado")
func find_nearest_enemy() -> Enemy:
	if not controlled_character:
		return null
	
	var enemies = get_tree().get_nodes_in_group("enemies")
	
	# DEBUG: Mostrar todos los enemigos encontrados
	print("🔍 Buscando enemigos. Total en grupo 'enemies': ", enemies.size())
	for enemy in enemies:
		# Se usa is_instance_valid() para asegurar que el objeto no ha sido liberado
		if is_instance_valid(enemy):
			var name = enemy.name
			var is_boss = enemy.is_in_group("boss")
			print("	- ", name, " | Boss: ", is_boss, " | Pos: ", enemy.global_position)
		else:
			print("	- INVALID_INSTANCE")
	
	if enemies.is_empty():
		return null
	
	var nearest: Enemy = null
	var min_distance: float = INF
	
	for enemy in enemies:
		# Filtra enemigos inválidos, no son del tipo Enemy, o están muertos
		if not enemy is Enemy or not is_instance_valid(enemy) or (enemy.has_method("is_dead") and enemy.is_dead):
			continue
		
		var distance = controlled_character.global_position.distance_to(enemy.global_position)
		
		# Comprueba si está dentro del rango y es el más cercano hasta ahora
		if distance <= detection_range and distance < min_distance:
			min_distance = distance
			nearest = enemy
	
	if nearest:
		print("🎯 Enemigo más cercano encontrado: ", nearest.name, 
			  " | Distancia: ", min_distance, 
			  " | Rango detección: ", detection_range)
	else:
		print("❌ No se encontró enemigo en rango (detection_range = ", detection_range, ")")
	
	return nearest

func find_nearest_ally() -> Character:
	if not controlled_character:
		return null
	
	var allies = get_tree().get_nodes_in_group("playable_character")
	if allies.is_empty():
		return null
	
	var nearest: Character = null
	var min_distance: float = INF
	
	for ally in allies:
		if not ally is Character or not is_instance_valid(ally) or ally == controlled_character:
			continue
		
		var distance = controlled_character.global_position.distance_to(ally.global_position)
		
		if distance < min_distance:
			min_distance = distance
			nearest = ally
	
	return nearest

func find_weakest_ally() -> Character:
	if not controlled_character:
		return null
	
	var allies = get_tree().get_nodes_in_group("playable_character")
	if allies.is_empty():
		return null
	
	var weakest: Character = null
	var lowest_hp_percent: float = 1.0
	
	for ally in allies:
		if not ally is Character or not is_instance_valid(ally):
			continue
		
		if not ally.combat_stats:
			continue
		
		var hp_percent = float(ally.current_hp) / float(ally.combat_stats.max_hp)
		
		if hp_percent < 1.0 and hp_percent < lowest_hp_percent:
			lowest_hp_percent = hp_percent
			weakest = ally
	
	return weakest

func get_allies_in_range(range_distance: float) -> Array[Character]:
	var result: Array[Character] = []
	
	if not controlled_character:
		return result
	
	var allies = get_tree().get_nodes_in_group("playable_character")
	
	for ally in allies:
		if not ally is Character or not is_instance_valid(ally) or ally == controlled_character:
			continue
		
		var distance = controlled_character.global_position.distance_to(ally.global_position)
		
		if distance <= range_distance:
			result.append(ally)
	
	return result

func get_enemies_in_range(range_distance: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	
	if not controlled_character:
		return result
	
	var enemies = get_tree().get_nodes_in_group("enemies")
	
	for enemy in enemies:
		if not enemy is Enemy or not is_instance_valid(enemy) or enemy.is_dead:
			continue
		
		var distance = controlled_character.global_position.distance_to(enemy.global_position)
		
		if distance <= range_distance:
			result.append(enemy)
	
	return result

func get_direction_to(target: Node2D) -> Vector2:
	if not controlled_character or not is_instance_valid(target):
		return Vector2.ZERO
	
	return (target.global_position - controlled_character.global_position).normalized()

func get_direction_to_position(target_pos: Vector2) -> Vector2:
	if not controlled_character:
		return Vector2.ZERO
	
	navigate_to(target_pos)
	return get_navigation_direction()

func has_line_of_sight(target: Node2D) -> bool:
	if not controlled_character or not is_instance_valid(target):
		return false
	
	var space_state = controlled_character.get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(
		controlled_character.global_position,
		target.global_position
	)
	query.exclude = [controlled_character]
	query.collision_mask = 1
	
	var result = space_state.intersect_ray(query)
	
	return result.is_empty() or result.collider == target

# ====================  DOWNED SYSTEM ====================

func find_nearest_downed_ally() -> Character:
	if not downed_system or not downed_system.config.enable_downed_system:
		return null
	
	if not downed_system.config.ai_revive_allies:
		return null
	
	var downed_allies = downed_system.get_all_downed_characters()
	
	if downed_allies.is_empty():
		return null
	
	var nearest: Character = null
	var min_distance: float = INF
	
	for ally in downed_allies:
		if not is_instance_valid(ally) or ally == controlled_character:
			continue
		
		var distance = controlled_character.global_position.distance_to(ally.global_position)
		
		if distance <= downed_system.config.ai_detection_range and distance < min_distance:
			min_distance = distance
			nearest = ally
	
	return nearest

func should_revive_ally() -> bool:
	return false

func has_enemies_nearby_preventing_revive() -> bool:
	if not downed_system or not downed_system.config.ai_abort_revive_if_enemies_near:
		return false
	
	var enemies = get_enemies_in_range(downed_system.config.ai_abort_distance)
	return not enemies.is_empty()

func get_revive_priority() -> int:
	return 0

# ====================  CALLBACKS ====================

func _on_update_timer_timeout() -> void:
	if not is_initialized:
		return
	
	update_ai_logic()
	last_decision_time = Time.get_ticks_msec() / 1000.0

# ==================== 🧹 LIMPIEZA ====================

func _exit_tree() -> void:
	if update_timer:
		update_timer.stop()
		update_timer.queue_free()
	
	if path_timer:
		path_timer.stop()
		path_timer.queue_free()
	
	# NavigationAgent2D se limpia automáticamente (es hijo del Character)
