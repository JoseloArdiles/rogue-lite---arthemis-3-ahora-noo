extends Node
class_name LobbyFormHandler

## 📝 LOBBY FORM HANDLER
## Gestiona los formularios y modales del lobby
## 🔒 LÍMITE: 12 JUGADORES MÁXIMO

# ==================== SEÑALES ====================

signal create_server_confirmed(server_config: Dictionary)
signal create_server_cancelled()
signal password_confirmed(password: String)
signal password_cancelled()

# ==================== REFERENCIAS UI ====================

# Modal Crear Sala
var room_name_input: LineEdit
var max_players_container: HBoxContainer
var public_button: Button
var private_button: Button
var password_input: LineEdit
var password_container: VBoxContainer
var bots_container: HBoxContainer
var confirm_create_button: Button
var cancel_create_button: Button

# Modal Contraseña
var password_join_input: LineEdit
var confirm_password_button: Button
var cancel_password_button: Button
var password_server_name: Label

# ==================== ESTADO ====================

# 🔒 LÍMITE GLOBAL
const MAX_PLAYERS: int = 12

var new_room: Dictionary = {
	"name": "",
	"max_players": 4,
	"is_private": false,
	"password": "",
	"bots": 0
}

var pending_server_for_password: Dictionary = {}
var lobby_theme: Theme = null  # 🆕 Almacenar tema

# ==================== SETUP ====================

func initialize(lobby_node: Control) -> void:
	# 🆕 GUARDAR TEMA DEL LOBBY
	lobby_theme = lobby_node.theme
	
	_get_ui_references(lobby_node)
	_setup_buttons()
	_connect_signals()
	print("✅ LobbyFormHandler initialized (Max: ", MAX_PLAYERS, " players)")

func _get_ui_references(lobby_node: Control) -> void:
	# Modal Crear Sala
	room_name_input = lobby_node.get_node("%RoomNameInput")
	max_players_container = lobby_node.get_node("%MaxPlayersContainer")
	public_button = lobby_node.get_node("%PublicButton")
	private_button = lobby_node.get_node("%PrivateButton")
	password_input = lobby_node.get_node("%PasswordInput")
	password_container = lobby_node.get_node("%PasswordContainer")
	bots_container = lobby_node.get_node("%BotsContainer")
	confirm_create_button = lobby_node.get_node("%ConfirmCreateButton")
	cancel_create_button = lobby_node.get_node("%CancelCreateButton")
	
	# Modal Contraseña
	password_join_input = lobby_node.get_node("%PasswordJoinInput")
	confirm_password_button = lobby_node.get_node("%ConfirmPasswordButton")
	cancel_password_button = lobby_node.get_node("%CancelPasswordButton")
	password_server_name = lobby_node.get_node("%PasswordServerName")

func _setup_buttons() -> void:
	# 🆕 CONFIGURAR BOTONES DINÁMICOS CON DIFERENCIA
	call_deferred("_setup_max_players_buttons")
	call_deferred("_setup_bots_buttons")

func _setup_max_players_buttons() -> void:
	print("🔧 Configurando botones de jugadores...")
	
	# Limpiar contenedor
	for child in max_players_container.get_children():
		child.queue_free()
	
	var player_options = [2, 4, 6, 8, 10, 12]
	
	for num in player_options:
		var btn = Button.new()
		btn.text = str(num)
		btn.custom_minimum_size = Vector2(60, 40)
		btn.name = "BtnMax_" + str(num)
		
		# 🔧 SIMPLIFICAR: Usar un estilo básico sin tema
		var normal_style = StyleBoxFlat.new()
		normal_style.bg_color = Color(0.95, 0.93, 0.9, 1)
		normal_style.border_color = Color(0.75, 0.6, 0.3, 0.3)
		normal_style.border_width_left = 2
		normal_style.border_width_top = 2
		normal_style.border_width_right = 2
		normal_style.border_width_bottom = 2
		normal_style.corner_radius_top_left = 4
		normal_style.corner_radius_top_right = 4
		normal_style.corner_radius_bottom_left = 4
		normal_style.corner_radius_bottom_right = 4
		
		btn.add_theme_stylebox_override("normal", normal_style)
		
		# Conectar señal directamente
		btn.pressed.connect(
			func(): 
				print("  🔘 Botón de jugadores presionado: ", num)
				_set_max_players(num)
		)
		
		max_players_container.add_child(btn)
	
	print("  ✅ Botones de jugadores creados: ", player_options.size())
	call_deferred("_update_max_players_buttons")

