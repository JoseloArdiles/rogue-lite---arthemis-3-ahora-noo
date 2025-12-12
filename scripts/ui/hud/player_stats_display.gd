extends Control
class_name PlayerStatsDisplay

# Referencias UI - MODIFICADO: Usar get_node_or_null para manejar nulos
@onready var background_panel: Panel = $BackgroundPanel
@onready var avatar_container: Panel = _get_node_or_null("BackgroundPanel/MainVBox/HeaderHBox/AvatarContainer")
@onready var avatar_icon: Label = _get_node_or_null("BackgroundPanel/MainVBox/HeaderHBox/AvatarContainer/AvatarIcon")
@onready var name_label: Label = _get_node_or_null("BackgroundPanel/MainVBox/HeaderHBox/InfoVBox/NameLabel")
@onready var level_label: Label = _get_node_or_null("BackgroundPanel/MainVBox/HeaderHBox/InfoVBox/LevelLabel")
@onready var productivity_bar_back: ProgressBar = _get_node_or_null("BackgroundPanel/MainVBox/ProductivityVBox/BarsContainer/ProductivityBarBack")
@onready var productivity_bar_front: ProgressBar = _get_node_or_null("BackgroundPanel/MainVBox/ProductivityVBox/BarsContainer/ProductivityBarFront")
@onready var hp_label: Label = _get_node_or_null("BackgroundPanel/MainVBox/ProductivityVBox/BarsContainer/HPLabel")

# Configuración
@export var damage_delay: float = 0.5
@export var damage_drain_speed: float = 30.0

# Variables internas
var target_character: Character = null
var current_displayed_hp: float = 0.0
var damage_timer: float = 0.0
var is_draining: bool = false

# Colores tema oficina
const PRODUCTIVITY_COLOR: Color = Color(0.2, 0.8, 0.3)
const PRODUCTIVITY_LOW: Color = Color(0.9, 0.2, 0.2)
const DAMAGE_TRAIL_COLOR: Color = Color(1.0, 0.9, 0.0)

# Nueva función para obtener nodos de forma segura
func _get_node_or_null(path: String) -> Node:
	return get_node_or_null(path)

func _ready() -> void:
	# Verificar que todos los nodos necesarios existan
	_verify_nodes()
	_apply_bar_styles()
	visible = false

func _verify_nodes() -> void:
	# Lista de nodos críticos
	var critical_nodes = [
		background_panel,
		avatar_container,
		avatar_icon,
		name_label,
		level_label,
		productivity_bar_back,
		productivity_bar_front,
		hp_label
	]
	
	var node_names = [
		"BackgroundPanel",
		"AvatarContainer",
		"AvatarIcon",
		"NameLabel",
		"LevelLabel",
		"ProductivityBarBack",
		"ProductivityBarFront",
		"HPLabel"
	]
	
	for i in range(critical_nodes.size()):
		if not critical_nodes[i]:
			push_error("PlayerStatsDisplay: Nodo crítico no encontrado: " + node_names[i])

func _apply_bar_styles() -> void:
	# Verificar que las barras existan antes de aplicar estilos
	if not productivity_bar_back or not productivity_bar_front:
		push_warning("PlayerStatsDisplay: No se pueden aplicar estilos, barras no encontradas")
		return
	
	# Estilo de barra trasera (trail de daño)
	var back_style = StyleBoxFlat.new()
	back_style.bg_color = DAMAGE_TRAIL_COLOR
	back_style.border_width_left = 2
	back_style.border_width_top = 2
	back_style.border_width_right = 2
	back_style.border_width_bottom = 2
	back_style.border_color = Color(0.2, 0.2, 0.2)
	productivity_bar_back.add_theme_stylebox_override("fill", back_style)
	
	# Estilo de barra frontal (HP actual)
	var front_style = StyleBoxFlat.new()
	front_style.bg_color = PRODUCTIVITY_COLOR
	front_style.border_width_left = 2
	front_style.border_width_top = 2
	front_style.border_width_right = 2
	front_style.border_width_bottom = 2
	front_style.border_color = Color(0.2, 0.2, 0.2)
	productivity_bar_front.add_theme_stylebox_override("fill", front_style)
	
	# Z-index para superposición
	productivity_bar_front.z_index = 1
	if hp_label:
		hp_label.z_index = 2



