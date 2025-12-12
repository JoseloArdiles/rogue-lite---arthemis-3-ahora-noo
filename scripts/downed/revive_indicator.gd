extends Node2D
class_name ReviveIndicator

## Indicador visual completo para personajes derribados
## Muestra: ícono de ayuda, círculo de progreso de reanimación, timer de desangrado

# Configuración
var config: DownedConfig

# Referencias visuales
var help_label: Label
var progress_circle: Node2D
var bleedout_bar: ProgressBar
var range_circle: Node2D
var particle_emitter: Node2D

# Estado
var revive_progress: float = 0.0  # 0.0 a 1.0
var bleedout_progress: float = 0.0  # 0.0 a 1.0
var is_being_revived: bool = false
var is_processing_enabled: bool = true
# Animación
var pulse_timer: float = 0.0
var breathing_timer: float = 0.0
var particle_timer: float = 0.0

func _ready() -> void:
	if not config:
		push_warning("ReviveIndicator: No config assigned")
		config = DownedConfig.new()
	
	_create_visual_elements()
	position = Vector2(0, -60)  # Sobre la cabeza del personaje
func stop_processing() -> void:
	"""Detener animaciones y procesamiento"""
	is_processing_enabled = false
	set_process(false)

func resume_processing() -> void:
	"""Reanudar procesamiento"""
	is_processing_enabled = true
	set_process(true)
func _create_visual_elements() -> void:
	# 1. Ícono de ayuda pulsante (💀 o ⚠️)
	if config.show_help_indicator:
		help_label = Label.new()
		add_child(help_label)
		help_label.text = "💀"
		help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		help_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		help_label.add_theme_font_size_override("font_size", config.help_indicator_size)
		help_label.add_theme_color_override("font_color", config.help_indicator_color)
		# Convertir a float antes de dividir para obtener resultado decimal preciso
		help_label.position = Vector2(-config.help_indicator_size / 2.0, -config.help_indicator_size / 2.0)
		help_label.custom_minimum_size = Vector2(config.help_indicator_size, config.help_indicator_size)
	# 2. Círculo de progreso de reanimación
	progress_circle = Node2D.new()
	add_child(progress_circle)
	progress_circle.z_index = 1
	
	# 3. Barra de desangrado
	bleedout_bar = ProgressBar.new()
	add_child(bleedout_bar)
	bleedout_bar.position = Vector2(-50, config.progress_circle_radius + 15)
	bleedout_bar.custom_minimum_size = Vector2(100, 8)
	bleedout_bar.max_value = 100
	bleedout_bar.value = 100
	bleedout_bar.show_percentage = false
	
	var bleedout_style = StyleBoxFlat.new()
	bleedout_style.bg_color = config.bleedout_bar_color
	bleedout_style.border_width_left = 1
	bleedout_style.border_width_right = 1
	bleedout_style.border_width_top = 1
	bleedout_style.border_width_bottom = 1
	bleedout_style.border_color = Color.BLACK
	bleedout_bar.add_theme_stylebox_override("fill", bleedout_style)
	
	var bleedout_bg = StyleBoxFlat.new()
	bleedout_bg.bg_color = Color(0.2, 0.2, 0.2, 0.8)
	bleedout_bar.add_theme_stylebox_override("background", bleedout_bg)
	
	# 4. Círculo de rango (opcional)
	if config.show_revive_range_circle:
		range_circle = Node2D.new()
		add_child(range_circle)
		range_circle.z_index = -1
	
	# 5. Emisor de partículas
	if config.enable_critical_particles:
		particle_emitter = Node2D.new()
		add_child(particle_emitter)

func _process(delta: float) -> void:
	if not is_processing_enabled:
		return
	
	# Actualizar animaciones
	_update_pulse_animation(delta)
	_update_breathing_animation(delta)
	
	# Actualizar partículas
	if config.enable_critical_particles:
		_update_particles(delta)
	
	# Redibujar círculos
	queue_redraw()

func _draw() -> void:
	# Dibujar círculo de rango de reanimación
	if config.show_revive_range_circle and range_circle:
		draw_circle(Vector2.ZERO, config.revive_distance, config.revive_range_color)
	
	# Dibujar círculo de progreso de reanimación
	if is_being_revived and revive_progress > 0.0:
		_draw_progress_circle(revive_progress)

