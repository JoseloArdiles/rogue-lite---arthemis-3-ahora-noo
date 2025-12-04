extends Control
class_name MessageDisplay

## Sistema de visualización de mensajes de comunicación entre jugadores
## ACTUALIZADO: Compatible con nuevo sistema de comunicación

# Nodos
@onready var message_list: VBoxContainer = $MessageList

# Configuración
@export var max_messages: int = 5
@export var message_lifetime: float = 5.0
@export var message_fade_time: float = 0.5

# Cola de mensajes activos
var active_messages: Array[Control] = []

# Colores por tipo de personaje (mantenido por compatibilidad)
const CHARACTER_COLORS = {
	"player": Color(1.0, 0.3, 0.3),
	"knight": Color(1.0, 0.3, 0.3),
	"archer": Color(0.3, 1.0, 0.3),
	"cleric": Color(0.3, 0.8, 1.0),
	"common": Color(1.0, 1.0, 1.0)
}

func _ready() -> void:
	if not message_list:
		message_list = VBoxContainer.new()
		add_child(message_list)
		message_list.name = "MessageList"
	
	message_list.custom_minimum_size = Vector2(400, 0)
	message_list.add_theme_constant_override("separation", 10)
	
	print("Message Display initialized")

func display_message(message: String, character_name: String, character_type: String) -> void:
	# Obtener configuración del HUDManager si está disponible
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	var config: CommunicationConfig = null
	AudioManager.play_message_receive()
	if hud_manager and hud_manager.comm_config:
		config = hud_manager.comm_config
	
	# Crear panel para el mensaje
	var message_panel = Panel.new()
	message_list.add_child(message_panel)
	
	# Estilo del panel (usar config si está disponible)
	var style = StyleBoxFlat.new()
	
	if config:
		style.bg_color = config.message_panel_color
		style.border_width_left = config.message_border_width
		style.border_width_top = config.message_border_width
		style.border_width_right = config.message_border_width
		style.border_width_bottom = config.message_border_width
		style.border_color = config.get_character_color(character_type)
		style.corner_radius_top_left = config.message_corner_radius
		style.corner_radius_top_right = config.message_corner_radius
		style.corner_radius_bottom_left = config.message_corner_radius
		style.corner_radius_bottom_right = config.message_corner_radius
		style.content_margin_left = config.message_padding + 5
		style.content_margin_right = config.message_padding + 5
		style.content_margin_top = config.message_padding
		style.content_margin_bottom = config.message_padding
	else:
		# Fallback a valores por defecto
		style.bg_color = Color(0.1, 0.1, 0.1, 0.85)
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 3
		style.border_color = CHARACTER_COLORS.get(character_type, Color.WHITE)
		style.corner_radius_top_left = 8
		style.corner_radius_top_right = 8
		style.corner_radius_bottom_left = 8
		style.corner_radius_bottom_right = 8
		style.content_margin_left = 15
		style.content_margin_right = 15
		style.content_margin_top = 10
		style.content_margin_bottom = 10
	
	message_panel.add_theme_stylebox_override("panel", style)
	
	# Container interno
	var vbox = VBoxContainer.new()
	message_panel.add_child(vbox)
	
	# Label del nombre
	var name_label = Label.new()
	vbox.add_child(name_label)
	name_label.text = get_character_icon(character_type) + " " + character_name
	name_label.add_theme_font_size_override("font_size", 14)
	
	var name_color = config.get_character_color(character_type) if config else CHARACTER_COLORS.get(character_type, Color.WHITE)
	name_label.add_theme_color_override("font_color", name_color)
	
	# Label del mensaje
	var text_label = Label.new()
	vbox.add_child(text_label)
	text_label.text = message
	text_label.add_theme_font_size_override("font_size", 16)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	text_label.custom_minimum_size = Vector2(370, 0)
	
	# Agregar a la lista de mensajes activos
	active_messages.append(message_panel)
	
	# Animación de entrada
	message_panel.modulate.a = 0
	message_panel.position.x = -50
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(message_panel, "modulate:a", 1.0, 0.3)
	tween.tween_property(message_panel, "position:x", 0, 0.3)
	
	# Eliminar mensajes viejos si hay demasiados
	if active_messages.size() > max_messages:
		remove_oldest_message()
	
	# ← CAMBIO: Crear tarea asincrónica separada para el auto-eliminar
	_auto_remove_message(message_panel)

# ← NUEVA FUNCIÓN: Maneja el auto-eliminado sin bloquear display_message
func _auto_remove_message(message_panel: Control) -> void:
	await get_tree().create_timer(message_lifetime).timeout
	
	# Verificar que el panel siga siendo válido
	if not is_instance_valid(message_panel):
		return
	
	# Verificar que esté en la lista
	if message_panel not in active_messages:
		return
	
	remove_message(message_panel)
func remove_message(message_panel: Control) -> void:
	if not is_instance_valid(message_panel):
		return
	
	if message_panel in active_messages:
		active_messages.erase(message_panel)
	
	# Animación de salida
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(message_panel, "modulate:a", 0.0, message_fade_time)
	tween.tween_property(message_panel, "position:x", -50, message_fade_time)
	tween.tween_callback(message_panel.queue_free)

func remove_oldest_message() -> void:
	if active_messages.is_empty():
		return
	
	var oldest = active_messages[0]
	remove_message(oldest)

func get_character_icon(character_type: String) -> String:
	match character_type:
		"player", "knight":
			return "⚔️"
		"archer":
			return "🏹"
		"cleric":
			return "☕"
		_:
			return "💬"

func clear_all_messages() -> void:
	for message in active_messages:
		if is_instance_valid(message):
			message.queue_free()
	active_messages.clear()
