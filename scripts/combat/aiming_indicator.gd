extends Node2D
class_name AimingIndicator

## Sistema de indicador de apuntado visual
## Muestra trayectoria, zona de impacto y rango máximo
## 100% configurable y reutilizable para cualquier clase

# ==================== CONFIGURACIÓN ====================

## Configuración del indicador (asignar desde inspector)
@export var config: AimingIndicatorConfig

# ==================== REFERENCIAS ====================

var character: Character = null
var trajectory_line: Line2D = null
var impact_circle: Node2D = null
var range_circle: Node2D = null
var distance_label: Label = null
var ally_highlights: Dictionary = {}

# ==================== ESTADO ====================

var is_active: bool = false
var is_toggled_on: bool = false
var last_mouse_position: Vector2 = Vector2.ZERO
var current_target_position: Vector2 = Vector2.ZERO
var max_range: float = 0.0
var impact_radius: float = 0.0

# Cooldown tracking
var is_on_cooldown: bool = false

# ==================== SETUP ====================

func _ready() -> void:
	# Cargar config por defecto si no hay
	if not config:
		config = AimingIndicatorConfig.new()
		push_warning("AimingIndicator: No config assigned, using defaults")
	
	# Configurar z-index
	z_index = config.tech_z_index
	
	# Crear componentes visuales
	_create_visual_components()
	
	# Inicialmente oculto
	visible = false
	
	print("AimingIndicator initialized")

func _create_visual_components() -> void:
	# 1. Línea de trayectoria
	if config.trajectory_enabled:
		trajectory_line = Line2D.new()
		trajectory_line.name = "TrajectoryLine"
		trajectory_line.width = config.trajectory_width
		trajectory_line.default_color = config.trajectory_color_in_range
		trajectory_line.antialiased = config.tech_antialiasing
		add_child(trajectory_line)
	
	# 2. Círculo de impacto
	if config.impact_enabled:
		impact_circle = Node2D.new()
		impact_circle.name = "ImpactCircle"
		add_child(impact_circle)
	
	# 3. Círculo de rango
	if config.range_enabled and config.range_style in [0, 2]:
		range_circle = Node2D.new()
		range_circle.name = "RangeCircle"
		add_child(range_circle)
	
	# 4. Label de distancia
	if config.range_show_distance_text:
		distance_label = Label.new()
		distance_label.name = "DistanceLabel"
		distance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		distance_label.add_theme_font_size_override("font_size", config.range_text_font_size)
		distance_label.add_theme_color_override("font_outline_color", Color.BLACK)
		distance_label.add_theme_constant_override("outline_size", 2)
		add_child(distance_label)

## Inicializar con un personaje
func initialize(target_character: Character, projectile_speed: float, projectile_lifetime: float, projectile_radius: float) -> void:
	character = target_character
	
	if not character:
		push_error("AimingIndicator: No character provided!")
		queue_free()
		return
	
	# Calcular rango máximo
	max_range = config.calculate_max_range(projectile_speed, projectile_lifetime)
	impact_radius = projectile_radius
	
	print("AimingIndicator initialized for: ", character.name)
	print("  Max range: ", max_range)
	print("  Impact radius: ", impact_radius)

# ==================== PROCESS ====================

func _process(_delta: float) -> void:
	if not character or not is_instance_valid(character):
		queue_free()
		return
	
	# Verificar si debe mostrarse
	_update_visibility()
	
	if not visible:
		return
	
	# Actualizar posición del mouse
	var mouse_pos = get_global_mouse_position()
	
	# Optimización: solo actualizar si el mouse se movió
	if config.behavior_update_only_on_mouse_move:
		if mouse_pos.distance_to(last_mouse_position) < 1.0:
			return
	
	last_mouse_position = mouse_pos
	current_target_position = mouse_pos
	
	# Actualizar visuales
	_update_visuals()

