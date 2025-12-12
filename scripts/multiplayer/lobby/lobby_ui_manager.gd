extends Node
class_name LobbyUIManager

## 🎨 LOBBY UI MANAGER
## Gestiona toda la interfaz visual del lobby multiplayer

# ==================== SEÑALES ====================

signal server_item_selected(server_data: Dictionary)

# ==================== REFERENCIAS UI ====================

# Panel Principal
var back_button: Button
var create_button: Button
var refresh_button: Button
var search_input: LineEdit
var server_list: VBoxContainer
var status_label: Label

# Panel Lateral
var player_badge_name: Label
var player_stats: Label
var server_details_panel: PanelContainer
var server_name_label: Label
var server_host_label: Label
var server_floor_label: Label
var server_players_container: HBoxContainer
var server_bots_label: Label
var join_button: Button
var start_game_button: Button

# Modales
var create_modal: PanelContainer
var modal_overlay: ColorRect
var password_modal: PanelContainer
var password_modal_overlay: ColorRect

# ==================== ESTADO ====================

var current_filter: String = ""
var selected_server: Dictionary = {}

# ==================== SETUP ====================

func initialize(lobby_node: Control) -> void:
	_get_ui_references(lobby_node)
	_setup_initial_state()
	print("✅ LobbyUIManager initialized")

func _get_ui_references(lobby_node: Control) -> void:
	# Panel Principal
	back_button = lobby_node.get_node("%BackButton")
	create_button = lobby_node.get_node("%CreateButton")
	refresh_button = lobby_node.get_node("%RefreshButton")
	search_input = lobby_node.get_node("%SearchInput")
	server_list = lobby_node.get_node("%ServerList")
	status_label = lobby_node.get_node("%StatusLabel")
	
	# Panel Lateral
	player_badge_name = lobby_node.get_node("%PlayerBadgeName")
	player_stats = lobby_node.get_node("%PlayerStats")
	server_details_panel = lobby_node.get_node("%ServerDetailsPanel")
	server_name_label = lobby_node.get_node("%ServerNameLabel")
	server_host_label = lobby_node.get_node("%ServerHostLabel")
	server_players_container = lobby_node.get_node("%ServerPlayersContainer")
	server_bots_label = lobby_node.get_node("%ServerBotsLabel")
	join_button = lobby_node.get_node("%JoinButton")
	start_game_button = lobby_node.get_node_or_null("%StartGameButton")
	
	# Modales
	create_modal = lobby_node.get_node("%CreateModal")
	modal_overlay = lobby_node.get_node("%ModalOverlay")
	password_modal = lobby_node.get_node("%PasswordModal")
	password_modal_overlay = lobby_node.get_node("%PasswordModalOverlay")

func _setup_initial_state() -> void:
	# Ocultar modales
	create_modal.visible = false
	modal_overlay.visible = false
	password_modal.visible = false
	password_modal_overlay.visible = false
	server_details_panel.visible = false
	
	# Ocultar botón de start game inicialmente
	if start_game_button:
		start_game_button.visible = false

# ==================== ACTUALIZACIÓN DE UI ====================

func update_status(message: String) -> void:
	status_label.text = message
	print("Status: ", message)

func set_player_info(player_name: String, stats: String = "") -> void:
	player_badge_name.text = player_name
	if not stats.is_empty():
		player_stats.text = stats

func refresh_server_list(servers: Array[Dictionary], filter: String = "") -> void:
	current_filter = filter
	
	# Limpiar lista
	for child in server_list.get_children():
		child.queue_free()
	
	# Filtrar servidores
	var filtered_servers = servers
	if not filter.is_empty():
		filtered_servers = servers.filter(
			func(s): return filter.to_lower() in s.get("name", "").to_lower() or \
						   filter.to_lower() in s.get("host", "").to_lower()
		)
	
	# Crear items
	for server_data in filtered_servers:
		var item = _create_server_item(server_data)
		server_list.add_child(item)

