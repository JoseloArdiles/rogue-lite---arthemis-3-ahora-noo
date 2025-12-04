extends Control

## 🌐 MULTIPLAYER LOBBY - Compatible con WebSocket y ENet

# Referencias UI
@onready var server_list_container: VBoxContainer = $MainContainer/LeftPanel/ScrollContainer/ServerList
@onready var create_server_button: Button = $MainContainer/LeftPanel/ButtonsContainer/CreateServerButton
@onready var refresh_button: Button = $MainContainer/LeftPanel/ButtonsContainer/RefreshButton
@onready var back_button: Button = $MainContainer/LeftPanel/ButtonsContainer/BackButton

# Panel de creación de servidor
@onready var create_panel: Panel = $CreateServerPanel
@onready var server_name_input: LineEdit = $CreateServerPanel/VBoxContainer/ServerNameInput
@onready var max_players_spin: SpinBox = $CreateServerPanel/VBoxContainer/MaxPlayersContainer/MaxPlayersSpin
@onready var port_input: LineEdit = $CreateServerPanel/VBoxContainer/PortContainer/PortInput
@onready var confirm_create_button: Button = $CreateServerPanel/VBoxContainer/ButtonsContainer/ConfirmButton
@onready var cancel_create_button: Button = $CreateServerPanel/VBoxContainer/ButtonsContainer/CancelButton

# Panel de conexión
@onready var join_panel: Panel = $JoinServerPanel
@onready var join_ip_input: LineEdit = $JoinServerPanel/VBoxContainer/IPInput
@onready var join_port_input: LineEdit = $JoinServerPanel/VBoxContainer/PortInput
@onready var confirm_join_button: Button = $JoinServerPanel/VBoxContainer/ButtonsContainer/ConfirmButton
@onready var cancel_join_button: Button = $JoinServerPanel/VBoxContainer/ButtonsContainer/CancelButton

# Panel de información del jugador
@onready var player_name_input: LineEdit = $MainContainer/RightPanel/PlayerInfoContainer/PlayerNameInput
@onready var player_count_label: Label = $MainContainer/RightPanel/PlayerInfoContainer/PlayerCountLabel
@onready var status_label: Label = $MainContainer/RightPanel/StatusLabel

# Networking
var network_manager: NetworkManager = null
var lan_discovery: LANDiscovery = null

# Configuración
@export var game_scene: String = "res://scenes/main.tscn"
@export var character_selection_scene: String = "res://scenes/character_selection.tscn"
@export var default_port: int = 3500
@export var max_players: int = 4

# Variables
var player_name: String = "Player"
var is_hosting: bool = false
# ✅ Precargar script de constants para funciones estáticas
const ConstantsScript = preload("res://scripts/utils/constants.gd")
func _ready() -> void:
	# CRÍTICO: Asegurarse de que GameState está en modo MULTIPLAYER
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.MULTIPLAYER)
	
	# Ocultar paneles
	if create_panel:
		create_panel.visible = false
	if join_panel:
		join_panel.visible = false
	
	# Conectar señales
	create_server_button.pressed.connect(_on_create_server_pressed)
	refresh_button.pressed.connect(_on_refresh_pressed)
	back_button.pressed.connect(_on_back_pressed)
	
	if confirm_create_button:
		confirm_create_button.pressed.connect(_on_confirm_create_pressed)
	if cancel_create_button:
		cancel_create_button.pressed.connect(_on_cancel_create_pressed)
	
	if confirm_join_button:
		confirm_join_button.pressed.connect(_on_confirm_join_pressed)
	if cancel_join_button:
		cancel_join_button.pressed.connect(_on_cancel_join_pressed)
	
	if player_name_input:
		player_name_input.text_changed.connect(_on_player_name_changed)
	
	# Generar nombre aleatorio
	player_name = "Player" + str(randi() % 1000)
	if player_name_input:
		player_name_input.text = player_name
	
	# 🆕 Crear NetworkManager
	network_manager = get_node("/root/NetworkManager")
	
	# Conectar señales de NetworkManager
	network_manager.connection_established.connect(_on_connection_established)
	network_manager.connection_failed.connect(_on_connection_failed_signal)
	network_manager.peer_connected.connect(_on_peer_connected)
	network_manager.peer_disconnected.connect(_on_peer_disconnected)
	network_manager.server_disconnected.connect(_on_server_disconnected)
	
	# 🆕 Solo inicializar LAN Discovery si NO estamos en web
	if not ConstantsScript.is_web():
		_initialize_lan_discovery()
	else:
		print("📱 Web platform detected - LAN Discovery disabled")
		update_status("Modo Web - Conexión manual disponible")
		_show_manual_join_panel()
	
	print("╔═══════════════════════════════════════╗")
	print("  Multiplayer Lobby Loaded")
	print("  Platform: ", ConstantsScript.get_deployment_mode())
	print("  WebSocket Mode: ", ConstantsScript.should_use_websocket())
	print("╚═══════════════════════════════════════╝")

