extends Control
class_name LoadingControlDemo

## Demostración animada de controles WASD

# ==================== CONFIGURACIÓN ====================

@export_group("Sprite Settings")
## Sprite del personaje (AnimatedSprite2D)
@export var character_sprite: AnimatedSprite2D

## Nombre de la animación idle
@export var idle_animation: String = "idle"

## Nombre de la animación de movimiento
@export var move_animation: String = "move"

## Escala del sprite
@export var sprite_scale: float = 2.0

@export_group("Animation Timing")
## Duración de cada dirección (segundos)
@export var direction_duration: float = 1.0

## Pausa entre cambios de dirección
@export var pause_duration: float = 0.3

@export_group("Key Display")
## Color de tecla normal
@export var key_normal_color: Color = Color(0.3, 0.3, 0.3)

## Color de tecla presionada
@export var key_pressed_color: Color = Color(0.889, 0.752, 0.247, 1.0)

## Tamaño de las teclas
@export var key_size: Vector2 = Vector2(40, 40)

# ==================== REFERENCIAS ====================

@onready var key_w: Label = $KeysContainer/KeyW
@onready var key_a: Label = $KeysContainer/KeyA
@onready var key_s: Label = $KeysContainer/KeyS
@onready var key_d: Label = $KeysContainer/KeyD

# ==================== ESTADO ====================

var is_demo_active: bool = false
var current_direction: int = 0  # 0=W, 1=A, 2=S, 3=D
var direction_timer: float = 0.0

const DIRECTIONS = [
	{"key": "W", "offset": Vector2(0, -1), "flip": false},
	{"key": "A", "offset": Vector2(-1, 0), "flip": true},
	{"key": "S", "offset": Vector2(0, 1), "flip": false},
	{"key": "D", "offset": Vector2(1, 0), "flip": false}
]

# ==================== SETUP ====================

func _ready() -> void:
	setup_keys()
	setup_sprite()
	set_process(false)

func setup_keys() -> void:
	# Configurar posiciones y colores de teclas
	if key_w:
		key_w.custom_minimum_size = key_size
		key_w.add_theme_color_override("font_color", key_normal_color)
	
	if key_a:
		key_a.custom_minimum_size = key_size
		key_a.add_theme_color_override("font_color", key_normal_color)
	
	if key_s:
		key_s.custom_minimum_size = key_size
		key_s.add_theme_color_override("font_color", key_normal_color)
	
	if key_d:
		key_d.custom_minimum_size = key_size
		key_d.add_theme_color_override("font_color", key_normal_color)

func setup_sprite() -> void:
	if not character_sprite:
		return
	
	character_sprite.scale = Vector2(sprite_scale, sprite_scale)
	
	# Verificar que las animaciones existan
	if character_sprite.sprite_frames:
		if not character_sprite.sprite_frames.has_animation(idle_animation):
			push_warning("Animation '", idle_animation, "' not found!")
		
		if not character_sprite.sprite_frames.has_animation(move_animation):
			push_warning("Animation '", move_animation, "' not found!")

# ==================== DEMO CONTROL ====================

func start_demo() -> void:
	if is_demo_active:
		return
	
	is_demo_active = true
	current_direction = 0
	direction_timer = 0.0
	
	set_process(true)
	
	if character_sprite:
		character_sprite.play(idle_animation)
	
	print("WASD Demo: Started")

func stop_demo() -> void:
	is_demo_active = false
	set_process(false)
	
	if character_sprite:
		character_sprite.stop()
	
	reset_keys()

func _process(delta: float) -> void:
	if not is_demo_active:
		return
	
	direction_timer += delta
	
	if direction_timer >= direction_duration:
		# Cambiar a siguiente dirección
		direction_timer = 0.0
		current_direction = (current_direction + 1) % DIRECTIONS.size()
		
		update_demo()

func update_demo() -> void:
	var dir_data = DIRECTIONS[current_direction]
	
	# Actualizar teclas
	reset_keys()
	highlight_key(dir_data["key"])
	
	# Actualizar sprite
	if character_sprite:
		character_sprite.play(move_animation)
		character_sprite.flip_h = dir_data["flip"]

func reset_keys() -> void:
	if key_w:
		key_w.add_theme_color_override("font_color", key_normal_color)
	if key_a:
		key_a.add_theme_color_override("font_color", key_normal_color)
	if key_s:
		key_s.add_theme_color_override("font_color", key_normal_color)
	if key_d:
		key_d.add_theme_color_override("font_color", key_normal_color)

func highlight_key(key_name: String) -> void:
	var target_key: Label = null
	
	match key_name:
		"W":
			target_key = key_w
		"A":
			target_key = key_a
		"S":
			target_key = key_s
		"D":
			target_key = key_d
	
	if target_key:
		target_key.add_theme_color_override("font_color", key_pressed_color)
