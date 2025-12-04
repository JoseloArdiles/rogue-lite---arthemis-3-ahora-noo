extends PlayerCharacter
class_name Cleric

## Cleric - Sanador del equipo
## ✅ CORREGIDO: No puede lanzar mientras recibe daño + indicador solo local

# ==================== 📦 PRELOAD DE INDICADORES ====================
const ChargeIndicators = preload("res://scripts/combat/indicators/charge_indicator_types.gd")

# Referencias específicas del Cleric
@onready var staff: Node2D = get_node('staff')
@onready var staff_sprite: Sprite2D = staff.get_node('Sprite2D')
@onready var cup_spawn_point: Marker2D = staff.get_node('CupSpawnPoint')
@onready var aiming_indicator: AimingIndicator = null

const HEALING_CUP_SCENE = preload("res://scenes/healing_cup.tscn")

# Configuración de curación
@export_group("Healing Stats")
@export var heal_amount: int = 2
@export var cup_speed: float = 250.0
@export var cup_lifetime: float = 2.0
@export var cup_heal_radius: float = 80.0

# Configuración del indicador
@export_group("Aiming System")
@export var aiming_config: AimingIndicatorConfig
@export var enable_aiming_indicator: bool = true

# Variables internas
var can_throw: bool = true
var throw_cooldown_timer: float = 0.0

# ⚡ NUEVO: Control de interrupción por daño
var is_interrupted: bool = false
var interrupt_timer: float = 0.0
const INTERRUPT_DURATION: float = 0.5  # Tiempo bloqueado tras recibir daño

# Sistema de Buff
var buff_charge_system: ComboChargeSystem = null
var buff_indicator: ChargeIndicatorBase = null
var buff_system: BuffSystem = null

@export_group("Combat Buff", "buff_")
@export var buff_enabled: bool = true
@export var buff_heals_required: int = 5
@export var buff_accumulate: bool = false
@export var buff_count_only_effective: bool = false
@export var buff_duration: float = 10.0
@export var buff_stack_mode: int = 0

@export_subgroup("Buff Values", "buff_value_")
@export var buff_value_archer_attack_speed: float = 0.33
@export var buff_value_knight_range: float = 1.5

enum IndicatorType {
	NUMERIC,
	BAR,
	ICONS,
	RADIAL,
	COMBO
}

@export var buff_indicator_type: IndicatorType = IndicatorType.BAR
@export var buff_indicator_anchor: ChargeIndicatorBase.AnchorPosition = ChargeIndicatorBase.AnchorPosition.OVERHEAD
@export var buff_indicator_offset: Vector2 = Vector2(0, -60)

# ==================== SETUP ====================

func _on_player_ready() -> void:
	add_to_group("cleric")
	
	if buff_enabled:
		_setup_buff_system()
	
	print("Cleric initialized | Buff System: ", buff_enabled)
	
	if enable_aiming_indicator and is_local_player:
		_setup_aiming_indicator()

func get_character_type() -> String:
	return "cleric"

# ==================== 💊 SETUP BUFF SYSTEM ====================

func _setup_buff_system() -> void:
	# Obtener BuffSystem global
	if has_node("/root/BuffSystemGlobal"):
		var buff_global = get_node("/root/BuffSystemGlobal")
		buff_system = buff_global.get_buff_system()
	else:
		buff_system = get_tree().get_first_node_in_group("buff_system")
		
		if not buff_system:
			buff_system = BuffSystem.new()
			buff_system.name = "BuffSystem"
			get_tree().root.add_child(buff_system)
			buff_system.add_to_group("buff_system")
			print("✅ BuffSystem created (fallback)")
	
	print("✅ BuffSystem obtained: ", buff_system)
	
	# Crear sistema de combo
	buff_charge_system = ComboChargeSystem.new()
	add_child(buff_charge_system)
	
	buff_charge_system.charges_required = buff_heals_required
	buff_charge_system.accumulate_charges = buff_accumulate
	buff_charge_system.ability_name = "Combat Buff"
	buff_charge_system.initialize(self)
	
	# ✅ CORREGIDO: Solo crear indicador si es jugador local
	if is_local_player:
		_create_buff_indicator()
	
	print("✅ Buff System initialized for Cleric")

