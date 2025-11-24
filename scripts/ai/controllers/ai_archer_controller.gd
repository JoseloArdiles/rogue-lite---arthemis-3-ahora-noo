extends AIController
class_name AIArcherController

## Controlador de IA para Archer
## Comportamiento: Mantiene distancia, ataca desde lejos
## Realiza kiting (retroceder mientras dispara)

# Configuración específica del Archer
## Distancia óptima del enemigo para atacar en píxeles
@export var optimal_distance: float = 300.0

## Distancia mínima segura antes de retroceder en píxeles
@export var min_safe_distance: float = 150.0

## Rango máximo de ataque con el arco en píxeles
@export var max_attack_range: float = 400.0

## Distancia a la que se activa el comportamiento de kiting en píxeles
@export var kiting_distance: float = 200.0

# Estado interno
enum ArcherState {
	IDLE,
	POSITION,
	ATTACK,
	KITE,
	REVIVE_ALLY  
}

var current_state: ArcherState = ArcherState.IDLE
var last_attack_time: float = 0.0
var attack_cooldown: float = 0.5  # Cooldown entre ataques
var kite_direction: Vector2 = Vector2.ZERO

func _ready() -> void:
	super._ready()
	attack_range = max_attack_range
	detection_range = max_attack_range

## Actualizar lógica de decisión del Archer
func update_ai_logic() -> void:
	if downed_system and downed_system.config.ai_revive_allies:
		var downed_ally = find_nearest_downed_ally()
		
		if downed_ally:
			var distance_to_ally = controlled_character.global_position.distance_to(downed_ally.global_position)
			
			# Archer solo revive si NO hay enemigos cerca (es cauteloso)
			var enemies_nearby = get_enemies_in_range(downed_system.config.ai_abort_distance)
			
			if enemies_nearby.is_empty():
				# Seguro para revivir
				current_state = ArcherState.REVIVE_ALLY
				current_target = downed_ally
				
				if distance_to_ally <= downed_system.config.revive_distance:
					stop_navigation()
				else:
					navigate_to_node(downed_ally)
				
				print("Archer reviving (safe): ", downed_ally.name)
				return	
	
	if not controlled_character or not is_instance_valid(controlled_character):
		return
	
	var nearest_enemy = find_nearest_enemy()
	
	if not nearest_enemy:
		current_state = ArcherState.IDLE
		current_target = null
		stop_navigation()
		return
	
	var distance_to_enemy = controlled_character.global_position.distance_to(nearest_enemy.global_position)
	current_target = nearest_enemy
	
	# Decidir estado según distancia
	if distance_to_enemy < min_safe_distance:
		# Muy cerca - retroceder (kiting) usando pathfinding
		current_state = ArcherState.KITE
		# Calcular posición de escape
		var escape_pos = calculate_escape_position(nearest_enemy)
		navigate_to(escape_pos)
	elif distance_to_enemy > max_attack_range:
		# Muy lejos - acercarse usando pathfinding
		current_state = ArcherState.POSITION
		navigate_to_node(nearest_enemy)
	elif distance_to_enemy > optimal_distance:
		# Algo lejos - posicionarse mejor
		current_state = ArcherState.POSITION
		var optimal_pos = calculate_optimal_position(nearest_enemy)
		navigate_to(optimal_pos)
	else:
		# Distancia óptima - atacar (dejar de navegar)
		current_state = ArcherState.ATTACK
		stop_navigation()

## Obtener dirección de movimiento
func get_movement_direction() -> Vector2:
	if not controlled_character or not is_instance_valid(controlled_character):
		return Vector2.ZERO
	
	match current_state:
		ArcherState.IDLE:
			# Seguir al grupo de aliados usando pathfinding
			var center = get_ally_center_position()
			if center != Vector2.ZERO:
				var distance_to_center = controlled_character.global_position.distance_to(center)
				if distance_to_center > 150.0:
					navigate_to(center)
					return get_navigation_direction()
			return Vector2.ZERO
		
		ArcherState.POSITION:
			return get_navigation_direction()
		
		ArcherState.ATTACK:
			# Permanecer relativamente quieto mientras ataca
			# Pequeños ajustes de posición SIN pathfinding
			if is_instance_valid(current_target):
				var distance_to_target = controlled_character.global_position.distance_to(current_target.global_position)
				
				if distance_to_target < optimal_distance * 0.9:
					# Retroceder levemente
					return -get_direction_to(current_target) * 0.3
				elif distance_to_target > optimal_distance * 1.1:
					# Avanzar levemente
					return get_direction_to(current_target) * 0.3
			return Vector2.ZERO
		
		ArcherState.KITE:
			return get_navigation_direction()
		ArcherState.REVIVE_ALLY:
			if is_instance_valid(current_target):
				return get_navigation_direction()
			return Vector2.ZERO	
	return Vector2.ZERO

