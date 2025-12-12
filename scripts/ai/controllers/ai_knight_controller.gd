extends AIController
class_name AIKnightController

## Controlador de IA para Knight
## Comportamiento: Agresivo, persigue y ataca enemigos cercanos
## Prioriza proteger aliados débiles
##  AHORA CON PATHFINDING

# Configuración específica del Knight
## Rango máximo para perseguir enemigos en píxeles
@export var chase_range: float = 1200.0

## Rango de ataque cuerpo a cuerpo en píxeles
@export var melee_attack_range: float = 240.0

## Rango para detectar y proteger aliados en peligro en píxeles
@export var protect_range: float = 1000.0

## Umbral de HP para proteger aliados (0.5 = proteger si HP < 50%)
@export_range(0.0, 1.0) var ally_hp_threshold: float = 0.5

# Estado interno
enum KnightState {
	IDLE,
	CHASE_ENEMY,
	PROTECT_ALLY,
	ATTACK,
	REVIVE_ALLY  
}

var current_state: KnightState = KnightState.IDLE
var protect_target: Character = null

func _ready() -> void:
	super._ready()
	attack_range = melee_attack_range
	detection_range = chase_range

## Actualizar lógica de decisión del Knight
func update_ai_logic() -> void:
	if not controlled_character or not is_instance_valid(controlled_character):
		return
	
	# ✨ NUEVO: PRIORIDAD MÁXIMA - Revivir aliados derribados
	if downed_system and downed_system.config.ai_revive_allies:
		var downed_ally = find_nearest_downed_ally()
		
		if downed_ally:
			var distance = controlled_character.global_position.distance_to(downed_ally.global_position)
			
			# Knight SIEMPRE prioriza revivir (solo aborta si hay MUCHOS enemigos MUY cerca)
			var enemies_nearby = get_enemies_in_range(100.0)  # Rango muy pequeño
			
			if enemies_nearby.size() < 3:  # Solo aborta si hay 3+ enemigos encima
				current_state = KnightState.REVIVE_ALLY
				current_target = downed_ally
				
				if distance <= downed_system.config.revive_distance:
					stop_navigation()
				else:
					navigate_to_node(downed_ally)
				
				print("Knight prioritizing revive of: ", downed_ally.name)
				return
	
	# Verificar si hay aliados que necesitan protección
	var weak_ally = find_ally_needing_protection()
	
	if weak_ally:
		current_state = KnightState.PROTECT_ALLY
		protect_target = weak_ally
		current_target = find_nearest_enemy_to(weak_ally)
	else:
		# Buscar enemigo más cercano para atacar
		var nearest_enemy = find_nearest_enemy()
		
		if nearest_enemy:
			var distance = controlled_character.global_position.distance_to(nearest_enemy.global_position)
			
			if distance <= melee_attack_range:
				current_state = KnightState.ATTACK
				current_target = nearest_enemy
				stop_navigation()
			elif distance <= chase_range:
				current_state = KnightState.CHASE_ENEMY
				current_target = nearest_enemy
				navigate_to_node(nearest_enemy)
			else:
				current_state = KnightState.IDLE
				current_target = null
				stop_navigation()
		else:
			current_state = KnightState.IDLE
			current_target = null
			stop_navigation()


## Obtener dirección de movimiento
func get_movement_direction() -> Vector2:
	if not controlled_character or not is_instance_valid(controlled_character):
		return Vector2.ZERO
	
	match current_state:
		KnightState.IDLE:
			# Moverse hacia el centro del grupo de aliados usando pathfinding
			var center_dir = get_direction_to_ally_center()
			if center_dir != Vector2.ZERO:
				var ally_center = get_ally_center_position()
				navigate_to(ally_center)
				return get_navigation_direction()
			return Vector2.ZERO
		
		KnightState.CHASE_ENEMY:
			if is_instance_valid(current_target):
				#  USAR PATHFINDING para perseguir enemigo
				return get_navigation_direction()
			return Vector2.ZERO
		
		KnightState.PROTECT_ALLY:
			if is_instance_valid(protect_target):
				# Posicionarse entre el aliado y el enemigo
				if is_instance_valid(current_target):
					var intercept_pos = get_intercept_position(protect_target, current_target)
					navigate_to(intercept_pos)
					return get_navigation_direction()
				else:
					# Ir hacia el aliado débil usando pathfinding
					navigate_to_node(protect_target)
					return get_navigation_direction()
			return Vector2.ZERO
		
		KnightState.ATTACK:
			if is_instance_valid(current_target):
				# Moverse hacia el enemigo para atacar
				var distance = controlled_character.global_position.distance_to(current_target.global_position)
				if distance > melee_attack_range * 0.8:
					# Usar navegación directa corta cuando está cerca
					return get_direction_to(current_target)
			return Vector2.ZERO
		KnightState.REVIVE_ALLY:
			if is_instance_valid(current_target):
				return get_navigation_direction()
			return Vector2.ZERO	
	return Vector2.ZERO