func _update_visibility() -> void:
	var should_show = false
	
	# Verificar modo de activación
	match config.behavior_mode:
		0: # Always
			should_show = true
		
		1: # Hold_Key
			should_show = Input.is_action_pressed(config.behavior_activation_key)
		
		2: # Toggle_Key
			if Input.is_action_just_pressed(config.behavior_activation_key):
				is_toggled_on = not is_toggled_on
			should_show = is_toggled_on
	
	# Verificar restricciones
	if config.behavior_local_player_only:
		if "is_local_player" in character and not character.is_local_player:
			should_show = false
	
	if config.behavior_hide_on_cooldown and is_on_cooldown:
		should_show = false
	
	visible = should_show

# ==================== ACTUALIZACIÓN VISUAL ====================

func _update_visuals() -> void:
	var distance = character.global_position.distance_to(current_target_position)
	var direction = (current_target_position - character.global_position).normalized()
	var is_in_range = config.is_in_range(distance, max_range)
	
	# Actualizar línea de trayectoria
	if config.trajectory_enabled and trajectory_line:
		_update_trajectory_line(distance, direction, is_in_range)
	
	# Actualizar círculo de impacto
	if config.impact_enabled and impact_circle:
		_update_impact_circle()
	
	# Actualizar círculo de rango
	if config.range_enabled and range_circle:
		_update_range_circle()
	
	# Actualizar label de distancia
	if config.range_show_distance_text and distance_label:
		_update_distance_label(distance, is_in_range)
	
	# Actualizar highlights de aliados
	if config.ally_highlight_enabled:
		_update_ally_highlights()

# ==================== LÍNEA DE TRAYECTORIA ====================

func _update_trajectory_line(distance: float, direction: Vector2, _is_in_range: bool) -> void:
	var line_length = distance
	
	# Limitar longitud visual si está configurado
	if config.trajectory_max_length > 0:
		line_length = min(line_length, config.trajectory_max_length)
	
	var end_point = direction * line_length
	
	# Color según rango
	var line_color = config.get_trajectory_color(distance, max_range)
	
	# Crear puntos según el estilo
	match config.trajectory_style:
		0: # Solid
			trajectory_line.points = [Vector2.ZERO, end_point]
			trajectory_line.default_color = line_color
		
		1: # Dashed
			trajectory_line.points = _create_dashed_line(Vector2.ZERO, end_point)
			trajectory_line.default_color = line_color
		
		2: # Dotted
			trajectory_line.points = _create_dotted_line(Vector2.ZERO, end_point)
			trajectory_line.default_color = line_color
		
		3: # Arrow
			_draw_arrow_line(end_point, line_color)

func _create_dashed_line(start: Vector2, end: Vector2) -> PackedVector2Array:
	var points = PackedVector2Array()
	var total_distance = start.distance_to(end)
	var direction = (end - start).normalized()
	var current_distance = 0.0
	var is_dash = true
	
	points.append(start)
	
	while current_distance < total_distance:
		var segment_length = config.trajectory_dash_length if is_dash else config.trajectory_dash_spacing
		current_distance += segment_length
		
		if current_distance > total_distance:
			current_distance = total_distance
		
		var point = start + direction * current_distance
		points.append(point)
		
		if not is_dash:
			points.append(point)
		
		is_dash = not is_dash
	
	return points

func _create_dotted_line(start: Vector2, end: Vector2) -> PackedVector2Array:
	var points = PackedVector2Array()
	var total_distance = start.distance_to(end)
	var direction = (end - start).normalized()
	var current_distance = 0.0
	
	while current_distance < total_distance:
		var point = start + direction * current_distance
		points.append(point)
		points.append(point) # Duplicate for dot effect
		current_distance += config.trajectory_dash_spacing
	
	return points

func _draw_arrow_line(end_point: Vector2, line_color: Color) -> void:
	trajectory_line.points = [Vector2.ZERO, end_point]
	trajectory_line.default_color = line_color
	
	# TODO: Agregar punta de flecha como Polygon2D separado si se necesita más detalle

# ==================== CÍRCULO DE IMPACTO ====================

