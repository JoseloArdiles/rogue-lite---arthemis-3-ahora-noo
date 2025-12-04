extends CooldownIndicator
class_name RadialCooldownIndicator

## ⭕ INDICADOR RADIAL DE COOLDOWN
## Círculo que se llena progresivamente como un reloj

var background_circle: Node2D
var progress_circle: Node2D

# ==================== ⚙️ SETUP ====================

func _ready() -> void:
	super._ready()
	
	if not config:
		return
	
	_create_circles()
	update_label_position(Vector2(config.radial_radius * 2, config.radial_radius * 2))

## Crear los círculos visuales
func _create_circles() -> void:
	# Configurar tamaño mínimo del control
	custom_minimum_size = Vector2(config.radial_radius * 2, config.radial_radius * 2)
	
	update_label_position(Vector2(config.radial_radius * 2, config.radial_radius * 2))

func _draw() -> void:
	if not config:
		return
	
	var center = Vector2(config.radial_radius, config.radial_radius)
	var radius = config.radial_radius
	var thickness = config.radial_thickness
	
	# Dibujar fondo
	if config.radial_show_background:
		_draw_circle_arc(
			center,
			radius,
			0,
			TAU,
			config.radial_background_color,
			thickness
		)
	
	# Dibujar progreso
	if not is_ready or get_fill_progress() > 0:
		var progress = get_fill_progress()
		var angle = progress * TAU
		var start_angle = -PI / 2  # Empezar desde arriba
		var end_angle: float
		
		if config.radial_clockwise:
			end_angle = start_angle + angle
		else:
			end_angle = start_angle - angle
		
		var color = config.radial_ready_color if is_ready else config.radial_cooldown_color
		
		_draw_circle_arc(center, radius, start_angle, end_angle, color, thickness)

# ==================== 🎨 UPDATE VISUAL ====================

func _update_visual(_progress: float) -> void:
	queue_redraw()

## Dibujar arco de círculo
func _draw_circle_arc(
	center: Vector2,
	radius: float,
	angle_from: float,
	angle_to: float,
	color: Color,
	thickness: float
) -> void:
	var segments = int(abs(angle_to - angle_from) / (PI / 32))
	segments = max(segments, 8)
	
	var points = PackedVector2Array()
	
	for i in range(segments + 1):
		var angle = lerp(angle_from, angle_to, float(i) / segments)
		var point = center + Vector2(cos(angle), sin(angle)) * radius
		points.append(point)
	
	# Dibujar línea gruesa
	for i in range(points.size() - 1):
		draw_line(points[i], points[i + 1], color, thickness, true)
	
	# Dibujar caps en los extremos
	if points.size() >= 2:
		draw_circle(points[0], thickness / 2, color)
		draw_circle(points[points.size() - 1], thickness / 2, color)

# ==================== 🔄 OVERRIDE PROCESS ====================

func _process(delta: float) -> void:
	super._process(delta)
	
	# Forzar redibujado cada frame cuando está en cooldown
	if not is_ready:
		queue_redraw()
