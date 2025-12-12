extends Control

## 🌐 MULTIPLAYER LOBBY - WebSocket con Mock de Salas
## ✅ Conexión real + UI con salas de ejemplo
## 🔒 LÍMITE: 12 JUGADORES MÁXIMO

# ==================== COMPONENTES ====================

var ui_manager: LobbyUIManager
var server_manager: LobbyServerManager
var form_handler: LobbyFormHandler

# ==================== REFERENCIAS UI ====================

@onready var back_button: Button = %BackButton
@onready var create_button: Button = %CreateButton
@onready var refresh_button: Button = %RefreshButton
@onready var search_input: LineEdit = %SearchInput
@onready var start_game_button: Button = %StartGameButton
@onready var join_button: Button = %JoinButton
@onready var modal_overlay: ColorRect = %ModalOverlay
@onready var password_modal_overlay: ColorRect = %PasswordModalOverlay

# ==================== CONFIGURACIÓN ====================

@export var game_scene: String = "res://scenes/main.tscn"
@export var character_selection_scene: String = "res://scenes/character_selection.tscn"

# ==================== ESTADO ====================

var player_name: String = "Player"
var auto_refresh_timer: Timer

# ==================== SETUP ====================

func _ready() -> void:
	# Generar nombre aleatorio
	player_name = "Player" + str(randi() % 1000)
	
	# Inicializar componentes
	_initialize_components()
	
	# Conectar señales
	_connect_signals()
	
	# Setup inicial
	ui_manager.set_player_info(player_name, "NIVEL: 1 • PARTIDAS: 0")
	
	# Mensaje de inicialización
	print("╔═══════════════════════════════════════╗")
	print("  Multiplayer Lobby Loaded (WebSocket)")
	print("  Mode: Online WebSocket + Mock Rooms")
	print("  Límite: 12 jugadores máximo")
	print("╚═══════════════════════════════════════╝")
	
	# Status inicial
	ui_manager.update_status("Listo - Crea una sala o únete a una existente")
	
	# 🆕 Cargar lista inicial de salas mock
	_refresh_server_list()
	
	# 🆕 Auto-refresh cada 5 segundos
	_setup_auto_refresh()

func _initialize_components() -> void:
	# UI Manager
	ui_manager = LobbyUIManager.new()
	add_child(ui_manager)
	ui_manager.initialize(self)
	
	# Server Manager
	server_manager = LobbyServerManager.new()
	add_child(server_manager)
	server_manager.initialize()
	
	# Form Handler
	form_handler = LobbyFormHandler.new()
	add_child(form_handler)
	form_handler.initialize(self)
	
	print("✅ All components initialized (WebSocket Online)")

func _connect_signals() -> void:
	print("🔗 Conectando señales...")
	
	# Botones principales
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
		print("  ✅ Conectado: back_button")
	
	if create_button:
		create_button.pressed.connect(_on_create_button_pressed)
		print("  ✅ Conectado: create_button")
	
	if refresh_button:
		refresh_button.pressed.connect(_on_refresh_pressed)
		print("  ✅ Conectado: refresh_button")
	
	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
		print("  ✅ Conectado: start_game_button")
	
	if join_button:
		join_button.pressed.connect(_on_join_button_pressed)
		print("  ✅ Conectado: join_button")
	
	# Search
	if search_input:
		search_input.text_changed.connect(_on_search_changed)
		print("  ✅ Conectado: search_input")
	
	# Modal overlays
	if modal_overlay:
		modal_overlay.gui_input.connect(_on_modal_overlay_input)
		print("  ✅ Conectado: modal_overlay")
	
	if password_modal_overlay:
		password_modal_overlay.gui_input.connect(_on_password_modal_overlay_input)
		print("  ✅ Conectado: password_modal_overlay")
	
	# UI Manager
	if ui_manager:
		ui_manager.server_item_selected.connect(_on_server_selected)
		print("  ✅ Conectado: ui_manager.server_item_selected")
	
	# Server Manager
	if server_manager:
		server_manager.server_created.connect(_on_server_created)
		server_manager.server_creation_failed.connect(_on_server_creation_failed)
		server_manager.connection_established.connect(_on_connection_established)
		server_manager.peer_connected_notification.connect(_on_peer_connected)
		server_manager.peer_disconnected_notification.connect(_on_peer_disconnected)
		server_manager.server_disconnected.connect(_on_server_disconnected)
		server_manager.server_full.connect(_on_server_full)
		print("  ✅ Conectadas todas las señales del server_manager")
	
	print("🎯 Todas las señales conectadas")

# ==================== 🆕 AUTO-REFRESH ====================

