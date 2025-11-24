extends AIController
class_name AIClericController

## Controlador de IA para Cleric
## Comportamiento: Sanador de soporte, sigue al grupo y cura aliados heridos
## Mantiene distancia segura de enemigos
##  AHORA CON PATHFINDING

# Configuración específica del Cleric
## Rango máximo para lanzar copa curativa en píxeles
@export var heal_range: float = 250.0

## Distancia de seguimiento del grupo en píxeles
@export var follow_distance: float = 150.0

## Distancia mínima segura de enemigos en píxeles
@export var safe_distance: float = 200.0

## Umbral de HP para curar aliados (0.7 = curar si HP < 70%)
@export_range(0.0, 1.0) var heal_threshold: float = 0.7

## Umbral de HP crítico para priorizar curación (0.4 = prioridad si HP < 40%)
@export_range(0.0, 1.0) var critical_heal_threshold: float = 0.4

# Estado interno
enum ClericState {
	IDLE,
	FOLLOW,
	HEAL,
	RETREAT,
	REVIVE_ALLY  
}

var current_state: ClericState = ClericState.IDLE
var heal_target: Character = null
var last_heal_time: float = 0.0
var heal_cooldown: float = 2.0  # Cooldown entre curaciones

func _ready() -> void:
	super._ready()
	attack_range = heal_range
	detection_range = heal_range

## Actualizar lógica de decisión del Cleric
func update_ai_logic() -> void:
	if not controlled_character or not is_instance_valid(controlled_character):
		return
	
	# Prioridad 1: Verificar si hay enemigos muy cerca (retirarse)
	var nearest_enemy = find_nearest_enemy()
	if nearest_enemy:
		var distance_to_enemy = controlled_character.global_position.distance_to(nearest_enemy.global_position)
		
		if distance_to_enemy < safe_distance:
			current_state = ClericState.RETREAT
			current_target = nearest_enemy
			heal_target = null
			var escape_pos = calculate_retreat_position(nearest_enemy)
			navigate_to(escape_pos)
			return
	
	# ✨ NUEVO: Prioridad 2 - Revivir aliados derribados (ALTA prioridad para Cleric)
	if downed_system and downed_system.config.ai_revive_allies:
		var downed_ally = find_nearest_downed_ally()
		
		if downed_ally:
			var distance = controlled_character.global_position.distance_to(downed_ally.global_position)
			
			# Cleric revive a menos que haya aliados CRÍTICOS (< 20% HP)
			var has_critical_allies = false
			var allies = get_allies_in_range(heal_range)
			
			for ally in allies:
				if ally.combat_stats:
					var hp_percent = float(ally.current_hp) / float(ally.combat_stats.max_hp)
					if hp_percent < 0.2:  # Menos del 20% HP
						has_critical_allies = true
						break
			
			if not has_critical_allies:
				current_state = ClericState.REVIVE_ALLY
				current_target = downed_ally
				heal_target = null
				
				if distance <= downed_system.config.revive_distance:
					stop_navigation()
				else:
					navigate_to_node(downed_ally)
				
				print("Cleric reviving: ", downed_ally.name)
				return
	
	# Prioridad 3: Buscar aliados que necesitan curación
	var weakest = find_ally_needing_heal()
	
	if weakest:
		heal_target = weakest
		var distance_to_target = controlled_character.global_position.distance_to(weakest.global_position)
		
		if distance_to_target <= heal_range:
			current_state = ClericState.HEAL
			stop_navigation()
		else:
			current_state = ClericState.FOLLOW
			navigate_to_node(weakest)
	else:
		# Prioridad 4: Seguir al grupo
		current_state = ClericState.FOLLOW
		heal_target = null
		var center = get_ally_center_position()
		if center != Vector2.ZERO:
			var distance_to_center = controlled_character.global_position.distance_to(center)
			if distance_to_center > follow_distance:
				navigate_to(center)
			else:
				stop_navigation()

## Obtener dirección de movimiento
func get_movement_direction() -> Vector2:
	if not controlled_character or not is_instance_valid(controlled_character):
		return Vector2.ZERO
	
	match current_state:
		ClericState.IDLE:
			return Vector2.ZERO
		
		ClericState.FOLLOW:
			#  USAR PATHFINDING para seguir
			return get_navigation_direction()
		
		ClericState.HEAL:
			# Posicionarse para curar usando pathfinding
			if is_instance_valid(heal_target):
				var distance = controlled_character.global_position.distance_to(heal_target.global_position)
				
				if distance > heal_range * 0.8:
					# Acercarse para estar en rango
					navigate_to_node(heal_target)
					return get_navigation_direction()
				elif distance < heal_range * 0.4:
					# Muy cerca, alejarse un poco (sin pathfinding, movimiento directo)
					return -get_direction_to(heal_target) * 0.3
				else:
					# Distancia óptima, no moverse
					stop_navigation()
					return Vector2.ZERO
			return Vector2.ZERO
		
		ClericState.RETREAT:
			#  USAR PATHFINDING para huir
			return get_navigation_direction()
		ClericState.REVIVE_ALLY:
			if is_instance_valid(current_target):
				return get_navigation_direction()
			return Vector2.ZERO	
	return Vector2.ZERO

