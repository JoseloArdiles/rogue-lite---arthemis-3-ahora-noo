extends Control
class_name CommunicationWheel

## Rueda de comunicación radial para mensajes rápidos entre jugadores
## ACTUALIZADO: Integrado con sistema completo de comunicación

signal message_sent(message: String, character_name: String)

# Mensajes predefinidos por tipo de personaje
const MESSAGES = {
	"common": [
		"¡Buen trabajo, equipo!",
		"¡Gracias!",
		"¡Cuidado!",
		"¡Sígueme!"
	],
	"archer": [
		"¡Necesito un cafecito!",
		"¡Cubriendo desde atrás!",
		"¡Enemigos a la vista!",
		"¡Despejando la zona!"
	],
	"player": [
		"Yo lo resuelvo",
		"¡Protejan al healer!",
		"¡Aguanten la línea!",
		"¡Vamos juntos!"
	],
	"knight": [
		"Yo lo resuelvo",
		"¡Protejan al healer!",
		"¡Aguanten la línea!",
		"¡Vamos juntos!"
	],
	"cleric": [
		"¡Enviando un café cargado!",
		"¡Me quedé sin café!",
		"¡Necesito cobertura!",
		"¡Mantenganse cerca!"
	]
}

# Nodos
@onready var center_circle: ColorRect = $CenterCircle
@onready var message_container: Control = $MessageContainer
@onready var preview_label: Label = $PreviewLabel

# Variables
var is_open: bool = false
var character_type: String = "common"
var available_messages: Array[String] = []
var message_buttons: Array[Control] = []
var hovered_index: int = -1

# Configuración visual
@export var wheel_radius: float = 150.0
@export var button_size: Vector2 = Vector2(180, 50)
@export var fade_duration: float = 0.2

#  NUEVO: Typing indicator
var typing_indicator_scene: PackedScene = preload("res://scenes/ui/communication/typing_indicator.tscn")

func _ready() -> void:
	visible = false
	modulate.a = 0
	
	if center_circle:
		center_circle.custom_minimum_size = Vector2(80, 80)
		center_circle.position = size / 2 - center_circle.custom_minimum_size / 2
	
	if preview_label:
		preview_label.visible = false
		preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		preview_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	print("Communication Wheel initialized")

func _input(event: InputEvent) -> void:
	# Abrir/cerrar con espacio
	if event.is_action_pressed("open_communication"):
		if not is_open:
			open_wheel()
		else:
			close_wheel()
		get_viewport().set_input_as_handled()
	
	# Cerrar con ESC
	if event.is_action_pressed("ui_cancel") and is_open:
		close_wheel()
		get_viewport().set_input_as_handled()
	
	# Detectar hover con mouse
	if is_open and event is InputEventMouseMotion:
		update_hover(get_global_mouse_position())
	
	# Seleccionar con click izquierdo
	if is_open and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if hovered_index >= 0:
				select_message(hovered_index)
			get_viewport().set_input_as_handled()

func set_character_type(type: String) -> void:
	character_type = type
	
	available_messages.clear()
	
	if MESSAGES.has(type):
		available_messages.append_array(MESSAGES[type])
	
	available_messages.append_array(MESSAGES["common"])
	
	print("Character type set to: ", type, " | Available messages: ", available_messages.size())

func open_wheel() -> void:
	if available_messages.is_empty():
		print("No messages available. Set character type first.")
		return
	AudioManager.play_sfx("communication/wheel_open", -3.0)
	is_open = true
	visible = true
	
	position = Vector2.ZERO
	size = get_viewport_rect().size
	
	create_message_buttons()
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, fade_duration)
	
	#  NUEVO: Mostrar typing indicator
	_show_typing_indicator()
	
	print("Communication wheel opened")

func close_wheel() -> void:
	is_open = false
	hovered_index = -1
	AudioManager.play_sfx("communication/wheel_close", -3.0)
	#  NUEVO: Ocultar typing indicator
	_hide_typing_indicator()
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_duration)
	tween.tween_callback(func(): 
		visible = false
		clear_message_buttons()
	)
	
	if preview_label:
		preview_label.visible = false
	
	print("Communication wheel closed")

#  NUEVO: Typing indicator functions
func _show_typing_indicator() -> void:
	var player = _get_local_player()
	if not player:
		return
	
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	if not hud_manager or not hud_manager.comm_config:
		return
	
	if not hud_manager.comm_config.enable_typing_indicator:
		return
	
	if multiplayer.has_multiplayer_peer() and player.has_method("rpc"):
		player.rpc("sync_typing_indicator", true)

func _hide_typing_indicator() -> void:
	var player = _get_local_player()
	if not player:
		return
	
	if multiplayer.has_multiplayer_peer() and player.has_method("rpc"):
		player.rpc("sync_typing_indicator", false)