func _setup_auto_refresh() -> void:
	auto_refresh_timer = Timer.new()
	add_child(auto_refresh_timer)
	auto_refresh_timer.wait_time = 5.0
	auto_refresh_timer.timeout.connect(_refresh_server_list)
	auto_refresh_timer.start()

func _refresh_server_list() -> void:
	var servers = server_manager.get_mock_servers()
	ui_manager.refresh_server_list(servers, search_input.text)
	
	# Actualizar contador
	var count_label = get_node_or_null("%ServerList")
	if count_label and count_label.get_parent().has_node("../Header/Count"):
		var count = count_label.get_parent().get_node("../Header/Count") as Label
		if count:
			count.text = str(servers.size()) + " encontradas"

# ==================== CALLBACKS DE BOTONES ====================

func _on_back_pressed() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  🔙 Volviendo al menú principal...")
	print("╚═══════════════════════════════════════╝")
	
	# Detener auto-refresh
	if auto_refresh_timer:
		auto_refresh_timer.stop()
	
	# ❌ NO llamar cleanup() aquí, se llamará automáticamente en _exit_tree
	
	# Resetear GameModeManager
	if GameModeManager:
		GameModeManager.reset()
	
	# Volver al menú principal
	print("  → Volviendo a: MAIN_MENU")
	get_tree().change_scene_to_file("res://scenes/ui/menus/main_menu.tscn")


func _on_create_button_pressed() -> void:
	print("🔘 Botón 'Crear Sala' presionado")
	print("  ├─ Player name: ", player_name)
	
	# Mostrar modal de creación
	if form_handler:
		print("  ├─ FormHandler encontrado, mostrando modal...")
		form_handler.show_create_modal(player_name)
	else:
		print("  ❌ ERROR: FormHandler no encontrado!")
	
	if ui_manager:
		print("  ├─ UIManager encontrado, mostrando modal...")
		ui_manager.show_modal("create")
	else:
		print("  ❌ ERROR: UIManager no encontrado!")

func _on_refresh_pressed() -> void:
	ui_manager.update_status("🔄 Actualizando lista de salas...")
	_refresh_server_list()
	
	await get_tree().create_timer(0.3).timeout
	ui_manager.update_status("✅ Lista actualizada")

func _on_start_game_pressed() -> void:
	if not server_manager.is_server_host():
		push_warning("¡Solo el host puede iniciar el juego!")
		return
	
	print("╔═══════════════════════════════════════╗")
	print("  🎮 HOST: Iniciando juego...")
	print("  Jugadores conectados: ", server_manager.get_connected_player_count())
	print("╚═══════════════════════════════════════╝")
	
	if AudioManager:
		AudioManager.play_ui_confirm()
	
	# Navegar a selección de personaje
	if GameModeManager and GameModeManager.has_method("get_next_scene_for_mode"):
		var next_scene = GameModeManager.get_next_scene_for_mode()
		
		if next_scene.is_empty():
			get_tree().change_scene_to_file(character_selection_scene)
		else:
			print("  → Siguiente: ", next_scene.to_upper())
			get_tree().change_scene_to_file("res://scenes/" + next_scene + ".tscn")
	else:
		get_tree().change_scene_to_file(character_selection_scene)

func _on_join_button_pressed() -> void:
	var selected = ui_manager.get_selected_server()
	
	if selected.is_empty():
		ui_manager.update_status("⚠️ Selecciona un servidor primero")
		return
	
	# 🆕 Si es nuestra propia sala, no podemos unirnos
	if selected.get("host", "") == "Tú (Host)":
		ui_manager.update_status("⚠️ Ya estás en esta sala como host")
		return
	
	# 🆕 VALIDACIÓN: Verificar estado del servidor
	var status = selected.get("status", "waiting")
	
	if status == "full":
		_show_error_dialog(
			"Sala Llena",
			"Esta sala ya alcanzó el límite de jugadores.\n\n" +
			"Jugadores: " + str(selected.get("players", 0)) + "/" + str(selected.get("max_players", 12)) +
			"\n\nPor favor, selecciona otra sala o espera a que se libere un espacio."
		)
		ui_manager.update_status("❌ Esta sala está llena")
		return
	
	if status == "in_game":
		_show_error_dialog(
			"Partida en Curso",
			"Esta sala ya está en una partida activa.\n\n" +
			"No puedes unirte mientras el juego está en curso.\n\n" +
			"Espera a que termine la ronda o elige otra sala."
		)
		ui_manager.update_status("❌ Esta sala ya está en partida")
		return
	
	# 🆕 VALIDACIÓN: Verificar espacio considerando bots
	var players = selected.get("players", 0)
	var bots = selected.get("bots", 0)
	var max_players = selected.get("max_players", 12)
	var total_occupied = players + bots
	
	if total_occupied >= max_players:
		_show_error_dialog(
			"No Hay Espacio",
			"Esta sala no tiene espacios disponibles.\n\n" +
			"Jugadores: " + str(players) + "\n" +
			"Bots: " + str(bots) + "\n" +
			"Total: " + str(total_occupied) + "/" + str(max_players) +
			"\n\nSelecciona otra sala con espacios disponibles."
		)
		ui_manager.update_status("❌ No hay espacio en esta sala")
		return
	
	if selected.get("is_private", false):
		# Mostrar modal de contraseña
		form_handler.show_password_modal(selected)
		ui_manager.show_modal("password")
	else:
		_join_server_internal(selected)

