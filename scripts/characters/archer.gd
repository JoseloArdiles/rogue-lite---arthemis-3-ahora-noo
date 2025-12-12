extends PlayerCharacter
class_name Archer

## Archer - Atacante a distancia
## ✅ CORREGIDO: Indicador solo visible para jugador local

# ==================== 📦 PRELOAD DE INDICADORES ====================
const ChargeIndicators = preload("res://scripts/combat/indicators/charge_indicator_types.gd")

# Referencias específicas del Archer
@onready var bow: Node2D = get_node('bow')
@onready var bow_sprite: Sprite2D = bow.get_node('Sprite2D')
@onready var arrow_spawn_point: Marker2D = bow.get_node('ArrowSpawnPoint')

const ARROW_SCENE = preload("res://scenes/arrow.tscn")

# Configuración de arquería
@export_group("Archery Stats")
@export var arrow_speed: float = 400.0
@export var arrow_lifetime: float = 3.0

# Sistema de auto-ataque
@export_group("Auto Attack")
@export var auto_attack_enabled: bool = true
@export var auto_attack_range: float = 350.0
@export var force_auto_attack: bool = false

# Variables internas
var can_shoot: bool = true
var shoot_cooldown_timer: float = 0.0
var nearest_enemy: Enemy = null

# Sistema de Triple Flecha
var triple_arrow_system: ComboChargeSystem = null
var triple_arrow_indicator: ChargeIndicatorBase = null

@export_group("Triple Arrow", "triple_")
@export var triple_enabled: bool = true
@export var triple_hits_required: int = 3
@export var triple_accumulate: bool = false
@export var triple_arrow_count: int = 3
@export var triple_spread_angle: float = 15.0

enum IndicatorType {
	NUMERIC,
	BAR,
	ICONS,
	RADIAL,
	COMBO
}

@export var triple_indicator_type: IndicatorType = IndicatorType.ICONS
@export var triple_indicator_anchor: ChargeIndicatorBase.AnchorPosition = ChargeIndicatorBase.AnchorPosition.OVERHEAD
@export var triple_indicator_offset: Vector2 = Vector2(40, -60)

# ==================== SETUP ====================

func _on_player_ready() -> void:
	add_to_group("archer")
	
	if triple_enabled:
		_setup_triple_arrow_system()
	
	print("Archer initialized - Auto-attack: ", auto_attack_enabled, " | Triple Arrow: ", triple_enabled)

func get_character_type() -> String:
	return "archer"

# ==================== 🎯 SETUP TRIPLE ARROW ====================

func _setup_triple_arrow_system() -> void:
	# Crear sistema de combo
	triple_arrow_system = ComboChargeSystem.new()
	add_child(triple_arrow_system)
	
	triple_arrow_system.charges_required = triple_hits_required
	triple_arrow_system.accumulate_charges = triple_accumulate
	triple_arrow_system.ability_name = "Triple Arrow"
	triple_arrow_system.initialize(self)
	
	# ✅ CORREGIDO: Solo crear indicador si es jugador local
	if is_local_player:
		_create_triple_arrow_indicator()
	
	print("✅ Triple Arrow System initialized for Archer")

func _create_triple_arrow_indicator() -> void:
	# Determinar tipo de indicador usando ChargeIndicators
	match triple_indicator_type:
		IndicatorType.NUMERIC:
			triple_arrow_indicator = ChargeIndicators.NumericChargeIndicator.new()
		IndicatorType.BAR:
			triple_arrow_indicator = ChargeIndicators.BarChargeIndicator.new()
		IndicatorType.ICONS:
			triple_arrow_indicator = ChargeIndicators.IconChargeIndicator.new()
		IndicatorType.RADIAL:
			triple_arrow_indicator = ChargeIndicators.RadialChargeIndicator.new()
		IndicatorType.COMBO:
			triple_arrow_indicator = ChargeIndicators.ComboChargeIndicator.new()
	
	if not triple_arrow_indicator:
		push_error("Failed to create Triple Arrow indicator")
		return
	
	# Configurar posición
	triple_arrow_indicator.anchor = triple_indicator_anchor
	triple_arrow_indicator.offset = triple_indicator_offset
	
	# Agregar al HUD
	var hud = get_tree().get_first_node_in_group("hud_manager")
	if hud:
		hud.add_child(triple_arrow_indicator)
	else:
		get_tree().root.add_child(triple_arrow_indicator)
	
	triple_arrow_indicator.initialize(self, triple_arrow_system)
	
	print("  ✅ Triple Arrow indicator created (LOCAL ONLY): ", triple_indicator_type)