func _on_max_players_button_pressed(num: int) -> void:
	_set_max_players(num)

func _setup_bots_buttons() -> void:
	print("🔧 Configurando botones de bots...")
	
	for child in bots_container.get_children():
		child.queue_free()
	
	# Crear botones de 0 a 4
	for num in range(5):
		var btn = Button.new()
		btn.text = "Sin" if num == 0 else str(num)
		btn.custom_minimum_size = Vector2(60, 40)
		btn.name = "BtnBots_" + str(num)
		
		# Mismo estilo básico
		var normal_style = StyleBoxFlat.new()
		normal_style.bg_color = Color(0.95, 0.93, 0.9, 1)
		normal_style.border_color = Color(0.75, 0.6, 0.3, 0.3)
		normal_style.border_width_left = 2
		normal_style.border_width_top = 2
		normal_style.border_width_right = 2
		normal_style.border_width_bottom = 2
		normal_style.corner_radius_top_left = 4
		normal_style.corner_radius_top_right = 4
		normal_style.corner_radius_bottom_left = 4
		normal_style.corner_radius_bottom_right = 4
		
		btn.add_theme_stylebox_override("normal", normal_style)
		
		# Conectar señal directamente
		btn.pressed.connect(
			func(): 
				print("  🔘 Botón de bots presionado: ", num)
				_set_bots(num)
		)
		
		bots_container.add_child(btn)
	
	print("  ✅ Botones de bots creados: 5")
	call_deferred("_update_bots_buttons")

func _on_bots_button_pressed(num: int) -> void:
	_set_bots(num)

func _connect_signals() -> void:
	# Modal crear sala
	confirm_create_button.pressed.connect(_on_confirm_create_pressed)
	cancel_create_button.pressed.connect(_on_cancel_create_pressed)
	
	# Botones público/privado
	public_button.pressed.connect(func(): _set_room_privacy(false))
	private_button.pressed.connect(func(): _set_room_privacy(true))
	
	# Modal contraseña
	confirm_password_button.pressed.connect(_on_confirm_password_pressed)
	cancel_password_button.pressed.connect(_on_cancel_password_pressed)

# ==================== MODAL CREAR SALA ====================

func show_create_modal(player_name: String) -> void:
	print("📝 Showing create modal for: ", player_name)
	
	# Reset form
	new_room = {
		"name": player_name + "'s Sala",
		"max_players": 4,
		"is_private": false,
		"password": "",
		"bots": 0
	}
	
	room_name_input.text = new_room.name
	_set_room_privacy(false)
	
	# 🆕 FORZAR ACTUALIZACIÓN VISUAL
	_update_max_players_buttons()
	_update_bots_buttons()
	
	room_name_input.grab_focus()
	print("  ✅ Modal ready, room name: ", new_room.name)

func _on_confirm_create_pressed() -> void:
	var room_name = room_name_input.text.strip_edges()
	
	if room_name.is_empty():
		push_error("Room name cannot be empty")
		return
	
	# 🆕 VALIDACIÓN: Verificar límite global
	if new_room.max_players > MAX_PLAYERS:
		push_error("Max players cannot exceed ", MAX_PLAYERS)
		return
	
	if new_room.is_private and password_input.text.strip_edges().is_empty():
		push_error("Private rooms require a password")
		return
	
	# 🆕 VALIDACIÓN: Bots deben dejar espacio para jugadores
	if new_room.bots >= new_room.max_players:
		push_error("Bots must leave at least 1 slot for human players")
		return
	
	new_room.name = room_name
	if new_room.is_private:
		new_room.password = password_input.text.strip_edges()
	
	print("✅ Form validated, creating server: ", new_room)
	create_server_confirmed.emit(new_room)

func _on_cancel_create_pressed() -> void:
	print("❌ Create modal cancelled")
	create_server_cancelled.emit()

