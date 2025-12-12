extends Character
class_name Enemy

## Clase base para todos los enemigos
## 🆕 Ahora sincroniza con clientes correctamente

# Referencias de navegación
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var path_timer: Timer = $PathTimer
@onready var hitbox: Area2D = get_node_or_null("Hitbox")

# Objetivo a perseguir
var target_character: Character = null
var target_search_timer: float = 0.0
var target_search_interval: float = 0.5

# 🆕 Control de sincronización
var last_synced_position: Vector2 = Vector2.ZERO
var last_sync_time: float = 0.0
const SYNC_INTERVAL: float = 0.1  # Sincronizar cada 100ms

func _on_ready() -> void:
	# Llamar función estática usando el path del script
	load("res://scripts/utils/constants.gd").setup_collision(self, "enemy")
	
	add_to_group("enemies")
	
	# 🆕 CRÍTICO: Solo el servidor controla enemigos
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		print("🔥 [CLIENT] Enemy created as visual proxy: ", name)
		_setup_as_client_proxy()
		return
	
	print("🔴 [SERVER] Enemy spawned: ", name)
	
	# Esperar a que el nivel esté completamente cargado
	await get_tree().create_timer(0.5).timeout
	
	# Configurar hitbox del enemigo (solo servidor)
	if hitbox:
		# Llamar función estática usando el path del script
		load("res://scripts/utils/constants.gd").setup_collision(hitbox, "enemy_hitbox")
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
		else:
			push_warning(name, " - No se encontró CollisionShape2D en el hitbox")
		
		hitbox.enable()
		print(name, " hitbox configured - Damage:", hitbox.damage)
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

## 🆕 Configurar enemigo como proxy visual en cliente
func _setup_as_client_proxy() -> void:
	# Desactivar IA y navegación
	if path_timer:
		path_timer.stop()
	if navigation_agent:
		navigation_agent.set_process(false)
	
	# Desactivar hitbox (solo visual, no daña)
	if hitbox:
		hitbox.disable()
		hitbox.monitoring = false
	
	# Mantener colisión física para que sea "sólido"
	# pero sin detección de área
	
	print("  └─ Configured as visual proxy (no AI, no damage)")



func reconnect_navigation_region() -> void:
	if is_dead:
		return
	
	# Solo el servidor debe controlar esto
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return
	
	print(name, ": Reconnecting navigation region")
	
	# Buscar el NavigationRegion2D activo
	var nav_region = get_tree().get_first_node_in_group("active_navigation_region")
	if not nav_region:
		# Buscar cualquier NavigationRegion2D
		nav_region = get_tree().get_first_node_in_group("navigation_region")
	
	if nav_region and navigation_agent:
		# Forzar reconexión cambiando las capas temporalmente
		var current_layers = navigation_agent.navigation_layers
		navigation_agent.navigation_layers = 0
		await get_tree().process_frame
		navigation_agent.navigation_layers = current_layers
		
		print(name, ": Navigation region reconnected")
	
	# Rebuscar objetivo
	call_deferred("_find_target_character")
## Método virtual para subclases
func _on_enemy_ready() -> void:
	pass
func reset_navigation_for_new_level() -> void:
	if is_dead:
		return
		
	# Solo resetear si somos servidor/autoridad
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return
		
	print(name, ": Resetting navigation for new level")
	
	# Cancelar ruta actual
	if navigation_agent:
		navigation_agent.target_position = global_position
		navigation_agent.set_target_position(global_position)
		
	# Buscar nuevo objetivo
	call_deferred("_find_target_character")
	
	# Reconectar región de navegación
	call_deferred("reconnect_navigation_region")
	
	# Reiniciar pathfinding
	if path_timer:
		if path_timer.is_stopped():
			path_timer.start()
		else:
			# Forzar un nuevo tick
			path_timer.stop()
			path_timer.start()
			
	print(name, ": Navigation reset complete - Target: ", target_character)
