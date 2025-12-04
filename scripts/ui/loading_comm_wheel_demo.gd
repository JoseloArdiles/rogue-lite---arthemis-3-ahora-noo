extends Control
class_name LoadingCommWheelDemo

## Demostración visual de la rueda de comunicación

# ==================== CONFIGURACIÓN ====================

@export_group("Timing")
## Tiempo entre animaciones
@export var animation_interval: float = 3.0

## Duración del fade de la rueda
@export var fade_duration: float = 0.5

@export_group("Visual")
## Color de la tecla SPACE
@export var key_color: Color = Color(0.889, 0.752, 0.247, 1.0)

## Tamaño de la preview de la rueda
@export var wheel_size: float = 120.0

## Opciones a mostrar en la preview
@export var preview_messages: Array[String] = [
	"Help!",
	"Follow me!",
	"Watch out!"
]

# ==================== REFERENCIAS ====================

@onready var key_space: Label = $KeySpace
@onready var wheel_preview: Control = $WheelPreview

# ==================== ESTADO ====================

var is_demo_active: bool = false
var animation_timer: float = 0.0
var is_wheel_visible: bool = false

# ==================== SETUP ====================

func _ready() -> void:
	setup_key()
	setup_wheel()
	set_process(false)

func setup_key() -> void:
	if key_space:
		key_space.add_theme_color_override("font_color", key_color)
		key_space.custom_minimum_size = Vector2(100, 40)

func setup_wheel() -> void:
	if wheel_preview:
		wheel_preview.custom_minimum_size = Vector2(wheel_size, wheel_size)
		wheel_preview.modulate.a = 0.0

# ==================== DEMO CONTROL ====================

func start_demo() -> void:
	if is_demo_active:
		return
	
	is_demo_active = true
	animation_timer = 0.0
	is_wheel_visible = false
	
	set_process(true)
	print("CommWheel Demo: Started")

func stop_demo() -> void:
	is_demo_active = false
	set_process(false)
	
	if wheel_preview:
		wheel_preview.modulate.a = 0.0

func _process(delta: float) -> void:
	if not is_demo_active:
		return
	
	animation_timer += delta
	
	if animation_timer >= animation_interval:
		animation_timer = 0.0
		toggle_wheel()

func toggle_wheel() -> void:
	is_wheel_visible = not is_wheel_visible
	
	if wheel_preview:
		var tween = create_tween()
		var target_alpha = 1.0 if is_wheel_visible else 0.0
		tween.tween_property(wheel_preview, "modulate:a", target_alpha, fade_duration)

func _draw() -> void:
	if not is_wheel_visible or not wheel_preview:
		return
	
	# Dibujar preview simple de la rueda
	var center = wheel_preview.size / 2
	var radius = wheel_size / 2 - 10
	
	# Círculo central
	draw_circle(center, radius, Color(0.2, 0.2, 0.2, 0.8))
	draw_arc(center, radius, 0, TAU, 32, Color(0.889, 0.752, 0.247), 2.0)
	
	# Opciones (simuladas)
	var angle_step = TAU / preview_messages.size()
	for i in range(preview_messages.size()):
		var angle = angle_step * i - PI / 2
		var pos = center + Vector2(cos(angle), sin(angle)) * (radius * 0.7)
		draw_circle(pos, 20, Color(0.889, 0.752, 0.247, 0.6))
