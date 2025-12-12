extends Control
class_name LoadingControlDemoV2

## 🎮 DEMO DE CONTROLES V3 - Con movimiento real en área delimitada

# ==================== CONFIGURACIÓN ====================

@export_group("Movement")
@export var move_speed: float = 60.0	# Reducido para mejor control
@export var area_padding: float = 20.0	# Reducido para área más pequeña
@export var direction_duration: float = 1.2

@export_group("Visual")
@export var key_normal_color: Color = Color(0.3, 0.3, 0.3)
@export var key_pressed_color: Color = Color(0.889, 0.752, 0.247)
@export var sprite_scale: float = 0.02	# CAMBIADO: De 2.5 a 0.02

# ==================== NODOS ====================

var character_sprite: AnimatedSprite2D
var key_labels: Dictionary = {}	# {direction: Label}
var movement_bounds: Rect2

# ==================== ESTADO ====================

var is_demo_active: bool = false
var current_direction: Vector2 = Vector2.ZERO
var direction_timer: float = 0.0
var character_position: Vector2

const DIRECTIONS = [
	{"key": "W", "dir": Vector2(0, -1), "flip": false},
	{"key": "A", "dir": Vector2(-1, 0), "flip": true},
	{"key": "S", "dir": Vector2(0, 1), "flip": false},
	{"key": "D", "dir": Vector2(1, 0), "flip": false}
]

var current_dir_index: int = 0

# ==================== SETUP ====================

func _ready() -> void:
	_setup_character()
	_setup_keys()
	_calculate_bounds()
	set_process(false)

func _setup_character() -> void:
	# Crear sprite animado
	character_sprite = AnimatedSprite2D.new()
	character_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	character_sprite.scale = Vector2(sprite_scale, sprite_scale)	# Aplica la escala aquí
	character_sprite.z_index = 1	# Asegurar que esté sobre otros elementos
	
	# Crear SpriteFrames para la animación de caminar
	var sprite_frames = SpriteFrames.new()
	sprite_frames.add_animation("walk")
	
	# Cargar los 6 frames de caminar
	for i in range(1, 7):
		var texture_path = "res://assets/DPS MELEE (SELLADOR)/Walk/%d.png" % i
		var texture = load(texture_path)
		if texture:
			sprite_frames.add_frame("walk", texture)
		else:
			print("⚠️ No se pudo cargar: ", texture_path)
			# Cargar un placeholder si falta
			var placeholder = ColorRect.new()
			placeholder.color = Color(1, 0, 0)
			placeholder.size = Vector2(16, 16)
	
	# Configurar animación
	sprite_frames.set_animation_speed("walk", 12.0)	# Velocidad ajustada
	sprite_frames.set_animation_loop("walk", true)
	
	character_sprite.sprite_frames = sprite_frames
	add_child(character_sprite)
	
	# Posicionar personaje en el centro del control
	character_position = size / 2
	character_sprite.position = character_position
	
	# Si el sprite es muy pequeño, ajustar el pivot para que se vea mejor
	character_sprite.centered = true

func _setup_keys() -> void:
	# Crear panel de fondo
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
	
	# Posicionar en esquina superior izquierda del área de demo
	bg_panel.position = Vector2(5, 5)
	
	var content = Control.new()
	bg_panel.add_child(content)
	
	# Crear teclas WASD
	var positions = {
		"W": Vector2(50, 10),
		"A": Vector2(30, 30),
		"S": Vector2(50, 50),
		"D": Vector2(70, 30)
	}
	
	for key in positions:
		var label = Label.new()
		label.text = key
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", key_normal_color)
		label.custom_minimum_size = Vector2(30, 30)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = positions[key]
		
		# Agregar borde a la tecla
		var key_bg = Panel.new()
		var key_style = StyleBoxFlat.new()
		key_style.bg_color = Color(0.15, 0.15, 0.15, 0.5)
		key_style.border_width_left = 2
		key_style.border_width_top = 2
		key_style.border_width_right = 2
		key_style.border_width_bottom = 2
		key_style.border_color = Color(0.4, 0.4, 0.4)
		key_style.corner_radius_top_left = 4
		key_style.corner_radius_top_right = 4
		key_style.corner_radius_bottom_left = 4
		key_style.corner_radius_bottom_right = 4
		key_bg.add_theme_stylebox_override("panel", key_style)
		key_bg.custom_minimum_size = Vector2(30, 30)
		key_bg.position = positions[key]
		content.add_child(key_bg)
		
		content.add_child(label)
		key_labels[key] = label
	
	# Label de descripción
	var desc_label = Label.new()
	desc_label.text = "Mover personaje"
	desc_label.add_theme_font_size_override("font_size", 10)
	desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.position = Vector2(10, 75)
	desc_label.custom_minimum_size = Vector2(120, 20)
	content.add_child(desc_label)