## Determinar si debe atacar
func should_attack() -> bool:
	# Verificar cooldown
	var current_time = Time.get_ticks_msec() / 1000.0
	if current_time - last_attack_time < attack_cooldown:
		return false
	
	# Solo atacar en estados ATTACK o KITE
	if current_state != ArcherState.ATTACK and current_state != ArcherState.KITE:
		return false
	
	if not is_instance_valid(current_target):
		return false
	
	var distance_to_target = controlled_character.global_position.distance_to(current_target.global_position)
	
	# Atacar si está en rango y hay línea de visión
	if distance_to_target <= max_attack_range and has_line_of_sight(current_target):
		last_attack_time = current_time
		return true
	
	return false

## Obtener objetivo de ataque
func get_attack_target() -> Node2D:
	if is_instance_valid(current_target):
		return current_target
	return null

## MÉTODOS AUXILIARES ESPECÍFICOS DEL ARCHER

func calculate_optimal_position(enemy: Node2D) -> Vector2:
	if not is_instance_valid(enemy):
		return controlled_character.global_position
	
	# Posición a distancia óptima del enemigo
	var direction_from_enemy = (controlled_character.global_position - enemy.global_position).normalized()
	return enemy.global_position + direction_from_enemy * optimal_distance

## Calcular posición de escape durante kiting
func calculate_escape_position(enemy: Node2D) -> Vector2:
	if not is_instance_valid(enemy):
		return controlled_character.global_position
	
	# Retroceder del enemigo
	var retreat_dir = (controlled_character.global_position - enemy.global_position).normalized()
	
	# Agregar componente lateral para evadir mejor
	var lateral_dir = Vector2(-retreat_dir.y, retreat_dir.x)
	if randf() > 0.5:
		lateral_dir = -lateral_dir
	
	var escape_dir = (retreat_dir * 0.7 + lateral_dir * 0.3).normalized()
	
	# Calcular posición de escape
	var escape_distance = optimal_distance - min_safe_distance
	return controlled_character.global_position + escape_dir * escape_distance

## Obtener posición del centro del grupo
func get_ally_center_position() -> Vector2:
	var allies = get_tree().get_nodes_in_group("playable_character")
	
	if allies.is_empty():
		return Vector2.ZERO
	
	# Calcular centroide del grupo
	var center = Vector2.ZERO
	var count = 0
	
	for ally in allies:
		if ally is Character and is_instance_valid(ally):
			center += ally.global_position
			count += 1
	
	if count == 0:
		return Vector2.ZERO
	
	center /= count
	
	# Mantenerse ligeramente atrás del centro (posición de retaguardia)
	# Calcular dirección promedio hacia enemigos
	var enemies = get_tree().get_nodes_in_group("enemies")
	if not enemies.is_empty():
		var enemy_center = Vector2.ZERO
		var enemy_count = 0
		
		for enemy in enemies:
			if enemy is Enemy and is_instance_valid(enemy) and not enemy.is_dead:
				enemy_center += enemy.global_position
				enemy_count += 1
		
		if enemy_count > 0:
			enemy_center /= enemy_count
			# Posicionarse al lado opuesto de los enemigos
			var to_enemies = (enemy_center - center).normalized()
			return center - to_enemies * 100.0
	
	return center

## Verificar si hay enemigos muy cerca (peligro)
func has_nearby_threats() -> bool:
	var enemies = get_enemies_in_range(min_safe_distance)
	return not enemies.is_empty()

## Encontrar mejor enemigo para atacar (priorizar los más cercanos a aliados)
func find_priority_target() -> Enemy:
	var nearest = find_nearest_enemy()
	
	if not nearest:
		return null
	
	# Verificar si hay enemigos amenazando aliados
	var allies = get_tree().get_nodes_in_group("playable_character")
	
	for ally in allies:
		if not ally is Character or ally == controlled_character or not is_instance_valid(ally):
			continue
		
		# Buscar enemigos cerca de este aliado
		var enemies = get_tree().get_nodes_in_group("enemies")
		
		for enemy in enemies:
			if not enemy is Enemy or not is_instance_valid(enemy) or enemy.is_dead:
				continue
			
			var distance_to_ally = enemy.global_position.distance_to(ally.global_position)
			var distance_to_self = enemy.global_position.distance_to(controlled_character.global_position)
			
			# Si el enemigo está cerca del aliado y en rango de ataque
			if distance_to_ally < 200.0 and distance_to_self <= max_attack_range:
				return enemy
	
	# Si no hay amenazas a aliados, atacar el más cercano
	return nearest

## Debug
func get_state_name() -> String:
	match current_state:
		ArcherState.IDLE:
			return "IDLE"
		ArcherState.POSITION:
			return "POSITION"
		ArcherState.ATTACK:
			return "ATTACK"
		ArcherState.KITE:
			return "KITE"
		ArcherState.REVIVE_ALLY:
			return "REVIVE_ALLY"			
		_:
			return "UNKNOWN"

func get_revive_priority() -> int:
	return downed_system.config.ai_archer_revive_priority if downed_system else 5

func should_revive_ally() -> bool:
	if not downed_system or not downed_system.config.ai_revive_allies:
		return false
	
	var downed = find_nearest_downed_ally()
	if not downed:
		return false
	
	# Archer solo revive si está completamente seguro (sin enemigos cerca)
	return not has_enemies_nearby_preventing_revive()
