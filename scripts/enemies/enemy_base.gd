extends Character
class_name Enemy

## Clase base para todos los enemigos


# Referencias de navegación
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var path_timer: Timer = $PathTimer
@onready var hitbox: Area2D = get_node_or_null("Hitbox")

# Objetivo a perseguir
var target_character: Character = null
var target_search_timer: float = 0.0
var target_search_interval: float = 0.5


func _on_ready() -> void:
	# Auto-configurar colisiones (llamada correcta a función estática)
	Constants.setup_collision(self, "enemy")
	
	add_to_group("enemies")
	
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		print("⚠️ Enemy on client - This shouldn't happen!")
		queue_free()
		return
	
	await get_tree().process_frame
	
	#  Configurar hitbox del enemigo
	if hitbox:
		Constants.setup_collision(hitbox, "enemy_hitbox")
		hitbox.damage = combat_stats.base_damage
		hitbox.knockback_force = combat_stats.knockback_force
		hitbox.target_players = true
		hitbox.target_enemies = false
		hitbox.continuous_damage = true
		hitbox.damage_interval = 0.5
		
		hitbox.monitoring = true
		hitbox.monitorable = true
		
		var collision_shape = hitbox.get_node_or_null("CollisionShape2D2")
		if not collision_shape:
			collision_shape = hitbox.get_node_or_null("CollisionShape2D")
		
		if collision_shape:
			collision_shape.disabled = false
			print(name, " collision shape enabled: ", not collision_shape.disabled)
		else:
			push_warning(name, " - No se encontró CollisionShape2D en el hitbox")
		
		hitbox.enable()
		
		print(name, " hitbox configured - Damage:", hitbox.damage, " | Monitoring:", hitbox.monitoring)
	else:
		push_warning(name, " - No tiene hitbox")

	
	# Buscar personaje objetivo
	call_deferred("_find_target_character")
	
	# Configurar timer de pathfinding
	if path_timer:
		if path_timer.timeout.is_connected(_on_path_timer_timeout):
			path_timer.timeout.disconnect(_on_path_timer_timeout)
		
		path_timer.timeout.connect(_on_path_timer_timeout)
		path_timer.wait_time = 0.2
		path_timer.one_shot = false
		path_timer.start()
	
	# Obtener primera ruta
	call_deferred("_get_path_to_target")
	
	# Permitir setup adicional
	_on_enemy_ready()
	downed_system = get_tree().get_first_node_in_group("downed_system")

## Método virtual para subclases
func _on_enemy_ready() -> void:
	pass

# ==================== BÚSQUEDA DE OBJETIVO ====================

func _find_target_character() -> void:
	await get_tree().create_timer(0.1).timeout
	target_character = find_closest_playable_character()

func find_closest_playable_character() -> Character:
	var characters = get_tree().get_nodes_in_group("playable_character")
	if characters.is_empty():
		return null
	
	var closest: Character = null
	var min_distance = INF
	
	for c in characters:
		# Se declara la variable 'distance' una sola vez por iteración (en el alcance del bucle 'for')
		# para evitar el warning 'CONFUSABLE_LOCAL_DECLARATION' causado por la doble declaración con 'var'
		# en los bloques condicionales internos.
		var distance: float = 0.0

		if not c is Character or not is_instance_valid(c):
			continue
		
		if c.is_dead:
			continue
		
		# ✨ NUEVO: Verificar si está derribado (usando método de la clase base)
		var character_downed_status = false
		if downed_system:
			character_downed_status = downed_system.is_character_downed(c)
		
		# ✨ NUEVO: Decidir si atacar derribados según configuración
		if character_downed_status:
			if not downed_system or not downed_system.config.enemies_attack_downed:
				continue  # Ignorar derribados
			# Si está configurado para priorizar derribados
			if downed_system.config.enemies_prioritize_downed:
				# Dar prioridad multiplicando la distancia por un factor menor
				distance = c.global_position.distance_to(global_position) * 0.5
				if distance < min_distance:
					min_distance = distance
					closest = c
				continue
		
		distance = global_position.distance_to(c.global_position)
		if distance < min_distance:
			min_distance = distance
			closest = c
	
	return closest

# ==================== MOVIMIENTO Y PERSECUCIÓN ====================

func _physics_update(delta: float) -> void:
	if is_dead:
		return
	
	# Buscar nuevo objetivo periódicamente
	target_search_timer += delta
	if target_search_timer >= target_search_interval:
		target_search_timer = 0.0
		
		if not is_instance_valid(target_character) or target_character.is_dead:
			target_character = find_closest_playable_character()
	
	# Actualizar dirección de knockback del hitbox
	if hitbox and is_instance_valid(target_character):
		hitbox.knockback_direction = (target_character.global_position - global_position).normalized()
		hitbox.damage = combat_stats.base_damage
		hitbox.knockback_force = combat_stats.knockback_force
	
	# Perseguir objetivo
	if not is_taking_knockback:
		chase()
	
	# Movimiento base
	super._physics_update(delta)

func chase() -> void:
	if not is_instance_valid(target_character) or target_character.is_dead:
		mov_direction = Vector2.ZERO
		return
	
	if navigation_agent.is_navigation_finished():
		return
	
	var next_point: Vector2 = navigation_agent.get_next_path_position()
	var dir := (next_point - global_position).normalized()
	mov_direction = dir
	
	# Flip sprite según dirección
	if animated_sprite:
		if dir.x > 0:
			animated_sprite.flip_h = false
		else:
			animated_sprite.flip_h = true

# ==================== PATHFINDING ====================

func _on_path_timer_timeout() -> void:
	if is_instance_valid(target_character) and not target_character.is_dead:
		_get_path_to_target()
	else:
		target_character = find_closest_playable_character()
		if target_character:
			_get_path_to_target()

func _get_path_to_target() -> void:
	if is_instance_valid(target_character) and not target_character.is_dead:
		navigation_agent.target_position = target_character.global_position

# ==================== MUERTE ====================
func _on_death() -> void:
	print("Enemy died!")
	
	# Notificar al RoundManager
	_notify_round_manager_kill()
	
	# Detener movimiento
	is_taking_knockback = false
	mov_direction = Vector2.ZERO
	velocity = Vector2.ZERO
	
	# Detener pathfinding
	if path_timer:
		path_timer.stop()
	
	# Desactivar hitbox
	if hitbox and is_instance_valid(hitbox):
		hitbox.call_deferred("disable")
	
	# Desactivar colisiones
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	
	# Animación de muerte
	if state_machine and state_machine.states.has("dead"):
		state_machine.set_state(state_machine.states.dead)
		
		if state_machine.animation_player:
			await state_machine.animation_player.animation_finished
	
	# Eliminar
	queue_free()

func _notify_round_manager_kill() -> void:
	var round_manager = get_tree().get_first_node_in_group("round_manager")
	if not round_manager:
		round_manager = get_node_or_null("/root/main/RoundManager")
	
	if round_manager and round_manager.has_method("register_enemy_kill"):
		round_manager.register_enemy_kill()