func _get_local_player() -> Character:
	if has_node("/root/PlayerManager"):
		var pm = get_node("/root/PlayerManager")
		return pm.get_active_character()
	return null

func create_message_buttons() -> void:
	clear_message_buttons()
	
	var message_count = min(available_messages.size(), 8)
	var angle_step = TAU / message_count
	
	for i in range(message_count):
		var angle = angle_step * i - PI / 2
		
		var pos = Vector2(
			cos(angle) * wheel_radius,
			sin(angle) * wheel_radius
		)
		
		var button_panel = Panel.new()
		message_container.add_child(button_panel)
		
		button_panel.custom_minimum_size = button_size
		button_panel.position = (size / 2) + pos - (button_size / 2)
		
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.2, 0.2, 0.9)
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_width_top = 2
		style.border_width_bottom = 2
		style.border_color = Color(0.8, 0.6, 0.3)
		style.corner_radius_top_left = 8
		style.corner_radius_top_right = 8
		style.corner_radius_bottom_left = 8
		style.corner_radius_bottom_right = 8
		button_panel.add_theme_stylebox_override("panel", style)
		
		var label = Label.new()
		button_panel.add_child(label)
		label.text = available_messages[i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		label.custom_minimum_size = button_size
		label.add_theme_font_size_override("font_size", 14)
		
		message_buttons.append(button_panel)

func clear_message_buttons() -> void:
	for button in message_buttons:
		if is_instance_valid(button):
			button.queue_free()
	message_buttons.clear()

func update_hover(mouse_pos: Vector2) -> void:
	var center = size / 2
	var distance = mouse_pos.distance_to(center)
	AudioManager.play_sfx("communication/wheel_hover", -3.0)
	if distance < 40:
		hovered_index = -1
		reset_all_buttons()
		if preview_label:
			preview_label.visible = false
		return
	
	var angle = (mouse_pos - center).angle() + PI / 2
	if angle < 0:
		angle += TAU
	
	var message_count = message_buttons.size()
	if message_count == 0:
		return
	
	var angle_step = TAU / message_count
	var index = int((angle + angle_step / 2) / angle_step) % message_count
	
	if index != hovered_index:
		hovered_index = index
		highlight_button(index)
		
		if preview_label and index >= 0 and index < available_messages.size():
			preview_label.text = available_messages[index]
			preview_label.position = center - preview_label.size / 2
			preview_label.visible = true

func highlight_button(index: int) -> void:
	reset_all_buttons()
	
	if index >= 0 and index < message_buttons.size():
		var button = message_buttons[index]
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.8, 0.6, 0.3, 0.95)
		style.border_width_left = 3
		style.border_width_right = 3
		style.border_width_top = 3
		style.border_width_bottom = 3
		style.border_color = Color(1.0, 0.8, 0.4)
		style.corner_radius_top_left = 8
		style.corner_radius_top_right = 8
		style.corner_radius_bottom_left = 8
		style.corner_radius_bottom_right = 8
		button.add_theme_stylebox_override("panel", style)
		
		var tween = create_tween()
		tween.tween_property(button, "scale", Vector2(1.1, 1.1), 0.1)

func reset_all_buttons() -> void:
	for button in message_buttons:
		if is_instance_valid(button):
			button.scale = Vector2.ONE
			var style = StyleBoxFlat.new()
			style.bg_color = Color(0.2, 0.2, 0.2, 0.9)
			style.border_width_left = 2
			style.border_width_right = 2
			style.border_width_top = 2
			style.border_width_bottom = 2
			style.border_color = Color(0.8, 0.6, 0.3)
			style.corner_radius_top_left = 8
			style.corner_radius_top_right = 8
			style.corner_radius_bottom_left = 8
			style.corner_radius_bottom_right = 8
			button.add_theme_stylebox_override("panel", style)

func select_message(index: int) -> void:
	if index < 0 or index >= available_messages.size():
		return
	
	var message = available_messages[index]
	
	message_sent.emit(message, character_type)
	
	show_message_feedback(message)
	
	close_wheel()
	
	print("Message sent: ", message)

func show_message_feedback(message: String) -> void:
	var feedback = Label.new()
	add_child(feedback)
	
	feedback.text = "💬 " + message
	feedback.position = Vector2(size.x / 2 - 200, size.y - 100)
	feedback.custom_minimum_size = Vector2(400, 60)
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feedback.add_theme_font_size_override("font_size", 20)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.9)
	style.border_color = Color(0.8, 0.6, 0.3)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	
	var panel = Panel.new()
	feedback.add_child(panel)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2.ZERO
	panel.custom_minimum_size = Vector2(400, 60)
	panel.z_index = -1
	
	feedback.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(feedback, "modulate:a", 1.0, 0.2)
	tween.tween_property(feedback, "modulate:a", 1.0, 2.0)
	tween.tween_property(feedback, "modulate:a", 0.0, 0.5)
	tween.tween_callback(feedback.queue_free)
