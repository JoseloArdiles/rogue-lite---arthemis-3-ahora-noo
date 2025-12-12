extends Node2D
class_name BossTelegraphSystem

## 🎯 SISTEMA DE TELEGRAFÍA PARA BOSS
## Muestra indicadores visuales antes de cada ataque

# ==================== 📦 CONFIGURACIÓN ====================

@export var config: BossTelegraphConfig

# ==================== 📡 SEÑALES ====================

signal telegraph_started(attack_name: String)
signal telegraph_completed(attack_name: String)

# ==================== 💾 ESTADO ====================

var is_active: bool = false
var current_telegraph: Node2D = null
var telegraph_timer: float = 0.0
var telegraph_duration: float = 0.0
var current_attack: String = ""

# ==================== 🛠️ SETUP ====================

func _ready() -> void:
	if not config:
		config = BossTelegraphConfig.new()
		push_warning("BossTelegraphSystem: No config assigned, using defaults")
	
	set_process(false)
	print("BossTelegraphSystem initialized")

# ==================== 🎯 API PRINCIPAL ====================

## Mostrar telegraph circular (para Body Slam, explosiones, etc.)
## ✅ FIXED: Renombrado 'position' a 'target_pos'
func show_circle_telegraph(target_pos: Vector2, radius: float, attack_name: String = "", danger_level: float = 0.5) -> void:
	_cleanup_current_telegraph()
	
	current_attack = attack_name
	telegraph_duration = config.get_duration_for_attack(attack_name) if attack_name else config.telegraph_duration
	telegraph_timer = 0.0
	is_active = true
	
	# Crear nodo de telegraph
	current_telegraph = Node2D.new()
	current_telegraph.global_position = target_pos
	current_telegraph.z_index = 100
	get_tree().root.add_child(current_telegraph)
	
	# Crear círculo visual
	var circle = _create_circle_visual(radius, danger_level)
	current_telegraph.add_child(circle)
	
	# Crear borde
	var border = _create_circle_border(radius)
	current_telegraph.add_child(border)
	
	# Partículas opcionales
	if config.enable_particles:
		_spawn_telegraph_particles(target_pos, radius)
	
	# Sonido
	if config.play_telegraph_sound:
		AudioManager.play_sfx_at_position(
			config.telegraph_sound,
			target_pos,
			config.telegraph_volume,
			"boss"
		)
	
	set_process(true)
	telegraph_started.emit(attack_name)
	
	print("🎯 Circle telegraph started: ", attack_name, " at ", target_pos)

## Mostrar telegraph de línea (para proyectiles direccionales)
func show_line_telegraph(start_pos: Vector2, direction: Vector2, length: float, attack_name: String = "") -> void:
	_cleanup_current_telegraph()
	
	current_attack = attack_name
	telegraph_duration = config.get_duration_for_attack(attack_name) if attack_name else config.telegraph_duration
	telegraph_timer = 0.0
	is_active = true
	
	# Crear nodo de telegraph
	current_telegraph = Node2D.new()
	current_telegraph.global_position = start_pos
	current_telegraph.z_index = 100
	get_tree().root.add_child(current_telegraph)
	
	# Crear línea visual
	var line = _create_line_visual(direction, length)
	current_telegraph.add_child(line)
	
	# Sonido
	if config.play_telegraph_sound:
		AudioManager.play_sfx_at_position(
			config.telegraph_sound,
			start_pos,
			config.telegraph_volume,
			"boss"
		)
	
	set_process(true)
	telegraph_started.emit(attack_name)
	
	print("🎯 Line telegraph started: ", attack_name)

## Mostrar telegraph de área rectangular (para barridos)
## ✅ FIXED: Renombrado 'position' a 'target_pos' y 'rotation' a 'angle'
func show_rectangle_telegraph(target_pos: Vector2, size: Vector2, angle: float = 0.0, attack_name: String = "") -> void:
	_cleanup_current_telegraph()
	
	current_attack = attack_name
	telegraph_duration = config.get_duration_for_attack(attack_name) if attack_name else config.telegraph_duration
	telegraph_timer = 0.0
	is_active = true
	
	# Crear nodo de telegraph
	current_telegraph = Node2D.new()
	current_telegraph.global_position = target_pos
	current_telegraph.rotation = angle
	current_telegraph.z_index = 100
	get_tree().root.add_child(current_telegraph)
	
	# Crear rectángulo visual
	var rect = _create_rectangle_visual(size)
	current_telegraph.add_child(rect)
	
	set_process(true)
	telegraph_started.emit(attack_name)

## Mostrar telegraph de múltiples proyectiles (Document Storm)
func show_multi_projectile_telegraph(origin: Vector2, directions: Array, attack_name: String = "") -> void:
	_cleanup_current_telegraph()
	
	current_attack = attack_name
	telegraph_duration = config.get_duration_for_attack(attack_name) if attack_name else config.telegraph_duration
	telegraph_timer = 0.0
	is_active = true
	
	# Crear nodo de telegraph
	current_telegraph = Node2D.new()
	current_telegraph.global_position = origin
	current_telegraph.z_index = 100
	get_tree().root.add_child(current_telegraph)
	
	# Crear línea para cada dirección
	for direction in directions:
		var line = _create_line_visual(direction, config.projectile_line_length)
		current_telegraph.add_child(line)
	
	set_process(true)
	telegraph_started.emit(attack_name)
	
	print("🎯 Multi-projectile telegraph started: ", directions.size(), " directions")