## Determinar si debe atacar
func should_attack() -> bool:
	if current_state != KnightState.ATTACK:
		return false
	
	if not is_instance_valid(current_target):
		return false
	
	var distance = controlled_character.global_position.distance_to(current_target.global_position)
	return distance <= melee_attack_range

## Obtener objetivo de ataque
func get_attack_target() -> Node2D:
	if current_state == KnightState.ATTACK and is_instance_valid(current_target):
		return current_target
	return null

## MÉTODOS AUXILIARES ESPECÍFICOS DEL KNIGHT

## Encontrar aliado que necesita protección
func find_ally_needing_protection() -> Character:
	var allies = get_tree().get_nodes_in_group("playable_character")
	
	for ally in allies:
		if not ally is Character or ally == controlled_character or not is_instance_valid(ally):
			continue
		
		if not ally.combat_stats:
			continue
		
		# Verificar si el aliado está en rango y tiene HP bajo
		var distance = controlled_character.global_position.distance_to(ally.global_position)
		var hp_percent = float(ally.current_hp) / float(ally.combat_stats.max_hp)
		
		if distance <= protect_range and hp_percent < ally_hp_threshold:
			# Verificar si hay enemigos cerca del aliado
			if has_enemies_near(ally, 150.0):
				return ally
	
	return null

## Verificar si hay enemigos cerca de un objetivo
func has_enemies_near(target: Node2D, range_check: float) -> bool:
	var enemies = get_tree().get_nodes_in_group("enemies")
	
	for enemy in enemies:
		if not enemy is Enemy or not is_instance_valid(enemy) or enemy.is_dead:
			continue
		
		var distance = target.global_position.distance_to(enemy.global_position)
		if distance <= range_check:
			return true
	
	return false

## Encontrar enemigo más cercano a un objetivo específico
func find_nearest_enemy_to(target: Node2D) -> Enemy:
	if not is_instance_valid(target):
		return null
	
	var enemies = get_tree().get_nodes_in_group("enemies")
	var nearest: Enemy = null
	var min_distance: float = INF
	
	for enemy in enemies:
		if not enemy is Enemy or not is_instance_valid(enemy) or enemy.is_dead:
			continue
		
		var distance = target.global_position.distance_to(enemy.global_position)
		
		if distance < min_distance:
			min_distance = distance
			nearest = enemy
	
	return nearest

##  NUEVO: Obtener posición de intercepción
func get_intercept_position(ally: Node2D, enemy: Node2D) -> Vector2:
	if not is_instance_valid(ally) or not is_instance_valid(enemy):
		return controlled_character.global_position
	
	# Calcular punto medio entre aliado y enemigo
	return (ally.global_position + enemy.global_position) / 2.0

## Obtener dirección hacia el centro del grupo de aliados
func get_direction_to_ally_center() -> Vector2:
	var center = get_ally_center_position()
	
	if center == Vector2.ZERO:
		return Vector2.ZERO
	
	# Si ya está cerca del centro, no moverse
	var distance_to_center = controlled_character.global_position.distance_to(center)
	if distance_to_center < 100.0:
		return Vector2.ZERO
	
	return (center - controlled_character.global_position).normalized()

##  NUEVO: Obtener posición del centro del grupo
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
	
	return center / count

## Debug
func get_state_name() -> String:
	match current_state:
		KnightState.IDLE:
			return "IDLE"
		KnightState.CHASE_ENEMY:
			return "CHASE_ENEMY"
		KnightState.PROTECT_ALLY:
			return "PROTECT_ALLY"
		KnightState.ATTACK:
			return "ATTACK"
		KnightState.REVIVE_ALLY:
			return "REVIVE_ALLY"			
		_:
			return "UNKNOWN"
func get_revive_priority() -> int:
	return downed_system.config.ai_knight_revive_priority if downed_system else 10

func should_revive_ally() -> bool:
	if not downed_system or not downed_system.config.ai_revive_allies:
		return false
	
	var downed = find_nearest_downed_ally()
	if not downed:
		return false
	
	# Knight casi siempre revive (solo aborta con muchos enemigos muy cerca)
	return not has_enemies_nearby_preventing_revive() or get_enemies_in_range(100.0).size() < 3
