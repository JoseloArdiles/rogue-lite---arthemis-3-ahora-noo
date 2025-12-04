extends Control
class_name ChatLog

## Sistema de chat persistente en esquina inferior izquierda
## Muestra historial de mensajes con scroll automático

signal message_received(sender: String, message: String)

@export var config: CommunicationConfig

@onready var scroll_container: ScrollContainer
@onready var message_list: VBoxContainer
@onready var background_panel: Panel

var messages: Array[Dictionary] = []
var is_active: bool = false
var inactivity_timer: float = 0.0

func _ready() -> void:
	if not config:
		push_warning("ChatLog: No config assigned")
		config = CommunicationConfig.new()
	
	_setup_ui()
	
	# Empezar semi-transparente
	if config.chat_fade_when_inactive:
		modulate.a = config.chat_inactive_opacity
	
	add_to_group("chat_log")
	print("ChatLog initialized")

func _setup_ui() -> void:
	# Panel de fondo
	background_panel = Panel.new()
	add_child(background_panel)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.05, 0.8)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.3, 0.3, 0.3)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	background_panel.add_theme_stylebox_override("panel", style)
	background_panel.custom_minimum_size = Vector2(350, 200)
	background_panel.size = Vector2(350, 200)
	
	# ScrollContainer
	scroll_container = ScrollContainer.new()
	background_panel.add_child(scroll_container)
	scroll_container.position = Vector2(5, 5)
	scroll_container.custom_minimum_size = Vector2(340, 190)
	scroll_container.size = Vector2(340, 190)
	scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_container.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	
	# VBoxContainer para mensajes
	message_list = VBoxContainer.new()
	scroll_container.add_child(message_list)
	message_list.custom_minimum_size = Vector2(335, 0)
	message_list.add_theme_constant_override("separation", 5)

func add_message(sender_name: String, message: String, character_type: String) -> void:
	if not config.enable_chat_log:
		return
	
	# Guardar en historial
	messages.append({
		"sender": sender_name,
		"message": message,
		"type": character_type,
		"timestamp": Time.get_ticks_msec()
	})
	
	# Limitar cantidad de mensajes
	while messages.size() > config.chat_max_messages:
		messages.pop_front()
		if message_list.get_child_count() > 0:
			message_list.get_child(0).queue_free()
	
	# Crear visual
	_create_message_entry(sender_name, message, character_type)
	
	# Auto-scroll
	if config.chat_auto_scroll:
		await get_tree().process_frame
		scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)

	
	# Activar fade in
	_set_active()
	
	# Emitir señal
	message_received.emit(sender_name, message)

func _create_message_entry(sender_name: String, message: String, character_type: String) -> void:
	# Container del mensaje
	var entry = HBoxContainer.new()
	message_list.add_child(entry)
	entry.add_theme_constant_override("separation", 5)
	
	# Label del nombre
	var name_label = Label.new()
	entry.add_child(name_label)
	name_label.text = sender_name + ":"
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.add_theme_color_override("font_color", config.get_character_color(character_type))
	name_label.custom_minimum_size = Vector2(80, 0)
	
	# Label del mensaje
	var message_label = Label.new()
	entry.add_child(message_label)
	message_label.text = message
	message_label.add_theme_font_size_override("font_size", 12)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	message_label.custom_minimum_size = Vector2(240, 0)

func _set_active() -> void:
	is_active = true
	inactivity_timer = 0.0
	
	if config.chat_fade_when_inactive:
		var tween = create_tween()
		tween.tween_property(self, "modulate:a", 1.0, 0.2)

func _process(delta: float) -> void:
	if not config.chat_fade_when_inactive:
		return
	
	if is_active:
		inactivity_timer += delta
		
		if inactivity_timer >= config.chat_fade_delay:
			is_active = false
			var tween = create_tween()
			tween.tween_property(self, "modulate:a", config.chat_inactive_opacity, 0.5)

func clear_messages() -> void:
	messages.clear()
	for child in message_list.get_children():
		child.queue_free()