func _calculate_bounds() -> void:
	# Calcular límites dentro del control
	# Usar tamaño del control, no de un contenedor separado
	var control_size = size
	movement_bounds = Rect2(
		Vector2(area_padding, area_padding),
		control_size - Vector2(area_padding * 2, area_padding * 2)
	)

# ==================== DEMO CONTROL ====================

func start_demo() -> void:
	if is_demo_active:
		return
	
	is_demo_active = true
	current_dir_index = 0
	direction_timer = 0.0
	
	if character_sprite:
		character_sprite.play("walk")
		character_sprite.flip_h = false
	
	set_process(true)
	print("Movement Demo V3: Iniciado")

func stop_demo() -> void:
	is_demo_active = false
	set_process(false)
	
	if character_sprite:
		character_sprite.stop()
	
	_reset_keys()

func _process(delta: float) -> void:
	if not is_demo_active:
		return
	
	direction_timer += delta
	
	# Cambiar dirección cada cierto tiempo
	if direction_timer >= direction_duration:
		direction_timer = 0.0
		current_dir_index = (current_dir_index + 1) % DIRECTIONS.size()
		_update_direction()
	
	# Mover personaje si hay dirección
	if current_direction != Vector2.ZERO:
		_move_character(delta)

func _update_direction() -> void:
	var dir_data = DIRECTIONS[current_dir_index]
	current_direction = dir_data["dir"]
	
	# Actualizar teclas
	_reset_keys()
	_highlight_key(dir_data["key"])
	
	# Actualizar sprite
	if character_sprite:
		character_sprite.flip_h = dir_data["flip"]

func _move_character(delta: float) -> void:
	if not character_sprite:
		return
	
	# Calcular nueva posición
	var new_pos = character_position + (current_direction * move_speed * delta)
	
	# Verificar límites y rebotar si es necesario
	if new_pos.x < movement_bounds.position.x:
		new_pos.x = movement_bounds.position.x
		current_direction.x = -current_direction.x
		_change_direction_on_bounce()
	elif new_pos.x > movement_bounds.end.x:
		new_pos.x = movement_bounds.end.x
		current_direction.x = -current_direction.x
		_change_direction_on_bounce()
	
	if new_pos.y < movement_bounds.position.y:
		new_pos.y = movement_bounds.position.y
		current_direction.y = -current_direction.y
		_change_direction_on_bounce()
	elif new_pos.y > movement_bounds.end.y:
		new_pos.y = movement_bounds.end.y
		current_direction.y = -current_direction.y
		_change_direction_on_bounce()
	
	# Aplicar nueva posición
	character_position = new_pos
	character_sprite.position = character_position

func _change_direction_on_bounce() -> void:
	# Buscar una nueva dirección aleatoria que no sea la opuesta
	var possible_indices = []
	var opposite_index = (current_dir_index + 2) % DIRECTIONS.size()
	
	for i in range(DIRECTIONS.size()):
		if i != current_dir_index and i != opposite_index:
			possible_indices.append(i)
	
	# Si solo quedan direcciones opuestas (poco probable si es solo WASD), permite el rebote
	if possible_indices.size() > 0:
		current_dir_index = possible_indices[randi() % possible_indices.size()]
		_update_direction()
	else:
		# Si solo es el rebote, ajusta el timer para que el cambio de dirección ocurra pronto
		direction_timer = direction_duration * 0.8 

func _reset_keys() -> void:
	for key in key_labels:
		key_labels[key].add_theme_color_override("font_color", key_normal_color)

func _highlight_key(key: String) -> void:
	if key_labels.has(key):
		key_labels[key].add_theme_color_override("font_color", key_pressed_color)
