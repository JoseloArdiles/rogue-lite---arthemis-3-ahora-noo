extends Control
class_name WorldHealthBar

## Barra de PRODUCTIVIDAD que flota sobre la cabeza de personajes
## ✅ FIXED: Ahora se pega correctamente + tema verde de oficina

# Referencias UI
@onready var name_label: Label = $BackgroundPanel/VBoxContainer/NameLabel
@onready var health_bar_front: ProgressBar = $BackgroundPanel/VBoxContainer/HealthBarFront
@onready var health_bar_back: ProgressBar = $BackgroundPanel/VBoxContainer/HealthBarBack
@onready var hp_label: Label = $BackgroundPanel/VBoxContainer/HPLabel
@onready var background_panel: Panel = $BackgroundPanel

# Configuración de efecto de daño
@export var damage_delay: float = 0.5
@export var damage_drain_speed: float = 30.0

# Configuración de colores (TEMA OFICINA)
@export_group("Colors")
@export var ally_color: Color = Color(0.2, 0.8, 0.3)  # Verde productividad
@export var enemy_color: Color = Color(0.9, 0.2, 0.2)  # Rojo tareas
@export var player_color_tint: bool = true

# ✅ CRITICAL FIX: Offset vertical sobre el personaje
@export var vertical_offset: float = -50.0  # Más arriba para compensar altura del sprite

# Variables internas
var target_character: Character = null
var current_displayed_hp: float = 0.0
var damage_timer: float = 0.0
var is_draining: bool = false
var is_player_character: bool = false

func _ready() -> void:
	# Configurar barras
	health_bar_front.show_percentage = false
	health_bar_back.show_percentage = false
	
	# La barra trasera debe estar detrás visualmente
	health_bar_back.z_index = -1
	
	# Ocultar hasta que se inicialice
	visible = false

## Inicializar barra con un personaje
func initialize(character: Character, char_name: String = "") -> void:
	target_character = character
	
	if not target_character or not target_character.combat_stats:
		push_error("WorldHealthBar: Invalid character or missing combat_stats")
		queue_free()
		return
	
	# Determinar si es un personaje jugador
	is_player_character = target_character is PlayerCharacter
	
	# Configurar valores máximos
	health_bar_front.max_value = target_character.combat_stats.max_hp
	health_bar_back.max_value = target_character.combat_stats.max_hp
	
	# Inicializar valores actuales
	health_bar_front.value = target_character.current_hp
	health_bar_back.value = target_character.current_hp
	current_displayed_hp = target_character.current_hp
	
	# Configurar nombre
	if char_name.is_empty():
		name_label.text = target_character.name
	else:
		name_label.text = char_name
	
	# Aplicar color según tipo (VERDE para aliados)
	_apply_color_scheme()
	
	# Actualizar labels
	update_labels()
	
	# Conectar señales
	if target_character.has_signal("health_changed"):
		target_character.health_changed.connect(_on_health_changed)
	
	if target_character.has_signal("death"):
		target_character.death.connect(_on_character_death)
	
	# Mostrar barra
	visible = true
	
	print("WorldHealthBar initialized for: ", target_character.name)

func _apply_color_scheme() -> void:
	if not target_character:
		return
	
	var bar_color: Color
	
	# Determinar color base
	if is_player_character:
		# VERDE para aliados (productividad)
		if player_color_tint and "player_color" in target_character:
			bar_color = target_character.player_color
		else:
			bar_color = ally_color  # Verde por defecto
	else:
		# ROJO para enemigos (tareas)
		bar_color = enemy_color
	
	# Aplicar color a barra frontal
	health_bar_front.modulate = bar_color
	
	# Barra trasera siempre amarilla (efecto de daño)
	health_bar_back.modulate = Color(1.0, 0.9, 0.0)

func _process(delta: float) -> void:
	if not target_character or not is_instance_valid(target_character):
		queue_free()
		return
	
	# ✅ CRITICAL FIX: Actualizar posición CADA FRAME
	_update_world_position()
	
	# Actualizar barras de vida
	_update_health_bars(delta)

func _update_world_position() -> void:
	if not target_character or not is_instance_valid(target_character):
		return
	
	# ✅ MÉTODO SIMPLIFICADO Y FUNCIONAL
	# Cuando el CanvasLayer tiene follow_viewport_enabled = false,
	# podemos calcular manualmente la posición en pantalla
	
	var camera = get_viewport().get_camera_2d()
	if not camera:
		return
	
	# 1. Obtener posición global del personaje
	var world_pos = target_character.global_position
	
	# 2. Convertir a posición de pantalla usando la cámara
	# Esto es lo más importante: convertir coordenadas mundiales a pantalla
	var screen_pos = camera.get_viewport().get_camera_2d().get_screen_center_position()
	screen_pos = camera.global_position + (world_pos - camera.global_position)
	
	# 3. Ajustar para el CanvasLayer (que está en coordenadas de pantalla)
	# El CanvasLayer tiene su propio sistema de coordenadas
	var viewport_size = get_viewport().get_visible_rect().size
	var canvas_pos = screen_pos + (viewport_size * 0.5)
	
	# 4. Aplicar offset vertical
	canvas_pos.y += vertical_offset
	
	# 5. Centrar horizontalmente
	canvas_pos.x -= size.x / 2.0
	
	# 6. Asignar posición
	global_position = canvas_pos
	
	# DEBUG: Descomenta para verificar
	# print(name, " | World: ", world_pos, " | Screen: ", screen_pos, " | Canvas: ", canvas_pos)

func _update_health_bars(delta: float) -> void:
	var target_hp = target_character.current_hp
	
	# Si la vida cambió
	if health_bar_front.value != target_hp:
		# Actualizar barra frontal instantáneamente
		health_bar_front.value = target_hp
		
		# Si recibió daño (la vida bajó)
		if target_hp < current_displayed_hp:
			damage_timer = damage_delay
			is_draining = false
		
		# Si se curó (la vida subió)
		if target_hp > current_displayed_hp:
			health_bar_back.value = target_hp
			current_displayed_hp = target_hp
		
		update_labels()
	
	# Sistema de drenado de la barra trasera (amarilla)
	if health_bar_back.value > health_bar_front.value:
		# Contar el delay
		if damage_timer > 0:
			damage_timer -= delta
		else:
			is_draining = true
		
		# Drenar la barra trasera gradualmente
		if is_draining:
			health_bar_back.value = move_toward(
				health_bar_back.value,
				health_bar_front.value,
				damage_drain_speed * delta
			)
			current_displayed_hp = health_bar_back.value

func update_labels() -> void:
	if not target_character:
		return
	
	hp_label.text = "%d/%d" % [
		target_character.current_hp,
		target_character.combat_stats.max_hp
	]

func _on_health_changed(_new_hp: int, _max_hp: int) -> void:
	# La actualización se hace en _process
	pass

func _on_character_death() -> void:
	# Fade out y destruir
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

## Forzar actualización manual
func force_update() -> void:
	if target_character:
		health_bar_front.value = target_character.current_hp
		health_bar_back.value = target_character.current_hp
		current_displayed_hp = target_character.current_hp
		update_labels()
