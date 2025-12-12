extends Character
class_name PlayerCharacter

## Clase intermedia para personajes jugables (humanos + IA)
## CORREGIDO: Sincronización directa sin componentes adicionales

# Cargar el script de constants como tipo para funciones estáticas
const ConstantsScript = preload("res://scripts/utils/constants.gd")

# ==================== CONTROL ====================
var is_ai_controlled: bool = false
var ai_controller: AIController = null

# ==================== MULTIPLAYER ====================
## Color distintivo del jugador en modo multijugador
@export var player_color: Color = Color.WHITE

var is_local_player: bool = false
# Variables de sincronización
var last_synced_position: Vector2 = Vector2.ZERO
var last_synced_velocity: Vector2 = Vector2.ZERO
var last_synced_animation: String = ""
var last_synced_flip: bool = false
var last_sync_time: float = 0.0
# Referencia al sistema de comunicación
var typing_indicator_scene: PackedScene = preload("res://scenes/ui/communication/typing_indicator.tscn")
var current_typing_indicator: TypingIndicator = null
var overhead_indicator_scene: PackedScene = preload("res://scenes/ui/communication/overhead_message.tscn")
var current_overhead: OverheadMessageIndicator = null
# ==================== SETUP ====================
var is_reviving_ally: bool = false
var reviving_target: Character = null
var revive_check_timer: float = 0.0
var revive_check_interval: float = 0.2
var footstep_system: FootstepSystem = null

func _on_ready() -> void:
	# ✅ CORREGIDO: Usar el script precargado para llamar función estática
	ConstantsScript.setup_collision(self, "player")
	
	# Agregar a grupo de personajes jugables
	add_to_group("playable_character")
	
	# Setup de ownership y control
	_setup_control()
	
	# Aplicar color distintivo en multiplayer
	if multiplayer.has_multiplayer_peer() and not is_local_player:
		_apply_player_color()
	
	# Permitir setup adicional de subclases
	_on_player_ready()
	if is_local_player:
		_setup_footsteps()
	
	# Permitir setup adicional de subclases
	_on_player_ready()

# 🚶 NUEVO: Setup de sistema de pasos
func _setup_footsteps() -> void:
	footstep_system = FootstepSystem.new()
	add_child(footstep_system)
	footstep_system.initialize(self)
	
	print("  ✅ Footstep system initialized (LOCAL ONLY)")

## Método virtual para subclases
func _on_player_ready() -> void:
	pass

## Configurar control (IA vs Jugador Local vs Red)
func _setup_control() -> void:
	# Modo single player
	if not multiplayer.has_multiplayer_peer():
		is_local_player = not is_ai_controlled
		if is_ai_controlled:
			set_process_input(false)
		return
	
	# Modo multiplayer - verificar ownership
	var my_id = multiplayer.get_unique_id()
	var node_name_as_int = name.to_int() if name.is_valid_int() else -1
	
	is_local_player = (node_name_as_int == my_id) and not is_ai_controlled
	
	# Configurar authority
	if is_local_player:
		set_multiplayer_authority(my_id)
	
	# Deshabilitar input para personajes no locales
	if not is_local_player and not is_ai_controlled:
		set_process_input(false)
	
	print(name, " control setup - Local: ", is_local_player, " | AI: ", is_ai_controlled)

## Aplicar color distintivo en multiplayer
func _apply_player_color() -> void:
	# ✅ NUEVO: No aplicar color a personajes controlados por IA
	if is_ai_controlled:
		return
		
	var hue = randf()
	player_color = Color.from_hsv(hue, 0.7, 1.0)
	
	if animated_sprite:
		animated_sprite.modulate = player_color

# ==================== INPUT Y MOVIMIENTO ====================

func _physics_update(delta: float) -> void:
	# Solo procesar si es jugador local o IA
	if is_local_player or is_ai_controlled:
		get_input()
		super._physics_update(delta)
		
		# Sincronizar estado con otros jugadores
		if is_local_player and multiplayer.has_multiplayer_peer():
			_sync_state(delta)
	if not is_downed():
		_check_for_downed_allies(delta)
	else:
		# Interpolar posición de otros jugadores
		if last_synced_position != Vector2.ZERO:
			global_position = global_position.lerp(last_synced_position, 0.3)
			velocity = last_synced_velocity

## Obtener input (debe ser implementado por subclases)
func get_input() -> void:
	if is_ai_controlled:
		_get_ai_input()
	else:
		_get_player_input()

## Input de IA
func _get_ai_input() -> void:
	if not ai_controller:
		mov_direction = Vector2.ZERO
		return
	
	mov_direction = ai_controller.get_movement_direction()

## Input del jugador (VIRTUAL - implementar en subclases)
func _get_player_input() -> void:
	# Movimiento básico por defecto
	mov_direction = Vector2.ZERO
	if Input.is_action_pressed("move_down"):
		mov_direction += Vector2.DOWN
	if Input.is_action_pressed("move_left"):
		mov_direction += Vector2.LEFT
	if Input.is_action_pressed("move_right"):
		mov_direction += Vector2.RIGHT
	if Input.is_action_pressed("move_up"):
		mov_direction += Vector2.UP

