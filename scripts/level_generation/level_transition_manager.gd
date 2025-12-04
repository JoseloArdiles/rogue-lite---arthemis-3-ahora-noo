extends Node2D
class_name LevelTransitionManager

## Manages level transitions with doors, portals, and animations
## ✨ REFACTORIZADO: Estados de puerta, atracción de jugadores, teleport vs smooth

# ==================== ENUMS ====================

enum DoorState {
	CLOSED,
	OPENING,
	OPEN
}

# ==================== REFERENCES ====================

var transition_portal: Node2D = null
var transition_door: Node2D = null
var transition_area: Area2D = null
var current_config: LevelGeneratorConfig = null

# ==================== STATE ====================

var is_transitioning: bool = false
var ready_players: Array[int] = []
var door_state: DoorState = DoorState.CLOSED
var is_attracting: bool = false
var attract_timer: float = 0.0

# ==================== SIGNALS ====================

signal player_entered_transition
signal transition_started
signal door_opened
signal portal_spawned

# ==================== PROCESS ====================

func _process(delta: float) -> void:
	if is_attracting and transition_area:
		_attract_nearby_players(delta)

# ==================== CREATION ====================

## Create transition portal/door at specified position
func create_transition_portal(parent: Node2D, pos: Vector2, config: LevelGeneratorConfig) -> Node2D:
	current_config = config
	
	if config.transition_type == LevelGeneratorConfig.TransitionType.DOOR:
		return _create_door(parent, pos, config)
	elif config.transition_type == LevelGeneratorConfig.TransitionType.PORTAL:
		return _create_portal(parent, pos, config)
	else:
		# Both - create door by default
		return _create_door(parent, pos, config)

# ==================== 🆕 DOOR (REFACTORIZADO) ====================

func _create_door(parent: Node2D, pos: Vector2, config: LevelGeneratorConfig) -> Node2D:
	var door = Node2D.new()
	door.name = "LevelTransitionDoor"
	door.global_position = pos
	parent.add_child(door)
	
	# Visual representation - CERRADA por defecto
	var visual = _create_door_visual(config, DoorState.CLOSED)
	visual.name = "DoorVisual"
	door.add_child(visual)
	
	# Frame decorativo
	var frame = _create_door_frame()
	frame.name = "DoorFrame"
	door.add_child(frame)
	
	# Label indicador
	var label = Label.new()
	label.text = "LOCKED"
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color.RED)
	label.position = Vector2(-25, -40)
	label.name = "StatusLabel"
	door.add_child(label)
	
	# Trigger area
	var area = Area2D.new()
	area.name = "TriggerArea"
	door.add_child(area)
	
	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = config.transition_attract_radius
	collision.shape = shape
	area.add_child(collision)
	
	# Setup collision layers
	area.collision_layer = 0
	area.collision_mask = constants.LAYERS.PLAYERS
	
	# Setup signals
	area.body_entered.connect(func(body): _on_door_entered(body, config))
	
	transition_door = door
	transition_area = area
	door_state = DoorState.CLOSED
	
	print("✅ Door transition created at ", pos, " (CLOSED)")
	return door