func _on_search_changed(new_text: String) -> void:
	var servers = server_manager.get_mock_servers()
	ui_manager.refresh_server_list(servers, new_text)

# ==================== CALLBACKS DE UI MANAGER ====================

func _on_server_selected(server_data: Dictionary) -> void:
	# Habilitar/deshabilitar botón según estado
	var status = server_data.get("status", "waiting")
	var is_own_room = server_data.get("host", "") == "Tú (Host)"
	
	if is_own_room:
		ui_manager.set_join_button_enabled(false)
	elif status == "waiting":
		# 🆕 Verificar espacio disponible
		var players = server_data.get("players", 0)
		var bots = server_data.get("bots", 0)
		var max_players = server_data.get("max_players", 12)
		var has_space = (players + bots) < max_players
		
		ui_manager.set_join_button_enabled(has_space)
	else:
		ui_manager.set_join_button_enabled(false)

# ==================== CALLBACKS DE SERVER MANAGER ====================

func _on_server_created() -> void:
	print("✅ Servidor online creado exitosamente")
	ui_manager.update_status("✅ Sala creada - Esperando jugadores...")
	ui_manager.show_start_game_button(true)
	
	# Actualizar lista para mostrar nuestra sala
	_refresh_server_list()

func _on_server_creation_failed(error: String) -> void:
	ui_manager.update_status("❌ Error: " + error)
	
	# Mostrar diálogo de error
	_show_error_dialog("Error de Conexión", error)

func _on_connection_established() -> void:
	print("✅ Conexión WebSocket establecida en lobby")
	print("  ├─ Es host: ", server_manager.is_server_host())
	
	if server_manager.is_server_host():
		ui_manager.update_status("✅ Sala activa - Esperando jugadores...")
		ui_manager.show_start_game_button(true)
		
		# 🆕 FORZAR ACTUALIZACIÓN INMEDIATA CON TIMER
		await get_tree().create_timer(0.5).timeout
		_refresh_server_list()
		
		# 🆕 SELECCIONAR AUTOMÁTICAMENTE NUESTRA SALA
		await get_tree().create_timer(0.1).timeout
		var servers = server_manager.get_mock_servers()
		if not servers.is_empty():
			# Buscar nuestra sala (host = "Tú (Host)")
			for server in servers:
				if server.get("host", "") == "Tú (Host)":
					ui_manager._on_server_item_clicked(server)
					print("  🎯 Auto-selected our server: ", server.get("name", ""))
					break
	else:
		ui_manager.update_status("✅ ¡Conectado al servidor!")
		ui_manager.show_start_game_button(false)
	
	# Actualizar lista
	_refresh_server_list()

func _on_peer_connected(_peer_id: int) -> void:
	var player_count = server_manager.get_connected_player_count()
	ui_manager.update_status("📡 Jugador conectado - Total: " + str(player_count))
	
	# Actualizar detalles de servidor si está seleccionado
	var selected = ui_manager.get_selected_server()
	if not selected.is_empty():
		selected["players"] = player_count
		ui_manager.update_server_details(selected)

func _on_peer_disconnected(_peer_id: int) -> void:
	var player_count = server_manager.get_connected_player_count()
	ui_manager.update_status("📡 Jugador desconectado - Total: " + str(player_count))
	
	# Actualizar detalles de servidor si está seleccionado
	var selected = ui_manager.get_selected_server()
	if not selected.is_empty():
		selected["players"] = player_count
		ui_manager.update_server_details(selected)

func _on_server_disconnected() -> void:
	print("⚠️ Servidor WebSocket desconectado")
	ui_manager.update_status("❌ Desconectado del servidor")
	ui_manager.show_start_game_button(false)
	
	# Mostrar diálogo
	_show_error_dialog("Conexión Perdida", "Se perdió la conexión con el servidor.")
	
	# Actualizar lista
	_refresh_server_list()