func initialize(character: Character) -> void:
	target_character = character
	
	if not target_character or not target_character.combat_stats:
		push_error("PlayerStatsDisplay: Invalid character")
		queue_free()
		return
	
	# Configurar barras
	productivity_bar_front.max_value = target_character.combat_stats.max_hp
	productivity_bar_back.max_value = target_character.combat_stats.max_hp
	
	productivity_bar_front.value = target_character.current_hp
	productivity_bar_back.value = target_character.current_hp
	current_displayed_hp = target_character.current_hp
	
	# Configurar info del personaje
	name_label.text = target_character.name
	level_label.text = _get_character_type_name(target_character)
	avatar_icon.text = _get_character_icon(target_character)
	
	# Actualizar labels
	update_labels()
	
	# Conectar señales
	if target_character.has_signal("health_changed"):
		target_character.health_changed.connect(_on_health_changed)
	
	# Mostrar
	visible = true
	
	print("PlayerStatsDisplay initialized for: ", target_character.name)

func _get_character_type_name(character: Character) -> String:
	if character is Knight:
		return "Caballero Corporativo"
	elif character is Archer:
		return "Arquero Administrativo"
	elif character is Cleric:
		return "Clérigo de Cafetería"
	else:
		return "Empleado"

func _get_character_icon(character: Character) -> String:
	if character is Knight:
		return "🛡️"
	elif character is Archer:
		return "🏹"
	elif character is Cleric:
		return "☕"
	else:
		return "👤"

func _process(delta: float) -> void:
	if not target_character or not is_instance_valid(target_character):
		return
	
	_update_health_bars(delta)

func _update_health_bars(delta: float) -> void:
	var target_hp = target_character.current_hp
	
	# Si la vida cambió
	if productivity_bar_front.value != target_hp:
		# Actualizar barra frontal instantáneamente
		productivity_bar_front.value = target_hp
		
		# Si recibió daño (la vida bajó)
		if target_hp < current_displayed_hp:
			damage_timer = damage_delay
			is_draining = false
			_flash_damage()
		
		# Si se curó (la vida subió)
		if target_hp > current_displayed_hp:
			productivity_bar_back.value = target_hp
			current_displayed_hp = target_hp
		
		update_labels()
	
	# Sistema de drenado de la barra trasera (amarilla)
	if productivity_bar_back.value > productivity_bar_front.value:
		if damage_timer > 0:
			damage_timer -= delta
		else:
			is_draining = true
		
		if is_draining:
			productivity_bar_back.value = move_toward(
				productivity_bar_back.value,
				productivity_bar_front.value,
				damage_drain_speed * delta
			)
			current_displayed_hp = productivity_bar_back.value

func update_labels() -> void:
	if not target_character:
		return
	
	hp_label.text = "%d/%d" % [
		target_character.current_hp,
		target_character.combat_stats.max_hp
	]
	
	# Cambiar color según HP bajo
	var hp_percent = float(target_character.current_hp) / float(target_character.combat_stats.max_hp)
	
	if hp_percent <= 0.25:
		hp_label.add_theme_color_override("font_color", PRODUCTIVITY_LOW)
	else:
		hp_label.add_theme_color_override("font_color", Color.WHITE)

func _flash_damage() -> void:
	# ✅ CORREGIDO: Flash usando modulate del panel, no self.modulate
	var original_color = background_panel.modulate
	background_panel.modulate = Color(1, 0.5, 0.5, 1.0)
	
	var tween = create_tween()
	tween.tween_property(background_panel, "modulate", original_color, 0.2)

func _on_health_changed(_new_hp: int, _max_hp: int) -> void:
	# La actualización se hace en _process
	pass

func force_update() -> void:
	if target_character:
		productivity_bar_front.value = target_character.current_hp
		productivity_bar_back.value = target_character.current_hp
		current_displayed_hp = target_character.current_hp
		update_labels()