func _create_buff_indicator() -> void:
	# Determinar tipo de indicador usando ChargeIndicators
	match buff_indicator_type:
		IndicatorType.NUMERIC:
			buff_indicator = ChargeIndicators.NumericChargeIndicator.new()
		IndicatorType.BAR:
			buff_indicator = ChargeIndicators.BarChargeIndicator.new()
		IndicatorType.ICONS:
			buff_indicator = ChargeIndicators.IconChargeIndicator.new()
		IndicatorType.RADIAL:
			buff_indicator = ChargeIndicators.RadialChargeIndicator.new()
		IndicatorType.COMBO:
			buff_indicator = ChargeIndicators.ComboChargeIndicator.new()
	
	if not buff_indicator:
		return
	
	# Configurar posición
	buff_indicator.anchor = buff_indicator_anchor
	buff_indicator.offset = buff_indicator_offset
	
	# Agregar al HUD
	var hud = get_tree().get_first_node_in_group("hud_manager")
	if hud:
		hud.add_child(buff_indicator)
	else:
		get_tree().root.add_child(buff_indicator)
	
	buff_indicator.initialize(self, buff_charge_system)
	
	print("  ✅ Buff indicator created (LOCAL ONLY): ", buff_indicator_type)

# ==================== PROCESAMIENTO ====================

func _process(_delta: float) -> void:
	if is_dead:
		return
	
	if not can_throw and throw_cooldown_timer > 0:
		throw_cooldown_timer -= _delta
	
	# ⚡ NUEVO: Actualizar timer de interrupción
	if is_interrupted:
		interrupt_timer -= _delta
		if interrupt_timer <= 0.0:
			is_interrupted = false
			print(name, " - Can cast again!")
	
	if is_ai_controlled:
		_process_ai_staff_rotation()
	elif is_local_player:
		_process_player_staff_rotation()

func _process_ai_staff_rotation() -> void:
	var target = get_ai_attack_target()
	
	if is_instance_valid(target):
		var direction_to_target = (target.global_position - global_position).normalized()
		
		if direction_to_target.x > 0 and animated_sprite.flip_h:
			animated_sprite.flip_h = false
		elif direction_to_target.x < 0 and not animated_sprite.flip_h:
			animated_sprite.flip_h = true
		
		staff.rotation = direction_to_target.angle()
		
		if staff.scale.y == 1 and direction_to_target.x < 0:
			staff.scale.y = -1 
		elif staff.scale.y == -1 and direction_to_target.x > 0:
			staff.scale.y = 1
	else:
		if mov_direction.length() > 0.1:
			staff.rotation = mov_direction.angle()
			
			if mov_direction.x > 0 and animated_sprite.flip_h:
				animated_sprite.flip_h = false
			elif mov_direction.x < 0 and not animated_sprite.flip_h:
				animated_sprite.flip_h = true

func _process_player_staff_rotation() -> void:
	var mouse_direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	
	if mouse_direction.x > 0 and animated_sprite.flip_h:
		animated_sprite.flip_h = false
	elif mouse_direction.x < 0 and not animated_sprite.flip_h:
		animated_sprite.flip_h = true
	
	staff.rotation = mouse_direction.angle()
	
	if staff.scale.y == 1 and mouse_direction.x < 0:
		staff.scale.y = -1 
	elif staff.scale.y == -1 and mouse_direction.x > 0:
		staff.scale.y = 1

# ==================== INPUT ====================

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
	
	# ✅ CORREGIDO: Solo lanzar si NO está interrumpido
	if Input.is_action_just_pressed("move_attack"):
		if can_throw and not is_interrupted:
			var mouse_direction = (get_global_mouse_position() - global_position).normalized()
			throw_healing_cup(mouse_direction)
		elif is_interrupted:
			print(name, " - Cannot cast! Just took damage!")

func _get_ai_input() -> void:
	super._get_ai_input()
	
	# ✅ CORREGIDO: IA tampoco puede lanzar si está interrumpida
	if should_ai_attack() and can_throw and not is_interrupted:
		var target = get_ai_attack_target()
		if is_instance_valid(target):
			var direction_to_target = (target.global_position - global_position).normalized()
			throw_healing_cup(direction_to_target)
			print("AI Cleric healing: ", target.name)

# ⚡ NUEVO: Override de take_damage para interrumpir lanzamiento
func _on_damage_taken(amount: int, _direction: Vector2, _force: int) -> void:
	# Interrumpir cualquier lanzamiento en curso
	is_interrupted = true
	interrupt_timer = INTERRUPT_DURATION
	
	print(name, " - Interrupted by damage! (", amount, " HP)")

# ==================== CURACIÓN ====================