func _update_impact_circle() -> void:
	impact_circle.global_position = current_target_position
	impact_circle.queue_redraw()

func _draw() -> void:
	if not config:
		return
	
	# Dibujar círculo de impacto
	if config.impact_enabled and impact_circle and is_instance_valid(impact_circle):
		_draw_circle_at_node(impact_circle, impact_radius, config.impact_color, config.impact_border_color, config.impact_border_width)
	
	# Dibujar círculo de rango
	if config.range_enabled and range_circle and is_instance_valid(range_circle):
		range_circle.global_position = character.global_position if character else Vector2.ZERO
		_draw_circle_at_node(range_circle, max_range, Color(0, 0, 0, 0), config.range_circle_color, config.range_circle_width)

func _draw_circle_at_node(node: Node2D, radius: float, fill_color: Color, border_color: Color, border_width: float) -> void:
	if not is_instance_valid(node):
		return
	
	# Usar CanvasItem para dibujar
	var ci = node as CanvasItem
	if not ci:
		return
	
	# Callback de dibujo personalizado
	if not node.has_method("_draw"):
		node.set_script(load("res://scripts/combat/circle_drawer.gd"))
	
	# Pasar parámetros de dibujo
	if node.has_method("set_draw_params"):
		node.set_draw_params(radius, fill_color, border_color, border_width, config.tech_circle_segments)

# ==================== LABEL DE DISTANCIA ====================

func _update_distance_label(distance: float, _is_in_range: bool) -> void:
	distance_label.text = "%.0f / %.0f" % [distance, max_range]
	distance_label.add_theme_color_override("font_color", config.get_distance_text_color(distance, max_range))
	
	# Posicionar cerca del mouse
	distance_label.global_position = current_target_position + Vector2(20, -30)

# ==================== CÍRCULO DE RANGO ====================

func _update_range_circle() -> void:
	if range_circle:
		range_circle.queue_redraw()

# ==================== HIGHLIGHT DE ALIADOS ====================

func _update_ally_highlights() -> void:
	# Limpiar highlights antiguos
	for highlight in ally_highlights.values():
		if is_instance_valid(highlight):
			highlight.queue_free()
	ally_highlights.clear()
	
	# Buscar aliados en el radio de impacto
	var allies = _find_allies_in_radius(current_target_position, impact_radius)
	
	for ally in allies:
		_create_ally_highlight(ally)

func _find_allies_in_radius(center: Vector2, radius: float) -> Array:
	var allies_in_range = []
	
	var all_characters = get_tree().get_nodes_in_group("playable_character")
	
	for potential_ally in all_characters:
		if not is_instance_valid(potential_ally):
			continue
		
		if potential_ally == character:
			continue # No resaltar al personaje que está apuntando
		
		var distance = potential_ally.global_position.distance_to(center)
		
		if distance <= radius:
			allies_in_range.append(potential_ally)
	
	return allies_in_range

func _create_ally_highlight(ally: Node2D) -> void:
	# Crear círculo de highlight alrededor del aliado
	var highlight = Node2D.new()
	highlight.global_position = ally.global_position
	add_child(highlight)
	
	ally_highlights[ally] = highlight
	
	# Dibujar círculo
	_draw_circle_at_node(highlight, 30.0, Color(0, 0, 0, 0), config.ally_highlight_color, config.ally_highlight_width)

# ==================== API PÚBLICA ====================

## Activar/desactivar manualmente
func set_active(active: bool) -> void:
	is_active = active

## Notificar que está en cooldown
func set_on_cooldown(on_cooldown: bool) -> void:
	is_on_cooldown = on_cooldown

## Actualizar configuración en runtime
func update_config(new_config: AimingIndicatorConfig) -> void:
	config = new_config
	_create_visual_components()

## Limpiar recursos
func cleanup() -> void:
	for highlight in ally_highlights.values():
		if is_instance_valid(highlight):
			highlight.queue_free()
	ally_highlights.clear()
	
	queue_free()