# ==================== PROCESAMIENTO ====================

func _process(delta: float) -> void:
	if is_dead:
		return
	
	# Actualizar timer de cooldown
	if not can_shoot and shoot_cooldown_timer > 0:
		shoot_cooldown_timer -= delta
	
	# Resto del código...
	if is_ai_controlled:
		_process_ai_bow_rotation()
	elif is_local_player:
		_process_player_bow_rotation()

func _process_ai_bow_rotation() -> void:
	var target = get_ai_attack_target()
	
	if is_instance_valid(target):
		var direction_to_target = (target.global_position - global_position).normalized()
		
		if direction_to_target.x > 0 and animated_sprite.flip_h:
			animated_sprite.flip_h = false
		elif direction_to_target.x < 0 and not animated_sprite.flip_h:
			animated_sprite.flip_h = true
		
		bow.rotation = direction_to_target.angle()
		
		if bow.scale.y == 1 and direction_to_target.x < 0:
			bow.scale.y = -1 
		elif bow.scale.y == -1 and direction_to_target.x > 0:
			bow.scale.y = 1
	else:
		if mov_direction.length() > 0.1:
			bow.rotation = mov_direction.angle()
			
			if mov_direction.x > 0 and animated_sprite.flip_h:
				animated_sprite.flip_h = false
			elif mov_direction.x < 0 and not animated_sprite.flip_h:
				animated_sprite.flip_h = true

func _process_player_bow_rotation() -> void:
	var mouse_direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	
	if mouse_direction.x > 0 and animated_sprite.flip_h:
		animated_sprite.flip_h = false
	elif mouse_direction.x < 0 and not animated_sprite.flip_h:
		animated_sprite.flip_h = true
	
	bow.rotation = mouse_direction.angle()
	
	if bow.scale.y == 1 and mouse_direction.x < 0:
		bow.scale.y = -1 
	elif bow.scale.y == -1 and mouse_direction.x > 0:
		bow.scale.y = 1
	
	if auto_attack_enabled:
		_handle_auto_attack()

# ==================== INPUT ====================

func _input(event: InputEvent) -> void:
	if not is_local_player:
		return
	
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if not force_auto_attack:
				auto_attack_enabled = not auto_attack_enabled
				print("Archer Auto-attack: ", "ON" if auto_attack_enabled else "OFF")
			else:
				print("Archer Auto-attack is FORCED - Cannot toggle!")

func _get_player_input() -> void:
	mov_direction = Vector2.ZERO
	if Input.is_action_pressed("move_down"):
		mov_direction += Vector2.DOWN
	if Input.is_action_pressed("move_left"):
		mov_direction += Vector2.LEFT
	if Input.is_action_pressed("move_right"):
		mov_direction += Vector2.RIGHT
	if Input.is_action_pressed("move_up"):
		mov_direction += Vector2.UP
	
	if Input.is_action_just_pressed("move_attack") and can_shoot:
		var mouse_direction = (get_global_mouse_position() - global_position).normalized()
		shoot_arrow(mouse_direction)

func _get_ai_input() -> void:
	super._get_ai_input()
	
	if should_ai_attack() and can_shoot:
		var target = get_ai_attack_target()
		if is_instance_valid(target):
			var direction_to_target = (target.global_position - global_position).normalized()
			shoot_arrow(direction_to_target)

# ==================== AUTO-ATAQUE ====================

func _handle_auto_attack() -> void:
	if force_auto_attack:
		auto_attack_enabled = true
	
	nearest_enemy = _find_nearest_enemy()
	
	if nearest_enemy and can_shoot:
		var distance = global_position.distance_to(nearest_enemy.global_position)
		
		if distance <= auto_attack_range:
			var direction_to_enemy = (nearest_enemy.global_position - global_position).normalized()
			bow.rotation = direction_to_enemy.angle()
			shoot_arrow(direction_to_enemy)

func _find_nearest_enemy() -> Enemy:
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	
	var closest: Enemy = null
	var min_distance = INF
	
	for enemy in enemies:
		if enemy is Enemy and is_instance_valid(enemy) and not enemy.is_dead:
			var distance = global_position.distance_to(enemy.global_position)
			if distance < min_distance:
				min_distance = distance
				closest = enemy
	
	return closest

# ==================== DISPARO ====================

