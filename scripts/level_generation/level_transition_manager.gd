extends Node2D
class_name LevelTransitionManager

## Manages level transitions with doors, portals, and animations
## Handles multiplayer synchronization

# ==================== REFERENCES ====================

var transition_portal: Node2D = null
var transition_door: Node2D = null
var transition_area: Area2D = null

# ==================== STATE ====================

var is_transitioning: bool = false
var ready_players: Array[int] = []

# ==================== SIGNALS ====================

signal player_entered_transition
signal transition_started

# ==================== CREATION ====================

## Create transition portal/door at specified position
func create_transition_portal(parent: Node2D, pos: Vector2, config: LevelGeneratorConfig) -> Node2D:
	if config.transition_type == LevelGeneratorConfig.TransitionType.DOOR:
		return _create_door(parent, pos, config)
	elif config.transition_type == LevelGeneratorConfig.TransitionType.PORTAL:
		return _create_portal(parent, pos, config)
	else:
		# Both - create portal (more visually interesting)
		return _create_portal(parent, pos, config)

func _create_door(parent: Node2D, pos: Vector2, config: LevelGeneratorConfig) -> Node2D:
	var door = Node2D.new()
	door.name = "LevelTransitionDoor"
	door.global_position = pos
	parent.add_child(door)
	
	# Visual representation
	var visual = ColorRect.new()
	visual.size = Vector2(40, 60)
	visual.color = Color(0.2, 0.2, 0.2)
	door.add_child(visual)
	
	# Label
	var label = Label.new()
	label.text = "NEXT"
	label.add_theme_font_size_override("font_size", 12)
	label.position = Vector2(5, 15)
	door.add_child(label)
	
	# Trigger area
	var area = Area2D.new()
	area.name = "TriggerArea"
	door.add_child(area)
	
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(50, 80)
	collision.shape = shape
	area.add_child(collision)
	
	# Setup signals
	area.body_entered.connect(func(body): _on_door_entered(body, config))
	
	transition_door = door
	transition_area = area
	
	print("✓ Door transition created at ", pos)
	return door

func _create_portal(parent: Node2D, pos: Vector2, config: LevelGeneratorConfig) -> Node2D:
	var portal = Node2D.new()
	portal.name = "LevelTransitionPortal"
	portal.global_position = pos
	parent.add_child(portal)
	
	# Visual: animated circle
	var visual = ColorRect.new()
	visual.size = Vector2(80, 80)
	visual.color = Color.CYAN
	visual.position = -visual.size / 2
	visual.modulate.a = 0.6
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
	shape.radius = 50
	collision.shape = shape
	area.add_child(collision)
	
	# Setup signals
	area.body_entered.connect(func(body): _on_portal_entered(body, config))
	
	transition_portal = portal
	transition_area = area
	
	print("✓ Portal transition created at ", pos)
	return portal

# ==================== ANIMATIONS ====================

func _animate_portal(visual: ColorRect) -> void:
	var tween = visual.create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	
	# Scale pulse
	tween.tween_property(visual, "scale", Vector2(1.1, 1.1), 1.0)
	tween.tween_property(visual, "scale", Vector2(1.0, 1.0), 1.0)
	
	# Color pulse in background
	var tween2 = visual.create_tween()
	tween2.set_loops()
	tween2.set_trans(Tween.TRANS_SINE)
	tween2.tween_property(visual, "modulate:a", 0.4, 1.0)
	tween2.tween_property(visual, "modulate:a", 0.7, 1.0)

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
	
	var tween = camera.create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	# Slide to right
	tween.tween_property(camera, "global_position:x", camera.global_position.x + 500, duration / 2.0)
	
	# Slide back
	tween.tween_property(camera, "global_position:x", camera.global_position.x, duration / 2.0)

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

# ==================== TRIGGERS ====================

func _on_door_entered(body: Node2D, _config: LevelGeneratorConfig) -> void:
	if not body.is_in_group("playable_character"):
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
	if transition_portal:
		transition_portal.queue_free()
	
	if transition_door:
		transition_door.queue_free()
	
	if transition_area:
		transition_area.queue_free()