func _initialize_lan_discovery() -> void:
	lan_discovery = LANDiscovery.new()
	add_child(lan_discovery)
	
	# Conectar señales de descubrimiento
	lan_discovery.server_discovered.connect(_on_server_discovered)
	lan_discovery.server_lost.connect(_on_server_lost)
	
	# Iniciar búsqueda automática de servidores
	lan_discovery.start_listening()
	
	update_status("Buscando servidores en la red local...")

func _exit_tree() -> void:
	# Limpiar al salir
	if lan_discovery:
		lan_discovery.stop_listening()
		lan_discovery.stop_broadcasting()
	
	if network_manager:
		network_manager.disconnect_from_network()

# ==================== 🌐 CREAR SERVIDOR ====================

func _on_create_server_pressed() -> void:
	if create_panel:
		create_panel.visible = true
		if server_name_input:
			server_name_input.text = player_name + "'s Server"
			server_name_input.grab_focus()

func _on_confirm_create_pressed() -> void:
	var server_name = server_name_input.text if server_name_input else "Server"
	var port = int(port_input.text) if port_input else default_port
	var max_players_count = int(max_players_spin.value) if max_players_spin else max_players
	
	create_server(server_name, port, max_players_count)
	
	if create_panel:
		create_panel.visible = false

func _on_cancel_create_pressed() -> void:
	if create_panel:
		create_panel.visible = false

func create_server(server_name: String, port: int, max_players_count: int) -> void:
	update_status("Creando servidor...")
	
	# 🆕 Usar NetworkManager
	network_manager.max_players = max_players_count
	var error = network_manager.create_server(port, ConstantsScript.should_use_websocket())
	
	if error != OK:
		update_status("Error al crear servidor: " + str(error))
		return
	
	is_hosting = true
	
	# Iniciar broadcast del servidor (solo si no es WebSocket)
	if lan_discovery and not ConstantsScript.should_use_websocket():
		lan_discovery.start_broadcasting(server_name, port, max_players_count, 1)
	
	update_status("Servidor creado: " + server_name + " en puerto " + str(port))
	print("✅ Server created successfully")

func _on_connection_established() -> void:
	print("✅ Connection established!")
	
	if is_hosting:
		update_status("Servidor activo - Esperando jugadores...")
	else:
		update_status("¡Conectado al servidor!")
		
		# Detener la búsqueda de servidores
		if lan_discovery:
			lan_discovery.stop_listening()
	
	# Ir a selección de personajes tras conexión exitosa
	await get_tree().create_timer(1.0).timeout
	go_to_character_selection()

func _on_connection_failed_signal(error_msg: String) -> void:
	update_status("Error: " + error_msg)
	
	# Re-iniciar búsqueda si aplica
	if lan_discovery:
		lan_discovery.start_listening()

# ==================== 🌐 CONECTAR COMO CLIENTE ====================

func _on_refresh_pressed() -> void:
	# En web, mostrar panel de conexión manual
	if ConstantsScript.is_web():
		_show_manual_join_panel()
		return
	
	update_status("Buscando servidores...")
	clear_server_list()
	
	# Re-iniciar la búsqueda
	if lan_discovery:
		lan_discovery.stop_listening()
		await get_tree().create_timer(0.1).timeout
		lan_discovery.start_listening()
	
	# Esperar un poco para que lleguen broadcasts
	await get_tree().create_timer(2.0).timeout
	
	# Mostrar servidores encontrados
	var servers = lan_discovery.get_discovered_servers()
	
	if servers.is_empty():
		update_status("No se encontraron servidores. Puedes conectarte manualmente.")
		_show_manual_join_panel()
	else:
		update_status("Encontrados " + str(servers.size()) + " servidor(es)")

func _show_manual_join_panel() -> void:
	if join_panel:
		join_panel.visible = true
		if join_ip_input:
			# 🆕 En web, sugerir localhost o IP del servidor cloud
			if ConstantsScript.is_web():
				join_ip_input.text = "localhost"  # Cambiar por tu IP de Google Cloud
			else:
				join_ip_input.text = "localhost"
			join_ip_input.grab_focus()
		if join_port_input:
			join_port_input.text = str(default_port)

func _on_confirm_join_pressed() -> void:
	var ip = join_ip_input.text if join_ip_input else "localhost"
	var port = int(join_port_input.text) if join_port_input else default_port
	
	join_server(ip, port)
	
	if join_panel:
		join_panel.visible = false

func _on_cancel_join_pressed() -> void:
	if join_panel:
		join_panel.visible = false

func join_server(ip: String, port: int) -> void:
	update_status("Conectando a " + ip + ":" + str(port) + "...")
	
	# 🆕 Usar NetworkManager
	var error = network_manager.join_server(ip, port, ConstantsScript.should_use_websocket())
	
	if error != OK:
		update_status("Error al conectar: " + str(error))
		return
	
	is_hosting = false
	
	print("⏳ Connecting to server...")

# ==================== 📡 CALLBACKS DE RED ====================