## Cancelar telegraph actual
func cancel_telegraph() -> void:
	if not is_active:
		return
	
	_cleanup_current_telegraph()
	is_active = false
	set_process(false)
	
	print("❌ Telegraph cancelled")

# ==================== 🔄 ACTUALIZACIÓN ====================

func _process(delta: float) -> void:
	if not is_active or not current_telegraph:
		return
	
	telegraph_timer += delta
	
	# Actualizar efectos visuales
	_update_visual_effects(delta)
	
	# Verificar si completó
	if telegraph_timer >= telegraph_duration:
		_complete_telegraph()

func _update_visual_effects(_delta: float) -> void:
	if not current_telegraph:
		return
	
	var progress = telegraph_timer / telegraph_duration
	
	# Efecto de pulso
	if config.enable_pulse:
		var pulse = 1.0 + (config.pulse_magnitude - 1.0) * sin(progress * PI * 2.0 * (telegraph_duration / config.pulse_duration))
		current_telegraph.scale = Vector2(pulse, pulse)
	
	# Efecto de parpadeo
	if config.enable_blink:
		var blink = config.blink_min_alpha + (1.0 - config.blink_min_alpha) * (0.5 + 0.5 * sin(progress * TAU * config.blink_speed))
		current_telegraph.modulate.a = blink

func _complete_telegraph() -> void:
	if not is_active:
		return
	
	var completed_attack = current_attack
	
	_cleanup_current_telegraph()
	is_active = false
	set_process(false)
	
	telegraph_completed.emit(completed_attack)
	
	print("✅ Telegraph completed: ", completed_attack)

# ==================== 🎨 CREACIÓN DE VISUALES ====================

func _create_circle_visual(radius: float, danger_level: float) -> Polygon2D:
	var circle = Polygon2D.new()
	var points = PackedVector2Array()
	
	for i in config.circle_segments:
		var angle = (i / float(config.circle_segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	circle.polygon = points
	circle.color = config.get_color_by_danger(danger_level)
	
	return circle

func _create_circle_border(radius: float) -> Line2D:
	var border = Line2D.new()
	
	var points = PackedVector2Array()
	for i in config.circle_segments + 1:
		var angle = (i / float(config.circle_segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	border.points = points
	border.width = config.border_width
	border.default_color = config.border_color
	border.closed = true
	border.antialiased = true
	
	return border

func _create_line_visual(direction: Vector2, length: float) -> Line2D:
	var line = Line2D.new()
	
	var end_point = direction.normalized() * length
	line.points = PackedVector2Array([Vector2.ZERO, end_point])
	line.width = config.projectile_line_width
	line.default_color = config.telegraph_color
	line.antialiased = true
	
	# Agregar punta de flecha
	var arrow_size = 10.0
	var arrow_angle = 0.5
	var arrow_left = end_point + direction.normalized().rotated(PI - arrow_angle) * arrow_size
	var arrow_right = end_point + direction.normalized().rotated(PI + arrow_angle) * arrow_size
	
	line.add_point(arrow_left)
	line.add_point(end_point)
	line.add_point(arrow_right)
	
	return line

func _create_rectangle_visual(size: Vector2) -> Polygon2D:
	var rect = Polygon2D.new()
	
	var half_size = size / 2
	var points = PackedVector2Array([
		Vector2(-half_size.x, -half_size.y),
		Vector2(half_size.x, -half_size.y),
		Vector2(half_size.x, half_size.y),
		Vector2(-half_size.x, half_size.y)
	])
	
	rect.polygon = points
	rect.color = config.telegraph_color
	
	return rect

## ✅ FIXED: Renombrado 'position' a 'target_pos'
func _spawn_telegraph_particles(target_pos: Vector2, radius: float) -> void:
	for i in config.particle_count:
		var angle = (i / float(config.particle_count)) * TAU
		var particle_pos = target_pos + Vector2(cos(angle), sin(angle)) * radius
		
		_create_telegraph_particle(particle_pos)

func _create_telegraph_particle(pos: Vector2) -> void:
	var particle = Node2D.new()
	particle.global_position = pos
	get_tree().root.add_child(particle)
	
	var circle = Polygon2D.new()
	var points = PackedVector2Array()
	for i in 8:
		var angle = (i / 8.0) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * 4.0)
	circle.polygon = points
	circle.color = config.border_color
	particle.add_child(circle)
	
	# Animación de pulso
	var tween = particle.create_tween()
	tween.set_loops()
	tween.tween_property(circle, "scale", Vector2(1.3, 1.3), 0.5)
	tween.tween_property(circle, "scale", Vector2(1.0, 1.0), 0.5)
	
	# Auto-destruir con el telegraph
	await get_tree().create_timer(telegraph_duration).timeout
	if is_instance_valid(particle):
		particle.queue_free()

# ==================== 🧹 LIMPIEZA ====================

func _cleanup_current_telegraph() -> void:
	if current_telegraph and is_instance_valid(current_telegraph):
		current_telegraph.queue_free()
	current_telegraph = null
	current_attack = ""