func _create_door_visual(config: LevelGeneratorConfig, state: DoorState) -> Control:
	"""Crear visual de puerta con estilo mejorado"""
	var container = Control.new()
	container.custom_minimum_size = Vector2(60, 80)
	
	# Puerta principal
	var door_rect = ColorRect.new()
	door_rect.size = Vector2(60, 80)
	door_rect.position = Vector2(-30, -40)
	
	match state:
		DoorState.CLOSED:
			door_rect.color = Color(0.3, 0.2, 0.15)  # Marrón oscuro
		DoorState.OPEN:
			door_rect.color = Color(0.2, 0.2, 0.2, 0.3)  # Gris transparente
	
	container.add_child(door_rect)
	
	# Añadir profundidad si está habilitado
	if config.placeholder_add_depth and state == DoorState.CLOSED:
		var shadow = ColorRect.new()
		shadow.size = Vector2(60, 4)
		shadow.position = Vector2(-30, 36)
		shadow.color = Color(0.1, 0.1, 0.1, 0.5)
		container.add_child(shadow)
		
		# Detalles de la puerta
		var detail1 = ColorRect.new()
		detail1.size = Vector2(50, 2)
		detail1.position = Vector2(-25, -20)
		detail1.color = Color(0.4, 0.3, 0.2)
		container.add_child(detail1)
		
		var detail2 = ColorRect.new()
		detail2.size = Vector2(50, 2)
		detail2.position = Vector2(-25, 0)
		detail2.color = Color(0.4, 0.3, 0.2)
		container.add_child(detail2)
	
	# Añadir borde si está habilitado
	if config.placeholder_add_borders:
		door_rect.draw_polygon
		# Nota: Para bordes reales necesitaríamos usar draw() override
		# Por ahora usamos un ColorRect delgado alrededor
	
	return container

func _create_door_frame() -> Control:
	"""Crear marco decorativo de la puerta"""
	var frame = Control.new()
	
	# Marco izquierdo
	var left = ColorRect.new()
	left.size = Vector2(8, 90)
	left.position = Vector2(-38, -45)
	left.color = Color(0.25, 0.25, 0.25)
	frame.add_child(left)
	
	# Marco derecho
	var right = ColorRect.new()
	right.size = Vector2(8, 90)
	right.position = Vector2(30, -45)
	right.color = Color(0.25, 0.25, 0.25)
	frame.add_child(right)
	
	# Marco superior
	var top = ColorRect.new()
	top.size = Vector2(76, 8)
	top.position = Vector2(-38, -45)
	top.color = Color(0.25, 0.25, 0.25)
	frame.add_child(top)
	
	return frame

## Abrir la puerta (llamar cuando se complete la ronda)
func open_door() -> void:
	if door_state != DoorState.CLOSED:
		return
	
	if not transition_door:
		push_warning("No door to open!")
		return
	
	door_state = DoorState.OPENING
	print("🚪 Opening door...")
	
	# Actualizar visual
	var visual = transition_door.get_node_or_null("DoorVisual")
	if visual:
		var door_rect = visual.get_child(0) as ColorRect
		if door_rect:
			var tween = create_tween()
			tween.set_trans(Tween.TRANS_SINE)
			tween.set_ease(Tween.EASE_IN_OUT)
			
			# Cambiar color a abierto
			tween.tween_property(door_rect, "color", Color(0.2, 0.2, 0.2, 0.3), 0.5)
			tween.parallel().tween_property(door_rect, "position:x", door_rect.position.x - 50, 0.5)
			
			await tween.finished
	
	# Actualizar label
	var label = transition_door.get_node_or_null("StatusLabel")
	if label:
		label.text = "ENTER"
		label.add_theme_color_override("font_color", Color.GREEN)
	
	door_state = DoorState.OPEN
	is_attracting = true
	
	door_opened.emit()
	print("✅ Door opened - Attracting players")

# ==================== 🆕 PORTAL (REFACTORIZADO) ====================

func _create_portal(parent: Node2D, pos: Vector2, config: LevelGeneratorConfig) -> Node2D:
	var portal = Node2D.new()
	portal.name = "LevelTransitionPortal"
	portal.global_position = pos
	parent.add_child(portal)
	
	# Visual: animated circle con estilo mejorado
	var visual = _create_portal_visual(config)
	visual.name = "PortalVisual"
	portal.add_child(visual)
	
	# Animation
	if config.portal_animation_enabled:
		_animate_portal(visual)
	
	# Trigger area
	var area = Area2D.new()
	area.name = "TriggerArea"
	portal.add_child(area)
	
	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = config.transition_attract_radius
	collision.shape = shape
	area.add_child(collision)
	
	# Setup collision
	area.collision_layer = 0
	area.collision_mask = constants.LAYERS.PLAYERS
	
	# Setup signals
	area.body_entered.connect(func(body): _on_portal_entered(body, config))
	
	transition_portal = portal
	transition_area = area
	is_attracting = true
	
	portal_spawned.emit()
	print("✅ Portal spawned at ", pos, " - Attracting players")
	return portal