func _on_peer_connected(id: int) -> void:
	print("📡 Peer connected: ", id)
	update_player_count()
	
	# Actualizar broadcast con nuevo número de jugadores
	if is_hosting and lan_discovery:
		var current_players = network_manager.get_peer_count()
		lan_discovery.server_info["current_players"] = current_players

func _on_peer_disconnected(id: int) -> void:
	print("📡 Peer disconnected: ", id)
	update_player_count()
	
	# Actualizar broadcast con nuevo número de jugadores
	if is_hosting and lan_discovery:
		var current_players = network_manager.get_peer_count()
		lan_discovery.server_info["current_players"] = current_players

func _on_server_disconnected() -> void:
	update_status("Servidor desconectado")
	
	# Re-iniciar búsqueda
	if lan_discovery:
		lan_discovery.start_listening()

# ==================== 🎮 NAVEGACIÓN ====================

func _on_back_pressed() -> void:
	print("╔═══════════════════════════════════════╗")
	print("Going back from multiplayer lobby...")
	print("  Cleaning up multiplayer state")
	print("╚═══════════════════════════════════════╝")
	
	# Detener descubrimiento y broadcasting
	if lan_discovery:
		lan_discovery.stop_listening()
		lan_discovery.stop_broadcasting()
	
	# Desconectar red
	if network_manager:
		network_manager.disconnect_from_network()
	
	# Resetear GameState a NONE
	if has_node("/root/GameState"):
		GameState.reset()
	
	print("  → Multiplayer cleaned up")
	print("  → Returning to game mode menu")
	
	# Volver a selección de modo de juego
	get_tree().change_scene_to_file("res://scenes/ui/menus/game_mode_menu.tscn")

func _on_player_name_changed(new_name: String) -> void:
	player_name = new_name

# ==================== 🔍 LAN DISCOVERY CALLBACKS ====================

func _on_server_discovered(server_info: Dictionary) -> void:
	print("Server discovered: ", server_info)
	add_server_to_list(server_info)
	
	var servers_count = lan_discovery.get_discovered_servers().size()
	update_status("Encontrados " + str(servers_count) + " servidor(es)")

func _on_server_lost(server_address: String) -> void:
	print("Server lost: ", server_address)
	refresh_server_list()

# ==================== 🎭 FLUJO DE JUEGO ====================

func go_to_character_selection() -> void:
	print("Going to character selection...")
	
	# Detener listening (pero mantener broadcasting si somos servidor)
	if lan_discovery:
		lan_discovery.stop_listening()
		if not is_hosting:
			lan_discovery.stop_broadcasting()
	
	# Cambiar a la escena de selección de personajes
	get_tree().change_scene_to_file(character_selection_scene)

func start_game() -> void:
	update_status("Iniciando juego...")
	
	# Detener broadcasting/listening
	if lan_discovery:
		lan_discovery.stop_listening()
		if is_hosting:
			pass  # El servidor sigue broadcasting mientras juega
	
	get_tree().change_scene_to_file(game_scene)

# ==================== 🎨 UI HELPERS ====================

func update_status(message: String) -> void:
	if status_label:
		status_label.text = message
	print("Status: ", message)

func update_player_count() -> void:
	if player_count_label:
		var connected_peers = network_manager.get_peer_count() if network_manager else 0
		player_count_label.text = "Jugadores: " + str(connected_peers)

func clear_server_list() -> void:
	if not server_list_container:
		return
	
	for child in server_list_container.get_children():
		child.queue_free()

func refresh_server_list() -> void:
	clear_server_list()
	
	if lan_discovery:
		var servers = lan_discovery.get_discovered_servers()
		for server_info in servers:
			add_server_to_list(server_info)

func add_server_to_list(server_info: Dictionary) -> void:
	if not server_list_container:
		return
	
	# Verificar si el servidor ya está en la lista
	var server_id = server_info.get("ip", "") + ":" + str(server_info.get("port", 0))
	
	for child in server_list_container.get_children():
		if child.has_meta("server_id") and child.get_meta("server_id") == server_id:
			# Ya existe, solo actualizar
			child.text = "%s (%d/%d)" % [
				server_info.get("name", "Unknown Server"),
				server_info.get("current_players", 0),
				server_info.get("max_players", 4)
			]
			return
	
	# Crear nuevo botón
	var server_button = Button.new()
	server_button.text = "%s (%d/%d)" % [
		server_info.get("name", "Unknown Server"),
		server_info.get("current_players", 0),
		server_info.get("max_players", 4)
	]
	server_button.custom_minimum_size = Vector2(0, 50)
	server_button.set_meta("server_id", server_id)
	
	# Verificar si está lleno
	if server_info.get("current_players", 0) >= server_info.get("max_players", 4):
		server_button.disabled = true
		server_button.text += " [LLENO]"
	else:
		server_button.pressed.connect(func():
			join_server(server_info.get("ip", "localhost"), server_info.get("port", default_port))
		)
	
	server_list_container.add_child(server_button)
	print("Added server to list: ", server_info.get("name"))