# ==================== BÚSQUEDA DE OBJETIVO ====================
func pause_path_timer() -> void:
	if path_timer and path_timer.is_stopped() == false:
		path_timer.paused = true
		print(name, ": Path timer paused")

func resume_path_timer() -> void:
	if path_timer:
		path_timer.paused = false
		if path_timer.is_stopped():
			path_timer.start()
		print(name, ": Path timer resumed")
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
		var distance: float = 0.0

		if not c is Character or not is_instance_valid(c):
			continue
		
		if c.is_dead:
			continue
		
		var character_downed_status = false
		if downed_system:
			character_downed_status = downed_system.is_character_downed(c)
		
		if character_downed_status:
			if not downed_system or not downed_system.config.enemies_attack_downed:
				continue
			if downed_system.config.enemies_prioritize_downed:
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
	
	# 🆕 Solo el servidor controla movimiento
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		# Cliente: solo interpolar posición recibida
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
	
	# 🆕 Sincronizar posición con clientes
	if multiplayer.has_multiplayer_peer():
		_sync_position(delta)

# 🆕 Sincronizar posición con clientes
func _sync_position(delta: float) -> void:
	last_sync_time += delta
	
	if last_sync_time < SYNC_INTERVAL:
		return
	
	# Solo sincronizar si hubo movimiento significativo
	if global_position.distance_to(last_synced_position) > 5.0:
		last_synced_position = global_position
		last_sync_time = 0.0
		
		# Sincronizar posición y animación
		_sync_enemy_state_to_clients(global_position, velocity, animated_sprite.flip_h if animated_sprite else false)

# 🆕 HELPER: Enviar RPC solo a clientes
func _sync_enemy_state_to_clients(pos: Vector2, vel: Vector2, flip: bool) -> void:
	for connected_peer in multiplayer.get_peers():
		sync_enemy_state.rpc_id(connected_peer, pos, vel, flip)

# 🆕 RPC para sincronizar estado del enemigo (SIN call_local)
@rpc("authority", "unreliable")
func sync_enemy_state(pos: Vector2, vel: Vector2, flip: bool) -> void:
	# Solo aplicar en clientes
	if multiplayer.is_server():
		return
	
	# Interpolar posición suavemente
	global_position = global_position.lerp(pos, 0.3)
	velocity = vel
	
	if animated_sprite:
		animated_sprite.flip_h = flip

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
	print("🔴 Enemy died: ", name)
	
	# Notificar al RoundManager
	_notify_round_manager_kill()
	AudioManager.play_sfx_random([
		"enemies/enemy_death_1",
		"enemies/enemy_death_2"
	])	
	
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
	
	# 🆕 Sincronizar muerte con clientes (SIN call_local)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_enemy_death_to_clients()
	
	# Animación de muerte
	if state_machine and state_machine.states.has("dead"):
		state_machine.set_state(state_machine.states.dead)
		
		if state_machine.animation_player:
			await state_machine.animation_player.animation_finished
	
	# Eliminar
	queue_free()

# 🆕 HELPER: Enviar muerte solo a clientes
func _sync_enemy_death_to_clients() -> void:
	for connected_peer in multiplayer.get_peers():
		sync_enemy_death.rpc_id(connected_peer)

# 🆕 RPC para sincronizar muerte (SIN call_local)
@rpc("authority", "reliable")
func sync_enemy_death() -> void:
	# Solo aplicar en clientes
	if multiplayer.is_server():
		return
	
	if not is_dead:
		die()

func _notify_round_manager_kill() -> void:
	# Solo el servidor registra kills
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return
	
	var round_manager = get_tree().get_first_node_in_group("round_manager")
	if not round_manager:
		round_manager = get_node_or_null("/root/main/RoundManager")
	
	if round_manager and round_manager.has_method("register_enemy_kill"):
		round_manager.register_enemy_kill()