# ==================== IA ====================

## Verificar si debe atacar (para IA)
func should_ai_attack() -> bool:
	if not is_ai_controlled or not ai_controller:
		return false
	return ai_controller.should_attack()

## Obtener objetivo de ataque (para IA)
func get_ai_attack_target() -> Node2D:
	if not is_ai_controlled or not ai_controller:
		return null
	return ai_controller.get_attack_target()

# ==================== DAÑO Y MUERTE ====================

func take_damage(amount: int, direction: Vector2, force: int) -> void:
	super.take_damage(amount, direction, force)

## Método virtual para personalizar recepción de daño
func _on_damage_taken(_amount: int, _direction: Vector2, _force: int) -> void:
	pass

## Determinar si el golpe es crítico (heredado de Character)
func _is_critical_hit(damage: int) -> bool:
	return damage >= combat_stats.base_damage * 2 or randf() < 0.2

# ==================== MUERTE Y RESPAWN ====================

## Muerte unificada
func _on_death() -> void:
	print("🪦 _on_death() called on: ", name, " (AI: ", is_ai_controlled, ")")
	print("   Call stack:")
	print_stack()  
	
	if downed_system and downed_system.is_character_downed(self):
		print("   → Is downed, ignoring death call")
		return
	
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	
	# Animación de muerte
	if state_machine and state_machine.states.has("dead"):
		state_machine.set_state(state_machine.states.dead)
		
		if state_machine.animation_player:
			await state_machine.animation_player.animation_finished
	
	# 🆕 CORREGIDO: Sincronizar muerte sin parámetros
	if (is_local_player or is_ai_controlled) and multiplayer.has_multiplayer_peer():
		_sync_death.rpc()  # ← SIN PARÁMETROS
	
	# Decidir qué hacer tras la muerte
	_handle_post_death()

# 🆕 CORREGIDO: RPC sin parámetros
@rpc("any_peer", "call_local", "reliable")
func _sync_death() -> void:
	if not is_dead:
		die()

## Manejar respawn o game over
func _handle_post_death() -> void:
	# Solo el jugador local o IA en servidor decide
	if not (is_local_player or (is_ai_controlled and multiplayer.is_server())):
		return
	
	await get_tree().create_timer(2.0).timeout
	
	# En multiplayer o con IA, respawnear
	if multiplayer.has_multiplayer_peer() or is_ai_controlled:
		respawn()
	else:
		# Single player - trigger game over
		_trigger_game_over()

## Respawn
func respawn() -> void:
	is_dead = false
	current_hp = combat_stats.max_hp
	
	# Posición aleatoria de respawn
	global_position = Vector2(
		randf_range(100, 900),
		randf_range(100, 500)
	)
	
	# Reactivar colisiones
	collision_layer = 1
	collision_mask = 1
	
	# Volver a estado Idle
	if state_machine and state_machine.states.has("Idle"):
		state_machine.set_state(state_machine.states.Idle)
	
	# Notificar cambio de HP
	if is_local_player:
		health_changed.emit(current_hp, combat_stats.max_hp)
	
	# 🆕 CORREGIDO: Sincronizar respawn
	if (is_local_player or is_ai_controlled) and multiplayer.has_multiplayer_peer():
		_sync_respawn.rpc(global_position)
	
	print(name, " respawned at: ", global_position)

# 🆕 CORREGIDO: RPC de respawn
@rpc("any_peer", "call_local", "reliable")
func _sync_respawn(spawn_pos: Vector2) -> void:
	is_dead = false
	current_hp = combat_stats.max_hp
	global_position = spawn_pos
	collision_layer = 1
	collision_mask = 1
	
	if state_machine and state_machine.states.has("Idle"):
		state_machine.set_state(state_machine.states.Idle)

## Trigger game over (virtual - puede ser sobrescrito)
func _trigger_game_over() -> void:
	get_tree().reload_current_scene()

# ==================== SINCRONIZACIÓN MULTIPLAYER ====================

func _sync_state(_delta: float) -> void:
	# Solo sincronizar si hubo cambios significativos
	var time_since_sync = Time.get_ticks_msec() / 1000.0 - last_sync_time
	
	if time_since_sync < 0.1:  # Limitar a 10 veces por segundo
		return
	
	if global_position.distance_to(last_synced_position) > 1.0 or \
	   velocity.distance_to(last_synced_velocity) > 5.0 or \
	   animated_sprite.flip_h != last_synced_flip:
		
		last_synced_position = global_position
		last_synced_velocity = velocity
		last_synced_flip = animated_sprite.flip_h
		last_sync_time = Time.get_ticks_msec() / 1000.0
		
		rpc("_sync_player_state", global_position, velocity, animated_sprite.flip_h)