func _create_server_item(server_data: Dictionary) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 80)
	
	# Estilo según estado
	var stylebox = StyleBoxFlat.new()
	stylebox.bg_color = Color(0.95, 0.93, 0.9, 1)
	stylebox.border_width_left = 2
	stylebox.border_width_top = 2
	stylebox.border_width_right = 2
	stylebox.border_width_bottom = 2
	stylebox.border_color = Color(0.75, 0.6, 0.3, 0.3)
	stylebox.corner_radius_top_left = 4
	stylebox.corner_radius_top_right = 4
	stylebox.corner_radius_bottom_left = 4
	stylebox.corner_radius_bottom_right = 4
	
	panel.add_theme_stylebox_override("panel", stylebox)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	margin.add_child(hbox)
	
	# Icono
	var icon_container = PanelContainer.new()
	icon_container.custom_minimum_size = Vector2(48, 48)
	var icon_style = StyleBoxFlat.new()
	icon_style.bg_color = Color(0.9, 0.9, 0.9, 1)
	icon_style.corner_radius_top_left = 4
	icon_style.corner_radius_top_right = 4
	icon_style.corner_radius_bottom_left = 4
	icon_style.corner_radius_bottom_right = 4
	icon_container.add_theme_stylebox_override("panel", icon_style)
	
	var icon_label = Label.new()
	icon_label.text = "🔒" if server_data.get("is_private", false) else "🌐"
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_label.add_theme_font_size_override("font_size", 24)
	icon_container.add_child(icon_label)
	hbox.add_child(icon_container)
	
	# Info
	var info_vbox = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(info_vbox)
	
	var name_hbox = HBoxContainer.new()
	name_hbox.add_theme_constant_override("separation", 8)
	info_vbox.add_child(name_hbox)
	
	var name_label = Label.new()
	name_label.text = server_data.get("name", "Unknown Server")
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1, 1))
	name_hbox.add_child(name_label)
	
	# Badge de estado
	var status_badge = _create_status_badge(server_data.get("status", "waiting"))
	name_hbox.add_child(status_badge)
	
	var host_label = Label.new()
	host_label.text = "Host: " + server_data.get("host", "Unknown") + " • Piso " + str(server_data.get("floor", 1))
	host_label.add_theme_font_size_override("font_size", 12)
	host_label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4, 1))
	info_vbox.add_child(host_label)
	
	# Stats
	var stats_hbox = HBoxContainer.new()
	stats_hbox.add_theme_constant_override("separation", 16)
	hbox.add_child(stats_hbox)
	
	var players_label = Label.new()
	players_label.text = "👥 " + str(server_data.get("players", 0)) + "/" + str(server_data.get("max_players", 4))
	players_label.add_theme_font_size_override("font_size", 14)
	stats_hbox.add_child(players_label)
	
	var ping_label = Label.new()
	var ping = server_data.get("ping", 50)
	ping_label.text = "📡 " + str(ping) + "ms"
	ping_label.add_theme_font_size_override("font_size", 14)
	
	if ping < 50:
		ping_label.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2, 1))
	elif ping < 100:
		ping_label.add_theme_color_override("font_color", Color(0.9, 0.75, 0.25, 1))
	else:
		ping_label.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2, 1))
	
	stats_hbox.add_child(ping_label)
	
	# Hacer clickeable
	var button = Button.new()
	button.flat = true
	button.custom_minimum_size = panel.custom_minimum_size
	button.pressed.connect(func(): _on_server_item_clicked(server_data))
	panel.add_child(button)
	panel.move_child(button, 0)
	
	return panel

func _create_status_badge(status: String) -> PanelContainer:
	var panel = PanelContainer.new()
	
	var style = StyleBoxFlat.new()
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 3
	
	var label = Label.new()
	label.add_theme_font_size_override("font_size", 10)
	
	match status:
		"waiting":
			style.bg_color = Color(0.2, 0.8, 0.2, 0.2)
			label.text = "ESPERANDO"
			label.add_theme_color_override("font_color", Color(0.2, 0.6, 0.2, 1))
		"full":
			style.bg_color = Color(0.8, 0.2, 0.2, 0.2)
			label.text = "LLENO"
			label.add_theme_color_override("font_color", Color(0.6, 0.2, 0.2, 1))
		"in_game":
			style.bg_color = Color(0.2, 0.6, 1.0, 0.2)
			label.text = "EN PARTIDA"
			label.add_theme_color_override("font_color", Color(0.2, 0.4, 0.8, 1))
	
	panel.add_theme_stylebox_override("panel", style)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_bottom", 2)
	panel.add_child(margin)
	margin.add_child(label)
	
	return panel

func _on_server_item_clicked(server_data: Dictionary) -> void:
	selected_server = server_data
	update_server_details(server_data)
	server_item_selected.emit(server_data)