func _create_portal_visual(_config: LevelGeneratorConfig) -> Control:
	"""Crear visual de portal con estilo mejorado"""
	var container = Control.new()
	
	# Círculo exterior (glow)
	var outer = ColorRect.new()
	outer.size = Vector2(120, 120)
	outer.position = Vector2(-60, -60)
	outer.color = Color(0.0, 1.0, 1.0, 0.3)
	container.add_child(outer)
	
	# Círculo medio
	var middle = ColorRect.new()
	middle.size = Vector2(90, 90)
	middle.position = Vector2(-45, -45)
	middle.color = Color(0.0, 0.8, 1.0, 0.5)
	container.add_child(middle)
	
	# Círculo interior
	var inner = ColorRect.new()
	inner.size = Vector2(60, 60)
	inner.position = Vector2(-30, -30)
	inner.color = Color(0.0, 0.6, 1.0, 0.7)
	container.add_child(inner)
	
	# Hacer círculos "redondos" simulando con shader (placeholder)
	# TODO: Usar shader o TextureRect con círculo real
	
	return container

# ==================== ANIMATIONS ====================

func _animate_portal(visual: Control) -> void:
	var tween = visual.create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	
	# Scale pulse
	tween.tween_property(visual, "scale", Vector2(1.15, 1.15), 1.0)
	tween.tween_property(visual, "scale", Vector2(1.0, 1.0), 1.0)
	
	# Rotation
	var tween2 = visual.create_tween()
	tween2.set_loops()
	tween2.tween_property(visual, "rotation", TAU, 3.0)
	
	# Color pulse
	var outer = visual.get_child(0) as ColorRect
	if outer:
		var tween3 = outer.create_tween()
		tween3.set_loops()
		tween3.set_trans(Tween.TRANS_SINE)
		tween3.tween_property(outer, "modulate:a", 0.2, 1.0)
		tween3.tween_property(outer, "modulate:a", 0.5, 1.0)

func play_transition_animation(animation_type: int, duration: float) -> void:
	match animation_type:
		LevelGeneratorConfig.TransitionAnimation.FADE:
			_animate_fade(duration)
		LevelGeneratorConfig.TransitionAnimation.SLIDE:
			_animate_slide(duration)
		LevelGeneratorConfig.TransitionAnimation.ZOOM:
			_animate_zoom(duration)
		LevelGeneratorConfig.TransitionAnimation.SPIN:
			_animate_spin(duration)

func _animate_fade(duration: float) -> void:
	var camera = get_viewport().get_camera_2d()
	if not camera:
		return
	
	var overlay = CanvasLayer.new()
	overlay.layer = 100
	add_child(overlay)
	
	var rect = ColorRect.new()
	rect.color = Color.BLACK
	rect.anchors_preset = Control.PRESET_FULL_RECT
	overlay.add_child(rect)
	
	rect.modulate.a = 0.0
	
	var tween = rect.create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	# Fade in
	tween.tween_property(rect, "modulate:a", 1.0, duration / 2.0)
	
	# Fade out
	tween.tween_property(rect, "modulate:a", 0.0, duration / 2.0)
	
	await tween.finished
	overlay.queue_free()

func _animate_slide(duration: float) -> void:
	var camera = get_viewport().get_camera_2d()
	if not camera:
		return
	
	var original_pos = camera.global_position
	
	var tween = camera.create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	# Slide to right
	tween.tween_property(camera, "global_position:x", original_pos.x + 500, duration / 2.0)
	
	# Slide back
	tween.tween_property(camera, "global_position:x", original_pos.x, duration / 2.0)

func _animate_zoom(duration: float) -> void:
	var camera = get_viewport().get_camera_2d()
	if not camera:
		return
	
	var original_zoom = camera.zoom
	
	var tween = camera.create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	# Zoom in
	tween.tween_property(camera, "zoom", original_zoom * 1.5, duration / 2.0)
	
	# Zoom out
	tween.tween_property(camera, "zoom", original_zoom, duration / 2.0)