func _set_room_privacy(is_private: bool) -> void:
	new_room.is_private = is_private
	
	_update_privacy_buttons()
	password_container.visible = is_private
	
	if is_private:
		password_input.grab_focus()
	
	print("🔒 Privacy set to: ", "Private" if is_private else "Public")

func _update_privacy_buttons() -> void:
	if new_room.is_private:
		public_button.remove_theme_color_override("font_color")
		private_button.add_theme_color_override("font_color", Color(0.89, 0.75, 0.25, 1))
	else:
		private_button.remove_theme_color_override("font_color")
		public_button.add_theme_color_override("font_color", Color(0.89, 0.75, 0.25, 1))

func _set_max_players(num: int) -> void:
	# 🆕 VALIDACIÓN: No exceder límite global
	if num > MAX_PLAYERS:
		push_warning("Cannot set max_players above ", MAX_PLAYERS)
		return
	
	new_room.max_players = num
	print("👥 Max players set to: ", num)
	
	_update_max_players_buttons()
	
	# Ajustar bots si excede el límite
	if new_room.bots >= num:
		new_room.bots = max(0, num - 1)  # Dejar al menos 1 espacio para humanos
		print("  🔄 Adjusted bots to: ", new_room.bots, " (max players changed)")
		_update_bots_buttons()

func _update_max_players_buttons() -> void:
	var buttons = max_players_container.get_children()
	for btn in buttons:
		var btn_value = int(btn.text)
		if btn_value == new_room.max_players:
			btn.add_theme_color_override("font_color", Color(0.89, 0.75, 0.25, 1))
		else:
			btn.remove_theme_color_override("font_color")
	
	print("  ✅ Updated max players buttons visual")

func _set_bots(num: int) -> void:
	# 🆕 VALIDACIÓN: Los bots no pueden ocupar todos los espacios
	if num >= new_room.max_players:
		push_warning("Bots must leave at least 1 slot for human players")
		return
	
	new_room.bots = num
	print("🤖 Bots set to: ", num)
	_update_bots_buttons()

func _update_bots_buttons() -> void:
	var buttons = bots_container.get_children()
	for i in range(buttons.size()):
		var btn = buttons[i]
		var btn_value = 0
		
		# Obtener valor del botón
		if btn.text == "Sin":
			btn_value = 0
		else:
			btn_value = int(btn.text)
		
		if btn_value == new_room.bots:
			btn.add_theme_color_override("font_color", Color(0.89, 0.75, 0.25, 1))
		else:
			btn.remove_theme_color_override("font_color")
	
	print("  ✅ Updated bots buttons visual")

# ==================== MODAL CONTRASEÑA ====================

func show_password_modal(server_data: Dictionary) -> void:
	pending_server_for_password = server_data
	password_server_name.text = server_data.get("name", "Unknown Server")
	password_join_input.text = ""
	password_join_input.grab_focus()

func _on_confirm_password_pressed() -> void:
	var password = password_join_input.text.strip_edges()
	password_confirmed.emit(password)

func _on_cancel_password_pressed() -> void:
	pending_server_for_password = {}
	password_cancelled.emit()

# ==================== VALIDACIÓN ====================

func validate_create_form() -> Dictionary:
	var result = {
		"valid": true,
		"error": ""
	}
	
	var room_name = room_name_input.text.strip_edges()
	
	if room_name.is_empty():
		result.valid = false
		result.error = "El nombre de la sala no puede estar vacío"
		return result
	
	# 🆕 VALIDACIÓN: Límite global
	if new_room.max_players > MAX_PLAYERS:
		result.valid = false
		result.error = "El máximo de jugadores no puede exceder " + str(MAX_PLAYERS)
		return result
	
	if new_room.is_private and password_input.text.strip_edges().is_empty():
		result.valid = false
		result.error = "Las salas privadas requieren contraseña"
		return result
	
	# 🆕 VALIDACIÓN: Bots vs humanos
	if new_room.bots >= new_room.max_players:
		result.valid = false
		result.error = "Los bots deben dejar al menos 1 espacio para jugadores"
		return result
	
	return result

# ==================== GETTERS ====================

func get_pending_server() -> Dictionary:
	return pending_server_for_password

func get_room_config() -> Dictionary:
	return new_room

func get_max_players_limit() -> int:
	return MAX_PLAYERS