# ==================== PANEL DE DETALLES ====================

func update_server_details(server_data: Dictionary) -> void:
	if server_data.is_empty():
		server_details_panel.visible = false
		return
	
	server_details_panel.visible = true
	
	server_name_label.text = server_data.get("name", "Unknown")
	server_host_label.text = "Host: " + server_data.get("host", "Unknown")
	
	# Limpiar jugadores
	for child in server_players_container.get_children():
		child.queue_free()
	
	# Agregar badges de jugadores
	var player_count = server_data.get("players", 1)
	var host_name = server_data.get("host", "Unknown")
	
	for i in range(player_count):
		var player_name = host_name if i == 0 else "Jugador" + str(i + 1)
		var badge = _create_player_badge(player_name, i == 0)
		server_players_container.add_child(badge)
	
	# Bots
	var bots = server_data.get("bots", 0)
	if bots > 0:
		server_bots_label.visible = true
		server_bots_label.text = "🤖 " + str(bots) + " bot(s) activo(s)"
	else:
		server_bots_label.visible = false
	
	# Estado del botón
	var status = server_data.get("status", "waiting")
	join_button.disabled = status != "waiting"
	
	if status == "waiting":
		if server_data.get("is_private", false):
			join_button.text = "🔒 INGRESAR CONTRASEÑA"
		else:
			join_button.text = "UNIRSE A SALA"
	else:
		join_button.text = "NO DISPONIBLE"

func _create_player_badge(player_name: String, is_host: bool) -> PanelContainer:
	var panel = PanelContainer.new()
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.95, 0.93, 0.9, 1)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.75, 0.6, 0.3, 1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	panel.add_theme_stylebox_override("panel", style)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	panel.add_child(margin)
	
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	margin.add_child(hbox)
	
	# Avatar
	var avatar = PanelContainer.new()
	avatar.custom_minimum_size = Vector2(24, 24)
	var avatar_style = StyleBoxFlat.new()
	avatar_style.bg_color = Color(0.118, 0.227, 0.373, 1)
	avatar_style.corner_radius_top_left = 2
	avatar_style.corner_radius_top_right = 2
	avatar_style.corner_radius_bottom_left = 2
	avatar_style.corner_radius_bottom_right = 2
	avatar.add_theme_stylebox_override("panel", avatar_style)
	
	var avatar_label = Label.new()
	avatar_label.text = player_name[0].to_upper()
	avatar_label.add_theme_color_override("font_color", Color.WHITE)
	avatar_label.add_theme_font_size_override("font_size", 14)
	avatar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(avatar_label)
	hbox.add_child(avatar)
	
	# Info
	var vbox = VBoxContainer.new()
	hbox.add_child(vbox)
	
	var name_label = Label.new()
	name_label.text = player_name
	name_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(name_label)
	
	if is_host:
		var host_label = Label.new()
		host_label.text = "ANFITRIÓN"
		host_label.add_theme_font_size_override("font_size", 9)
		host_label.add_theme_color_override("font_color", Color(0.89, 0.75, 0.25, 1))
		vbox.add_child(host_label)
	
	return panel

func clear_server_details() -> void:
	server_details_panel.visible = false
	selected_server = {}

# ==================== BOTONES ====================

func show_start_game_button(visible: bool) -> void:
	if start_game_button:
		start_game_button.visible = visible

func set_join_button_enabled(enabled: bool) -> void:
	join_button.disabled = not enabled

# ==================== MODALES ====================

func show_modal(modal_name: String) -> void:
	print("🔄 Mostrando modal: ", modal_name)
	
	match modal_name:
		"create":
			modal_overlay.visible = true
			create_modal.visible = true
			print("  ✅ Modal 'create' visible: ", create_modal.visible)
			print("  ✅ Overlay visible: ", modal_overlay.visible)
		"password":
			password_modal_overlay.visible = true
			password_modal.visible = true

func hide_modal(modal_name: String) -> void:
	match modal_name:
		"create":
			modal_overlay.visible = false
			create_modal.visible = false
		"password":
			password_modal_overlay.visible = false
			password_modal.visible = false

func hide_all_modals() -> void:
	modal_overlay.visible = false
	create_modal.visible = false
	password_modal_overlay.visible = false
	password_modal.visible = false

# ==================== GETTERS ====================

func get_selected_server() -> Dictionary:
	return selected_server

func get_search_filter() -> String:
	return search_input.text