func _animate_spin(duration: float) -> void:
	var camera = get_viewport().get_camera_2d()
	if not camera:
		return
	
	var original_rotation = camera.rotation
	
	var tween = camera.create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	tween.tween_property(camera, "rotation", original_rotation + TAU, duration)
	
	camera.rotation = original_rotation

# ==================== 🆕 PLAYER ATTRACTION ====================

func _attract_nearby_players(delta: float) -> void:
	if not transition_area or not current_config:
		return
	
	var bodies = transition_area.get_overlapping_bodies()
	
	for body in bodies:
		if not body.is_in_group("playable_character"):
			continue
		
		var character = body as Character
		if not character or character.is_dead:
			continue
		
		var direction = (global_position - character.global_position).normalized()
		var distance = character.global_position.distance_to(global_position)
		
		# Aplicar atracción según modo
		match current_config.transition_mode:
			LevelGeneratorConfig.TransitionMode.TELEPORT:
				# Si está muy cerca, teleportar
				if distance < 30.0:
					_trigger_transition(character)
			
			LevelGeneratorConfig.TransitionMode.SMOOTH:
				# Aplicar fuerza de atracción
				var force = direction * current_config.transition_attract_force * delta
				
				# Aumentar fuerza cerca del centro
				var force_multiplier = 1.0 + (1.0 - (distance / current_config.transition_attract_radius))
				force *= force_multiplier
				
				# Aplicar al personaje
				if character.has_method("apply_external_force"):
					character.apply_external_force(force)
				else:
					# Fallback: modificar velocity directamente
					if "velocity" in character:
						character.velocity += force
				
				# Si está muy cerca, trigger
				if distance < 20.0:
					_trigger_transition(character)

func _trigger_transition(character: Character) -> void:
	"""Trigger cuando un personaje entra en el centro"""
	print("🌀 ", character.name, " entered transition!")
	player_entered_transition.emit()
	
	if multiplayer.has_multiplayer_peer():
		rpc("_sync_transition_entered", character.name)

# ==================== TRIGGERS ====================

func _on_door_entered(body: Node2D, _config: LevelGeneratorConfig) -> void:
	if not body.is_in_group("playable_character"):
		return
	
	# Solo trigger si la puerta está abierta
	if door_state != DoorState.OPEN:
		print("⚠️ Door is locked!")
		return
	
	print("🚪 Player entered door: ", body.name)
	player_entered_transition.emit()
	
	if multiplayer.has_multiplayer_peer():
		rpc("_sync_transition_entered", body.name)

func _on_portal_entered(body: Node2D, _config: LevelGeneratorConfig) -> void:
	if not body.is_in_group("playable_character"):
		return
	
	print("✨ Player entered portal: ", body.name)
	player_entered_transition.emit()
	
	if multiplayer.has_multiplayer_peer():
		rpc("_sync_transition_entered", body.name)

# ==================== MULTIPLAYER SYNC ====================

@rpc("any_peer", "call_local", "reliable")
func _sync_transition_entered(player_name: String) -> void:
	var player_id = int(player_name) if player_name.is_valid_int() else -1
	
	if not player_id in ready_players:
		ready_players.append(player_id)
	
	# Check if all players are ready
	var player_count = multiplayer.get_peers().size() + 1
	
	if ready_players.size() >= player_count:
		_start_multiplayer_transition()

func _start_multiplayer_transition() -> void:
	print("🔄 Starting multiplayer transition...")
	transition_started.emit()
	ready_players.clear()

# ==================== CLEANUP ====================

func cleanup() -> void:
	is_attracting = false
	
	if transition_portal:
		transition_portal.queue_free()
		transition_portal = null
	
	if transition_door:
		transition_door.queue_free()
		transition_door = null
	
	if transition_area:
		transition_area = null
	
	door_state = DoorState.CLOSED
