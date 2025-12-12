extends Control
class_name LoadingCommWheelDemoV2

## 💬 DEMO DE RUEDA DE COMUNICACIÓN V3 - Mejor posicionamiento

# ==================== CONFIGURACIÓN ====================

@export_group("Timing")
@export var show_duration: float = 2.5
@export var hide_duration: float = 1.5
@export var fade_speed: float = 0.3

@export_group("Visual")
@export var wheel_radius: float = 70.0
@export var option_radius: float = 25.0
@export var key_color: Color = Color(0.889, 0.752, 0.247)
@export var wheel_color: Color = Color(0.2, 0.2, 0.2, 0.8)
@export var option_color: Color = Color(0.889, 0.752, 0.247, 0.6)
@export var text_color: Color = Color(1, 1, 1, 1)

@export_group("Options")
@export var options: Array[String] = [
	"¡Ayuda! 🆘",
	"¡Sígueme! 👉",
	"¡Cuidado! ⚠️",
	"¡Bien hecho! 👍"
]

# ==================== NODOS ====================

var wheel_container: Control
var key_label: Label
var space_label: Label
var wheel_visible: bool = false
var animation_timer: float = 0.0

# ==================== ESTADO ====================

var is_demo_active: bool = false
var wheel_alpha: float = 0.0
var selected_option: int = -1
var selection_rotation: float = 0.0

# ==================== SETUP ====================

func _ready() -> void:
	_setup_ui()
	set_process(false)

func _setup_ui() -> void:
	# Panel de fondo
	var bg_panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.2, 0.2, 0.3)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	bg_panel.add_theme_stylebox_override("panel", style)
	bg_panel.custom_minimum_size = Vector2(140, 100)
	add_child(bg_panel)
	
	# Posicionar en esquina inferior derecha del área de demo
	bg_panel.position = Vector2(60, 100)
	
	var content = Control.new()
	bg_panel.add_child(content)
	
	# Tecla ESPACIO
	var space_bg = Panel.new()
	var key_style = StyleBoxFlat.new()
	key_style.bg_color = Color(0.15, 0.15, 0.15, 0.5)
	key_style.border_width_left = 2
	key_style.border_width_top = 2
	key_style.border_width_right = 2
	key_style.border_width_bottom = 2
	key_style.border_color = key_color
	key_style.corner_radius_top_left = 4
	key_style.corner_radius_top_right = 4
	key_style.corner_radius_bottom_left = 4
	key_style.corner_radius_bottom_right = 4
	space_bg.add_theme_stylebox_override("panel", key_style)
	space_bg.custom_minimum_size = Vector2(100, 30)
	space_bg.position = Vector2(20, 15)
	content.add_child(space_bg)
	
	space_label = Label.new()
	space_label.text = "ESPACIO"
	space_label.add_theme_font_size_override("font_size", 12)
	space_label.add_theme_color_override("font_color", key_color)
	space_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	space_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	space_label.custom_minimum_size = Vector2(100, 30)
	space_label.position = Vector2(20, 15)
	content.add_child(space_label)
	
	# Label de descripción
	var desc_label = Label.new()
	desc_label.text = "Rueda de Comunicación"
	desc_label.add_theme_font_size_override("font_size", 10)
	desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.position = Vector2(10, 55)
	desc_label.custom_minimum_size = Vector2(120, 20)
	content.add_child(desc_label)
	
	# Contenedor de la rueda (centrado en la parte superior del control)
	wheel_container = Control.new()
	wheel_container.custom_minimum_size = Vector2(200, 150)
	wheel_container.position = Vector2(0, 10)
	add_child(wheel_container)

# ==================== DEMO CONTROL ====================

func start_demo() -> void:
	if is_demo_active:
		return
	
	is_demo_active = true
	animation_timer = 0.0
	wheel_visible = false
	wheel_alpha = 0.0
	selected_option = -1
	
	set_process(true)
	print("CommWheel Demo V3: Iniciado")

func stop_demo() -> void:
	is_demo_active = false
	set_process(false)
	wheel_visible = false
	wheel_alpha = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if not is_demo_active:
		return
	
	animation_timer += delta
	
	# Ciclo: mostrar → ocultar → repetir
	var cycle_duration = show_duration + hide_duration
	var cycle_time = fmod(animation_timer, cycle_duration)
	
	if cycle_time < show_duration:
		# Fase de mostrar
		if not wheel_visible:
			wheel_visible = true
			selected_option = -1
		
		# Fade in
		wheel_alpha = min(wheel_alpha + delta / fade_speed, 1.0)
		
		# Rotar selección
		selection_rotation += delta * 1.5
		selected_option = int(fmod(selection_rotation, options.size()))
	else:
		# Fase de ocultar
		wheel_visible = false
		wheel_alpha = max(wheel_alpha - delta / fade_speed, 0.0)
	
	queue_redraw()

# ==================== DRAWING ====================

func _draw() -> void:
	if wheel_alpha <= 0.0:
		return
	
	var center = wheel_container.size / 2 + Vector2(0, 20)
	
	# Círculo central de la rueda
	var wheel_col = wheel_color
	wheel_col.a *= wheel_alpha
	draw_circle(center, wheel_radius, wheel_col)
	
	# Borde de la rueda
	var border_col = key_color
	border_col.a *= wheel_alpha
	draw_arc(center, wheel_radius, 0, TAU, 32, border_col, 2.0)
	
	# Opciones
	var angle_step = TAU / options.size()
	
	for i in range(options.size()):
		var angle = angle_step * i - PI / 2
		var option_pos = center + Vector2(cos(angle), sin(angle)) * wheel_radius
		
		# Color según si está seleccionada
		var opt_color = option_color
		if i == selected_option:
			opt_color = key_color
			opt_color.a = 0.9 * wheel_alpha
		else:
			opt_color.a *= wheel_alpha * 0.6
		
		# Círculo de opción
		draw_circle(option_pos, option_radius, opt_color)
		
		# Borde
		var opt_border = Color.WHITE
		opt_border.a = wheel_alpha * 0.8
		draw_arc(option_pos, option_radius, 0, TAU, 16, opt_border, 1.5)
		
		# Texto de la opción (solo emoji para no saturar)
		var text = options[i]
		var text_col = text_color
		text_col.a = wheel_alpha
		
		# Extraer emoji (último carácter)
		var emoji = ""
		if text.length() > 0:
			emoji = text.substr(text.length() - 1)
		
		# Dibujar emoji centrado
		var font = get_theme_default_font()
		var font_size = 16
		var emoji_size = font.get_string_size(emoji, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var emoji_pos = option_pos - emoji_size / 2
		
		draw_string(font, emoji_pos, emoji, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_col)
	
	# Línea desde el centro a la opción seleccionada
	if selected_option >= 0 and selected_option < options.size():
		var angle = angle_step * selected_option - PI / 2
		var line_end = center + Vector2(cos(angle), sin(angle)) * (wheel_radius - option_radius)
		
		var line_col = key_color
		line_col.a = wheel_alpha * 0.6
		draw_line(center, line_end, line_col, 2.0)