@rpc("any_peer", "unreliable")
func _sync_player_state(pos: Vector2, vel: Vector2, flip: bool) -> void:
	var is_authority = not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()
	if is_authority:
		return
	
	last_synced_position = pos
	last_synced_velocity = vel
	if animated_sprite:
		animated_sprite.flip_h = flip

# ==================== UTILIDADES ====================

func get_player_id() -> int:
	return int(name) if name.is_valid_int() else 1

## Para sistema de comunicación
@rpc("any_peer", "call_remote")
func sync_message(message: String, character_type: String, sender_name: String) -> void:
	var canvas_layer = get_tree().get_first_node_in_group("ui_layer")
	if not canvas_layer:
		canvas_layer = get_node_or_null("/root/main/NavigationRegion2D/CanvasLayer")
	
	if canvas_layer:
		var message_display = canvas_layer.get_node_or_null("MessageDisplay")
		if message_display and message_display.has_method("display_message"):
			message_display.display_message(message, sender_name, character_type)
			print("Received message from ", sender_name, ": ", message)

# ==================== OVERHEAD MESSAGES ====================

func show_overhead_message(emoji: String, character_type: String) -> void:
	# Remover indicador anterior si existe
	if current_overhead and is_instance_valid(current_overhead):
		current_overhead.queue_free()
	
	# Obtener config desde HUDManager
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	if not hud_manager or not hud_manager.comm_config:
		return
	
	if not hud_manager.comm_config.enable_overhead_messages:
		return
	
	# Crear nuevo indicador
	var indicator = overhead_indicator_scene.instantiate()
	indicator.config = hud_manager.comm_config
	add_child(indicator)
	
	indicator.set_message(emoji, character_type)
	current_overhead = indicator
	
	print(name, " showing overhead: ", emoji)

## RPC para sincronizar overhead con otros jugadores
@rpc("any_peer", "call_local", "reliable")
func sync_overhead_message(emoji: String, character_type: String) -> void:
	show_overhead_message(emoji, character_type)

# ==================== TYPING INDICATOR ====================

@rpc("any_peer", "call_local", "reliable")
func sync_typing_indicator(should_show: bool) -> void:
	if should_show:
		_show_typing_indicator()
	else:
		_hide_typing_indicator()

func _show_typing_indicator() -> void:
	if current_typing_indicator and is_instance_valid(current_typing_indicator):
		return
	
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	if not hud_manager or not hud_manager.comm_config:
		return
	
	if not hud_manager.comm_config.enable_typing_indicator:
		return
	
	var indicator = typing_indicator_scene.instantiate()
	indicator.config = hud_manager.comm_config
	add_child(indicator)
	current_typing_indicator = indicator

func _hide_typing_indicator() -> void:
	if current_typing_indicator and is_instance_valid(current_typing_indicator):
		current_typing_indicator.remove()
		current_typing_indicator = null

# ✨ NUEVO: Sistema de detección y reanimación de aliados
func _check_for_downed_allies(delta: float) -> void:
	if not downed_system or not downed_system.config.enable_downed_system:
		return
	
	# Solo el jugador local o IA verifica esto
	if not (is_local_player or is_ai_controlled):
		return
	
	# Timer para no verificar cada frame
	revive_check_timer += delta
	if revive_check_timer < revive_check_interval:
		return
	revive_check_timer = 0.0
	
	# Buscar aliado derribado más cercano
	var nearest_downed = _find_nearest_downed_ally()
	
	if nearest_downed:
		var distance = global_position.distance_to(nearest_downed.global_position)
		
		if distance <= downed_system.config.revive_distance:
			# Comenzar a revivir
			if not is_reviving_ally:
				is_reviving_ally = true
				reviving_target = nearest_downed
				_on_start_reviving(nearest_downed)
		else:
			# Fuera de rango
			if is_reviving_ally:
				_stop_reviving()
	else:
		# No hay aliados derribados cerca
		if is_reviving_ally:
			_stop_reviving()

func _find_nearest_downed_ally() -> Character:
	if not downed_system:
		return null
	
	var downed_allies = downed_system.get_all_downed_characters()
	
	if downed_allies.is_empty():
		return null
	
	var nearest: Character = null
	var min_distance: float = INF
	
	for ally in downed_allies:
		if not is_instance_valid(ally) or ally == self:
			continue
		
		var distance = global_position.distance_to(ally.global_position)
		
		if distance < min_distance:
			min_distance = distance
			nearest = ally
	
	return nearest

func _on_start_reviving(target: Character) -> void:
	print(name, " started reviving ", target.name)
	
	# Aquí podrías agregar:
	# - Animación de reanimación
	# - Efectos visuales
	# - Sonidos
	
	# Mensaje contextual
	if downed_system and downed_system.config.send_downed_message:
		var hud_manager = get_tree().get_first_node_in_group("hud_manager")
		if hud_manager and hud_manager.has_method("send_message"):
			var message = "¡Reanimando a " + target.name + "!"
			hud_manager.send_message(message, name, get_character_type(), true)

func _stop_reviving() -> void:
	if is_reviving_ally:
		print(name, " stopped reviving")
		is_reviving_ally = false
		reviving_target = null