## Determinar si debe atacar (en este caso, curar)
func should_attack() -> bool:
	# Verificar cooldown
	var current_time = Time.get_ticks_msec() / 1000.0
	if current_time - last_heal_time < heal_cooldown:
		return false
	
	# Solo curar en estado HEAL
	if current_state != ClericState.HEAL:
		return false
	
	if not is_instance_valid(heal_target):
		return false
	
	if not heal_target.combat_stats:
		return false
	
	# Verificar que el aliado aún necesita curación
	var hp_percent = float(heal_target.current_hp) / float(heal_target.combat_stats.max_hp)
	if hp_percent >= 1.0:
		return false
	
	var distance = controlled_character.global_position.distance_to(heal_target.global_position)
	
	# Curar si está en rango
	if distance <= heal_range:
		last_heal_time = current_time
		return true
	
	return false

## Obtener objetivo de ataque (en este caso, objetivo de curación)
func get_attack_target() -> Node2D:
	if current_state == ClericState.HEAL and is_instance_valid(heal_target):
		return heal_target
	return null

## MÉTODOS AUXILIARES ESPECÍFICOS DEL CLERIC

## Encontrar aliado que necesita curación (priorizar HP más bajo)
func find_ally_needing_heal() -> Character:
	var allies = get_tree().get_nodes_in_group("playable_character")
	
	if allies.is_empty():
		return null
	
	var most_wounded: Character = null
	var lowest_hp_percent: float = 1.0
	var has_critical: bool = false
	
	for ally in allies:
		if not ally is Character or ally == controlled_character or not is_instance_valid(ally):
			continue
		
		if not ally.combat_stats:
			continue
		
		# Calcular porcentaje de HP
		var hp_percent = float(ally.current_hp) / float(ally.combat_stats.max_hp)
		
		# Solo considerar aliados que necesitan curación
		if hp_percent >= heal_threshold:
			continue
		
		# Prioridad crítica para aliados con muy poco HP
		if hp_percent < critical_heal_threshold:
			if not has_critical or hp_percent < lowest_hp_percent:
				most_wounded = ally
				lowest_hp_percent = hp_percent
				has_critical = true
		elif not has_critical:
			# Si no hay críticos, elegir el más herido normal
			if hp_percent < lowest_hp_percent:
				most_wounded = ally
				lowest_hp_percent = hp_percent
	
	return most_wounded

##  NUEVO: Calcular posición de retirada segura
func calculate_retreat_position(enemy: Node2D) -> Vector2:
	if not is_instance_valid(enemy):
		return controlled_character.global_position
	
	# Alejarse del enemigo
	var retreat_dir = (controlled_character.global_position - enemy.global_position).normalized()
	
	# Buscar aliado más cercano para retirarse hacia él
	var nearest_ally = find_nearest_ally()
	if is_instance_valid(nearest_ally):
		var to_ally = (nearest_ally.global_position - controlled_character.global_position).normalized()
		# Combinar dirección de huida con dirección hacia aliado
		retreat_dir = (retreat_dir * 0.7 + to_ally * 0.3).normalized()
	
	# Calcular posición de escape
	return controlled_character.global_position + retreat_dir * safe_distance

## Obtener posición del centro del grupo de aliados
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

## Verificar si la posición actual es segura
func is_position_safe() -> bool:
	var enemies = get_enemies_in_range(safe_distance)
	return enemies.is_empty()

##  NUEVO: Encontrar mejor posición para curar usando pathfinding
func find_safe_heal_position(target: Character) -> Vector2:
	if not is_instance_valid(target):
		return controlled_character.global_position
	
	# Buscar una posición cerca del objetivo pero lejos de enemigos
	var to_target = (target.global_position - controlled_character.global_position)
	var distance_to_target = to_target.length()
	
	if distance_to_target > heal_range:
		# Demasiado lejos, acercarse
		return target.global_position
	
	# Verificar si hay enemigos cerca
	var nearest_enemy = find_nearest_enemy()
	if not nearest_enemy:
		return controlled_character.global_position
	
	var to_enemy = nearest_enemy.global_position - controlled_character.global_position
	
	# Posicionarse al lado opuesto del enemigo respecto al objetivo
	var safe_offset = -to_enemy.normalized() * (heal_range * 0.6)
	
	return target.global_position + safe_offset

## Contar aliados heridos en rango
func count_wounded_allies_in_range() -> int:
	var count = 0
	var allies = get_allies_in_range(heal_range)
	
	for ally in allies:
		if not ally.combat_stats:
			continue
		
		var hp_percent = float(ally.current_hp) / float(ally.combat_stats.max_hp)
		if hp_percent < heal_threshold:
			count += 1
	
	return count

## Debug
func get_state_name() -> String:
	match current_state:
		ClericState.IDLE:
			return "IDLE"
		ClericState.FOLLOW:
			return "FOLLOW"
		ClericState.HEAL:
			return "HEAL"
		ClericState.RETREAT:
			return "RETREAT"
		ClericState.REVIVE_ALLY:
			return "REVIVE_ALLY"			
		_:
			return "UNKNOWN"
func get_revive_priority() -> int:
	return downed_system.config.ai_cleric_revive_priority if downed_system else 8

func should_revive_ally() -> bool:
	if not downed_system or not downed_system.config.ai_revive_allies:
		return false
	
	var downed = find_nearest_downed_ally()
	if not downed:
		return false
	
	return true
