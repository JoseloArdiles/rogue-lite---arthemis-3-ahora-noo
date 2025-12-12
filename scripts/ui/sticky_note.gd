extends Control
class_name StickyNote

## 📝 STICKY NOTE - Nota adhesiva reutilizable estilo post-it
## Componente UI reutilizable para tips, mensajes, etc.

# ==================== CONFIGURACIÓN ====================

@export_group("Contenido")
## Título de la nota (opcional, usa emoji al inicio)
@export var note_title: String = "💡 TIP:"

## Líneas de texto del contenido
@export var note_lines: Array[String] = ["Presiona ESC", "para continuar"]

@export_group("Estilo")
## Color de fondo de la nota
@export var note_color: Color = Color(1.0, 0.95, 0.4, 1.0)  # Amarillo post-it

## Rotación en grados (-10 a 10 recomendado)
@export var note_rotation: float = 5.0

## Sombra activada
@export var enable_shadow: bool = true

@export_group("Animación")
## Habilitar animación de flotación
@export var enable_float_animation: bool = true

## Velocidad de flotación
@export var float_speed: float = 2.0

## Amplitud de flotación (píxeles)
@export var float_amplitude: float = 8.0

# ==================== REFERENCIAS ====================

var panel: Panel
var container: VBoxContainer
var title_label: Label
var content_labels: Array[Label] = []

# ==================== ESTADO ====================

var time_elapsed: float = 0.0
var initial_position: Vector2 = Vector2.ZERO

# ==================== SETUP ====================

func _ready() -> void:
	_build_ui()
	_apply_style()
	
	initial_position = position
	
	# Aplicar rotación inicial
	rotation_degrees = note_rotation
	
	# Iniciar animación si está habilitada
	if enable_float_animation:
		set_process(true)
	else:
		set_process(false)

func _build_ui() -> void:
	# Panel principal
	panel = Panel.new()
	panel.custom_minimum_size = Vector2(150, 100)
	add_child(panel)
	
	# Container con margen
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	
	# VBox para contenido
	container = VBoxContainer.new()
	container.add_theme_constant_override("separation", 4)
	margin.add_child(container)
	
	# Título
	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_label.add_theme_font_size_override("font_size", 11)
	title_label.text = note_title
	container.add_child(title_label)
	
	# Líneas de contenido
	for line in note_lines:
		var label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.add_theme_font_size_override("font_size", 9)
		label.text = line
		container.add_child(label)
		content_labels.append(label)

func _apply_style() -> void:
	# Estilo del panel (post-it)
	var style = StyleBoxFlat.new()
	style.bg_color = note_color
	style.set_border_width_all(2)
	style.border_color = Color(0.8, 0.7, 0.3, 1.0)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 2
	
	# Sombra simulada
	if enable_shadow:
		style.shadow_color = Color(0, 0, 0, 0.3)
		style.shadow_size = 4
		style.shadow_offset = Vector2(2, 2)
	
	panel.add_theme_stylebox_override("panel", style)
	
	# Color del texto
	var text_color = Color(0.2, 0.2, 0.2, 1.0)
	title_label.add_theme_color_override("font_color", text_color)
	
	for label in content_labels:
		label.add_theme_color_override("font_color", text_color)

# ==================== ANIMACIÓN ====================

func _process(delta: float) -> void:
	if not enable_float_animation:
		return
	
	time_elapsed += delta * float_speed
	
	# Animación de flotación suave (onda sinusoidal)
	var offset_y = sin(time_elapsed) * float_amplitude
	position = initial_position + Vector2(0, offset_y)

# ==================== API PÚBLICA ====================

## Actualizar contenido de la nota
func set_content(title: String, lines: Array[String]) -> void:
	note_title = title
	note_lines = lines
	
	if title_label:
		title_label.text = title
	
	# Limpiar labels existentes
	for label in content_labels:
		label.queue_free()
	content_labels.clear()
	
	# Crear nuevos labels
	if container:
		for line in lines:
			var label = Label.new()
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.add_theme_font_size_override("font_size", 9)
			label.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1.0))
			label.text = line
			container.add_child(label)
			content_labels.append(label)

## Cambiar color de la nota
func set_note_color(color: Color) -> void:
	note_color = color
	_apply_style()

## Cambiar rotación
func set_note_rotation(degrees: float) -> void:
	note_rotation = degrees
	rotation_degrees = degrees

## Mostrar/ocultar con animación
func show_animated(duration: float = 0.3) -> void:
	modulate.a = 0.0
	scale = Vector2(0.8, 0.8)
	visible = true
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, duration)
	tween.tween_property(self, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func hide_animated(duration: float = 0.2) -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, duration)
	tween.tween_property(self, "scale", Vector2(0.8, 0.8), duration)
	await tween.finished
	visible = false