func throw_healing_cup(direction: Vector2) -> void:
	AudioManager.play_sfx_at_position(
		"combat/cleric/cup_throw",
		cup_spawn_point.global_position,
		AudioManager.config.weapon_volume_modifier,
		"ally_attack"
	)
	
	if multiplayer.has_multiplayer_peer():
		rpc("_sync_throw_cup", cup_spawn_point.global_position, direction)
	else:
		_create_cup_local(cup_spawn_point.global_position, direction)
	
	if aiming_indicator:
		aiming_indicator.set_on_cooldown(true)
	
	can_throw = false
	await get_tree().create_timer(combat_stats.attack_cooldown).timeout
	can_throw = true
	
	if aiming_indicator:
		aiming_indicator.set_on_cooldown(false)
	
	if is_ai_controlled:
		print("AI Cleric threw healing cup!")
	
	can_throw = false
	throw_cooldown_timer = combat_stats.attack_cooldown
	
	await get_tree().create_timer(combat_stats.attack_cooldown).timeout
	can_throw = true

@rpc("any_peer", "call_local", "reliable")
func _sync_throw_cup(spawn_pos: Vector2, direction: Vector2) -> void:
	_create_cup_local(spawn_pos, direction)

func _create_cup_local(spawn_pos: Vector2, direction: Vector2) -> void:
	var should_buff = buff_enabled and buff_charge_system and buff_charge_system.can_use()
	
	var cup = HEALING_CUP_SCENE.instantiate()
	
	cup.heal_amount = heal_amount
	cup.speed = cup_speed
	cup.lifetime = cup_lifetime
	cup.heal_radius = cup_heal_radius
	cup.set_direction(direction)
	cup.set_shooter(self)
	
	if should_buff:
		cup.set_meta("apply_buff", true)
		cup.set_meta("buff_cleric", self)
	
	cup.global_position = spawn_pos
	get_tree().root.add_child(cup)

# ==================== BUFF APPLICATION ====================

func apply_buff_to_target(target: Character) -> void:
	if not buff_system or not is_instance_valid(target):
		return
	
	print("💊 Cleric applying buff to: ", target.name)
	
	var buff_type: BuffSystem.BuffType
	var buff_value: float
	
	if target is Archer:
		buff_type = BuffSystem.BuffType.ATTACK_SPEED
		buff_value = buff_value_archer_attack_speed
		print("  → Attack Speed Buff: ", buff_value, "x")
	
	elif target is Knight:
		buff_type = BuffSystem.BuffType.ATTACK_RANGE
		buff_value = buff_value_knight_range
		print("  → Attack Range Buff: ", buff_value, "x")
	
	elif target is Cleric:
		if target != self and target.buff_enabled and target.buff_charge_system:
			target.buff_charge_system.add_charge()
			print("  → Charged ally Cleric's buff!")
		return
	
	else:
		print("  ✗ Unknown character type, no buff applied")
		return
	
	buff_system.apply_buff(
		target,
		buff_type,
		buff_value,
		buff_duration,
		self,
		buff_stack_mode
	)
	
	_create_buff_application_effect(target)
	AudioManager.play_sfx("combat/cleric/buff_apply", 0.0)
	buff_charge_system.use_charge()

func _create_buff_application_effect(target: Character) -> void:
	var flash = Node2D.new()
	flash.global_position = target.global_position
	get_tree().root.add_child(flash)
	
	for i in 3:
		await get_tree().create_timer(0.1).timeout
		
		var ring = _create_buff_ring(Color(1.0, 0.8, 0.0, 0.6))
		flash.add_child(ring)
		
		var tween = ring.create_tween()
		tween.set_parallel(true)
		tween.tween_property(ring, "scale", Vector2(3, 3), 0.6).set_ease(Tween.EASE_OUT)
		tween.tween_property(ring, "modulate:a", 0.0, 0.6)
	
	await get_tree().create_timer(1.0).timeout
	flash.queue_free()

func _create_buff_ring(color: Color) -> Polygon2D:
	var ring = Polygon2D.new()
	var points = PackedVector2Array()
	var segments = 32
	var radius = 30.0
	
	for i in segments:
		var angle = (i / float(segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	ring.polygon = points
	ring.color = color
	return ring

# ==================== AIMING INDICATOR ====================

func _setup_aiming_indicator() -> void:
	if not aiming_config:
		var default_config_path = "res://resources/default_aiming_config.tres"
		if ResourceLoader.exists(default_config_path):
			aiming_config = load(default_config_path)
		else:
			aiming_config = AimingIndicatorConfig.new()
			push_warning("Cleric: No aiming config found, using defaults")
	
	var AimingIndicatorScene = preload("res://scripts/combat/aiming_indicator.gd")
	aiming_indicator = AimingIndicatorScene.new()
	aiming_indicator.config = aiming_config
	add_child(aiming_indicator)
	
	aiming_indicator.initialize(
		self,
		cup_speed,
		cup_lifetime,
		cup_heal_radius
	)
	
	print("  ✅ Aiming indicator initialized for Cleric")