# 🆕 NUEVO: Callback cuando servidor está lleno
func _on_server_full() -> void:
	print("⚠️ Servidor lleno, no se pueden aceptar más jugadores")
	ui_manager.update_status("⚠️ Servidor lleno - Máximo " + str(server_manager.MAX_PLAYERS) + " jugadores")
	
	_show_error_dialog(
		"Servidor Lleno",
		"El servidor ha alcanzado su capacidad máxima de " + str(server_manager.MAX_PLAYERS) + " jugadores.\n\n" +
		"No se pueden aceptar más conexiones en este momento.\n\n" +
		"Por favor, intenta más tarde o busca otro servidor."
	)

# ==================== CALLBACKS DE FORM HANDLER ====================

func _on_create_server_confirmed(server_config: Dictionary) -> void:
	ui_manager.hide_modal("create")
	
	# 🆕 VALIDACIÓN antes de crear
	var max_players = server_config.get("max_players", 4)
	var bots = server_config.get("bots", 0)
	
	if max_players > server_manager.MAX_PLAYERS:
		_show_error_dialog(
			"Límite Excedido",
			"El máximo de jugadores no puede exceder " + str(server_manager.MAX_PLAYERS) + ".\n\n" +
			"Por favor, ajusta la configuración de tu sala."
		)
		return
	
	if bots >= max_players:
		_show_error_dialog(
			"Configuración Inválida",
			"Los bots deben dejar al menos 1 espacio para jugadores humanos.\n\n" +
			"Por favor, ajusta la cantidad de bots."
		)
		return
	
	ui_manager.update_status("🔄 Conectando al servidor...")
	
	# 🆕 Crear servidor con configuración
	server_manager.create_online_server(server_config)
	
	# 🆕 CRÍTICO: Pasar bots del lobby al AIPartyManager
	if AIPartyManager:
		var lobby_bots_data = server_manager.get_lobby_bots_data()
		AIPartyManager.set_lobby_bots(lobby_bots_data)
		print("✅ Lobby bots passed to AIPartyManager: ", lobby_bots_data.size())

func _on_create_server_cancelled() -> void:
	ui_manager.hide_modal("create")

func _on_password_confirmed(password: String) -> void:
	var server_data = form_handler.get_pending_server()
	ui_manager.hide_modal("password")
	
	# Verificar contraseña (en este mock siempre aceptamos)
	# En un sistema real, el servidor validaría esto
	if password == server_data.get("password", ""):
		_join_server_internal(server_data, password)
	else:
		ui_manager.update_status("❌ Contraseña incorrecta")

func _on_password_cancelled() -> void:
	ui_manager.hide_modal("password")

# ==================== MODAL OVERLAYS ====================

func _on_modal_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		ui_manager.hide_modal("create")
		form_handler._on_cancel_create_pressed()

func _on_password_modal_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		ui_manager.hide_modal("password")
		form_handler._on_cancel_password_pressed()

# ==================== HELPERS INTERNOS ====================

func _join_server_internal(server_data: Dictionary, password: String = "") -> void:
	ui_manager.update_status("🔄 Conectando a " + server_data.get("name", "servidor") + "...")
	
	# 🆕 Conectar usando la IP del servidor
	var server_address = server_data.get("ip", server_manager.server_ip)
	server_manager.join_online_server(server_address, password)

# 🆕 NUEVO: Mostrar diálogos de error consistentes
func _show_error_dialog(title: String, message: String) -> void:
	var dialog = AcceptDialog.new()
	dialog.title = title
	dialog.dialog_text = message
	dialog.min_size = Vector2(400, 200)
	add_child(dialog)
	dialog.popup_centered()
	
	# Auto-limpiar después de cerrar
	dialog.confirmed.connect(func(): dialog.queue_free())
	dialog.canceled.connect(func(): dialog.queue_free())

# ==================== CLEANUP ====================

func _exit_tree() -> void:
	print("🌳 MultiplayerLobby saliendo del árbol...")
	
	# ✅ Asegurar que multiplayer.multiplayer_peer se cierre
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
		print("  ✅ Multiplayer peer cerrado")
	
	# ✅ Llamar cleanup() del server_manager
	if server_manager and is_instance_valid(server_manager):
		server_manager.cleanup()
	
	# ✅ Detener auto-refresh timer
	if auto_refresh_timer:
		auto_refresh_timer.stop()
		auto_refresh_timer.queue_free()
	
	print("✅ Limpieza completa de MultiplayerLobby")