func _draw_progress_circle(progress: float) -> void:
	var radius = config.progress_circle_radius
	var thickness = config.progress_circle_thickness
	var segments = 64
	var angle_from = -PI / 2  # Empezar desde arriba
	var angle_to = angle_from + (TAU * progress)
	
	# Dibujar fondo del círculo (gris)
	_draw_arc(Vector2.ZERO, radius, 0, TAU, Color(0.3, 0.3, 0.3, 0.5), thickness, segments)
	
	# Dibujar progreso (verde)
	if progress > 0.01:
		_draw_arc(Vector2.ZERO, radius, angle_from, angle_to, config.progress_circle_color, thickness, segments)

func _draw_arc(center: Vector2, radius: float, angle_from: float, angle_to: float, color: Color, width: float, segments: int) -> void:
	var points = PackedVector2Array()
	var angle_step = (angle_to - angle_from) / segments
	
	for i in range(segments + 1):
		var angle = angle_from + i * angle_step
		var point = center + Vector2(cos(angle), sin(angle)) * radius
		points.append(point)
	
	for i in range(segments):
		draw_line(points[i], points[i + 1], color, width, true)

func _update_pulse_animation(delta: float) -> void:
	if not config.show_help_indicator or not help_label:
		return
	
	pulse_timer += delta
	var pulse_speed = 2.0  # Veces por segundo
	var scale_factor = 1.0 + sin(pulse_timer * pulse_speed * TAU) * 0.2
	help_label.scale = Vector2(scale_factor, scale_factor)
	
	# Parpadeo de opacidad
	var alpha = 0.7 + sin(pulse_timer * pulse_speed * TAU) * 0.3
	help_label.modulate.a = alpha

func _update_breathing_animation(delta: float) -> void:
	if not config.breathing_animation:
		return
	
	breathing_timer += delta
	# Esta animación se aplicará al sprite del personaje desde el DownedSystem

func _update_particles(delta: float) -> void:
	particle_timer += delta
	var spawn_interval = 1.0 / config.particle_rate
	
	if particle_timer >= spawn_interval:
		particle_timer = 0.0
		_spawn_particle()

func _spawn_particle() -> void:
	# Crear partícula simple
	var particle = Node2D.new()
	particle_emitter.add_child(particle)
	
	# Posición aleatoria alrededor del personaje
	var angle = randf() * TAU
	var distance = randf_range(10, 30)
	particle.position = Vector2(cos(angle), sin(angle)) * distance
	
	# Crear círculo visual
	var circle = _create_particle_circle(4, config.particle_color)
	particle.add_child(circle)
	
	# Animar
	var tween = particle.create_tween()
	tween.set_parallel(true)
	
	# Flotar hacia arriba
	tween.tween_property(particle, "position:y", particle.position.y - 50, 2.0)
	
	# Fade out
	tween.tween_property(circle, "modulate:a", 0.0, 2.0)
	
	# Destruir
	await tween.finished
	particle.queue_free()

func _create_particle_circle(radius: float, color: Color) -> Polygon2D:
	var circle = Polygon2D.new()
	var points = PackedVector2Array()
	var segments = 8
	
	for i in range(segments):
		var angle = (i / float(segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	circle.polygon = points
	circle.color = color
	return circle

## Actualizar progreso de reanimación (llamado desde DownedSystem)
func set_revive_progress(progress: float) -> void:
	revive_progress = clamp(progress, 0.0, 1.0)
	is_being_revived = progress > 0.0 and progress < 1.0

## Actualizar progreso de desangrado (llamado desde DownedSystem)
func set_bleedout_progress(progress: float) -> void:
	bleedout_progress = clamp(progress, 0.0, 1.0)
	if bleedout_bar:
		bleedout_bar.value = progress * 100

## Mostrar/ocultar indicador
func show_indicator() -> void:
	visible = true
	modulate.a = 0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3)

func hide_indicator() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): visible = false)

## Limpiar al destruir
func _exit_tree() -> void:
	if particle_emitter:
		for child in particle_emitter.get_children():
			child.queue_free()