func shoot_arrow(direction: Vector2) -> void:
	if not can_shoot:
		return

	can_shoot = false

	# Sonidos
	AudioManager.play_sfx_at_position(
		"combat/archer/bow_draw",
		global_position,
		AudioManager.config.weapon_volume_modifier,
		"ally_attack"
	)
	await get_tree().create_timer(0.1).timeout

	AudioManager.play_sfx_at_position(
		"combat/archer/arrow_shoot",
		arrow_spawn_point.global_position,
		AudioManager.config.weapon_volume_modifier,
		"ally_attack"
	)
	
	# Crear flecha
	if multiplayer.has_multiplayer_peer():
		rpc("_sync_shoot_arrow", arrow_spawn_point.global_position, direction)
	else:
		_create_arrow_local(arrow_spawn_point.global_position, direction)

	# Cooldown
	await get_tree().create_timer(combat_stats.attack_cooldown).timeout
	can_shoot = true

@rpc("any_peer", "call_local", "reliable")
func _sync_shoot_arrow(spawn_pos: Vector2, direction: Vector2) -> void:
	_create_arrow_local(spawn_pos, direction)

func _create_arrow_local(spawn_pos: Vector2, direction: Vector2) -> void:
	# Verificar si debe usar triple flecha
	if triple_enabled and triple_arrow_system and triple_arrow_system.can_use():
		_shoot_triple_arrow(spawn_pos, direction)
		triple_arrow_system.use_charge()
		return
	
	# Disparo normal
	var arrow = ARROW_SCENE.instantiate()
	
	arrow.set_damage(combat_stats.base_damage)
	arrow.set_knockback(combat_stats.knockback_force)
	arrow.set_direction(direction)
	arrow.set_shooter(self)
	
	arrow.global_position = spawn_pos
	get_tree().root.add_child(arrow)

# ... (dentro de archer.gd)

func _shoot_triple_arrow(spawn_pos: Vector2, center_direction: Vector2) -> void:
	print("🏹 TRIPLE ARROW ACTIVATED!")
	_create_triple_arrow_effect(spawn_pos)
	# Sonidos 
	if is_local_player:
		AudioManager.play_sfx("combat/archer/triple_arrow_shoot", AudioManager.config.weapon_volume_modifier + 3.0)
	else:
		AudioManager.play_sfx_at_position("combat/archer/triple_arrow_shoot", spawn_pos, AudioManager.config.weapon_volume_modifier + 3.0, "ally_attack", 500.0)	
	
	var spread_rad = deg_to_rad(triple_spread_angle)
	var base_angle = center_direction.angle()
	
	for i in triple_arrow_count:
		var offset_index = i - (triple_arrow_count - 1) / 2.0
		var angle = base_angle + (offset_index * spread_rad)
		
		var arrow = ARROW_SCENE.instantiate()
		if arrow.get("can_generate_charge") != null:
			arrow.can_generate_charge = false
		
		arrow.set_damage(combat_stats.base_damage)
		arrow.set_knockback(combat_stats.knockback_force)
		arrow.set_direction(Vector2(cos(angle), sin(angle)))
		arrow.set_shooter(self)
		
		var offset_distance = abs(offset_index) * 5.0
		var perpendicular = Vector2(-sin(angle), cos(angle))
		arrow.global_position = spawn_pos + (perpendicular * offset_distance)
		
		get_tree().root.add_child(arrow)
		
		await get_tree().create_timer(0.02).timeout

func _create_triple_arrow_effect(pos: Vector2) -> void:
	# Ráfaga dorada
	for i in 8:
		var angle = (i / 8.0) * TAU
		var particle_pos = pos + Vector2(cos(angle), sin(angle)) * 20
		
		_create_arrow_particle(particle_pos, Color(1.0, 0.8, 0.0))

func _create_arrow_particle(pos: Vector2, color: Color) -> void:
	var particle = Node2D.new()
	particle.global_position = pos
	get_tree().root.add_child(particle)
	
	var circle = ColorRect.new()
	circle.size = Vector2(6, 6)
	circle.position = Vector2(-3, -3)
	circle.color = color
	particle.add_child(circle)
	
	var tween = particle.create_tween()
	tween.set_parallel(true)
	tween.tween_property(particle, "position", particle.position + Vector2(randf_range(-30, 30), randf_range(-30, 30)), 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "modulate:a", 0.0, 0.5)
	
	await tween.finished
	particle.queue_free()
