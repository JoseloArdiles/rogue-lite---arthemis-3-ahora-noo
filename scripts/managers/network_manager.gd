extends Node

## 🌐 NETWORK MANAGER - Gestión de WebSocket y ENet
## ✅ Compatible con Headless Server + HTML5 Client

# ✅ Precargar script de constants para funciones estáticas
const ConstantsScript = preload("res://scripts/utils/constants.gd")

# ==================== SEÑALES ====================

signal connection_established()
signal connection_failed(error: String)
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal server_disconnected()

# ==================== CONFIGURACIÓN ====================

@export_group("Network Settings")
@export var server_address: String = "localhost"
@export var server_port: int = 3500
@export var max_players: int = 4

# ==================== ESTADO ====================

enum NetworkMode {
	NONE,
	WEBSOCKET_SERVER,  # Headless server en Google Cloud
	WEBSOCKET_CLIENT,  # Cliente HTML5 en navegador
	ENET_SERVER,       # Servidor local para testing
	ENET_CLIENT        # Cliente desktop para testing
}

var current_mode: NetworkMode = NetworkMode.NONE
var peer: MultiplayerPeer = null
var network_connected: bool = false

# ==================== SETUP ====================

func _ready() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  NetworkManager Initialized")
	print("  Deployment: ", ConstantsScript.get_deployment_mode())
	print("  Should use WebSocket: ", ConstantsScript.should_use_websocket())
	print("╚═══════════════════════════════════════╝")
	
	# Conectar señales de multiplayer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

# ==================== 🌐 CREAR SERVIDOR ====================

func create_server(port: int = -1, use_websocket: bool = false) -> Error:
	if port < 0:
		port = server_port
	
	# 🆕 Auto-detectar modo según plataforma
	if use_websocket or ConstantsScript.should_use_websocket():
		return _create_websocket_server(port)
	else:
		return _create_enet_server(port)

## 🆕 Crear servidor WebSocket (para Headless)
func _create_websocket_server(port: int) -> Error:
	print("╔═══════════════════════════════════════╗")
	print("  Creating WebSocket Server")
	print("  Port: ", port)
	print("  Max Players: ", max_players)
	print("╚═══════════════════════════════════════╝")
	
	peer = WebSocketMultiplayerPeer.new()
	
	var error = peer.create_server(port, "*", max_players)
	
	if error != OK:
		push_error("Failed to create WebSocket server: ", error)
		return error
	
	multiplayer.multiplayer_peer = peer
	current_mode = NetworkMode.WEBSOCKET_SERVER
	network_connected = true
	
	print("✅ WebSocket Server created successfully")
	connection_established.emit()
	
	return OK

## Crear servidor ENet (para testing local)
func _create_enet_server(port: int) -> Error:
	print("╔═══════════════════════════════════════╗")
	print("  Creating ENet Server")
	print("  Port: ", port)
	print("  Max Players: ", max_players)
	print("╚═══════════════════════════════════════╝")
	
	peer = ENetMultiplayerPeer.new()
	
	var error = peer.create_server(port, max_players)
	
	if error != OK:
		push_error("Failed to create ENet server: ", error)
		return error
	
	multiplayer.multiplayer_peer = peer
	current_mode = NetworkMode.ENET_SERVER
	network_connected = true
	
	print("✅ ENet Server created successfully")
	connection_established.emit()
	
	return OK

# ==================== 🌐 CONECTAR COMO CLIENTE ====================

func join_server(address: String = "", port: int = -1, use_websocket: bool = false) -> Error:
	if address.is_empty():
		address = server_address
	if port < 0:
		port = server_port
	
	# 🆕 Auto-detectar modo según plataforma
	if use_websocket or ConstantsScript.should_use_websocket():
		return _join_websocket_server(address, port)
	else:
		return _join_enet_server(address, port)

## 🆕 Conectar a servidor WebSocket (para HTML5)
func _join_websocket_server(address: String, port: int) -> Error:
	print("╔═══════════════════════════════════════╗")
	print("  Connecting to WebSocket Server")
	print("  Address: ", address)
	print("  Port: ", port)
	print("╚═══════════════════════════════════════╝")
	
	peer = WebSocketMultiplayerPeer.new()
	
	# 🆕 Construir URL de WebSocket
	var ws_url = "ws://" + address + ":" + str(port)
	
	var error = peer.create_client(ws_url)
	
	if error != OK:
		push_error("Failed to connect to WebSocket server: ", error)
		connection_failed.emit("Failed to connect: " + str(error))
		return error
	
	multiplayer.multiplayer_peer = peer
	current_mode = NetworkMode.WEBSOCKET_CLIENT
	
	print("⏳ Connecting to WebSocket server...")
	
	return OK

## Conectar a servidor ENet (para testing local)
func _join_enet_server(address: String, port: int) -> Error:
	print("╔═══════════════════════════════════════╗")
	print("  Connecting to ENet Server")
	print("  Address: ", address)
	print("  Port: ", port)
	print("╚═══════════════════════════════════════╝")
	
	peer = ENetMultiplayerPeer.new()
	
	var error = peer.create_client(address, port)
	
	if error != OK:
		push_error("Failed to connect to ENet server: ", error)
		connection_failed.emit("Failed to connect: " + str(error))
		return error
	
	multiplayer.multiplayer_peer = peer
	current_mode = NetworkMode.ENET_CLIENT
	
	print("⏳ Connecting to ENet server...")
	
	return OK

# ==================== 🔌 DESCONECTAR ====================

func disconnect_from_network() -> void:
	print("Disconnecting from network...")
	
	if peer:
		peer.close()
		peer = null
	
	multiplayer.multiplayer_peer = null
	network_connected = false
	current_mode = NetworkMode.NONE
	
	print("✅ Disconnected")

# ==================== 📡 CALLBACKS DE RED ====================

func _on_peer_connected(id: int) -> void:
	print("📡 Peer connected: ", id)
	peer_connected.emit(id)

func _on_peer_disconnected(id: int) -> void:
	print("📡 Peer disconnected: ", id)
	peer_disconnected.emit(id)

func _on_connection_failed() -> void:
	print("❌ Connection failed!")
	network_connected = false
	current_mode = NetworkMode.NONE
	connection_failed.emit("Connection failed")

func _on_connected_to_server() -> void:
	print("✅ Connected to server!")
	network_connected = true
	connection_established.emit()

func _on_server_disconnected() -> void:
	print("⚠️ Server disconnected!")
	network_connected = false
	current_mode = NetworkMode.NONE
	server_disconnected.emit()

# ==================== 🔍 QUERIES ====================

func is_server() -> bool:
	return multiplayer.is_server()

func is_client() -> bool:
	return multiplayer.has_multiplayer_peer() and not multiplayer.is_server()

func get_unique_id() -> int:
	return multiplayer.get_unique_id()

func get_connected_peers() -> PackedInt32Array:
	return multiplayer.get_peers()

func get_peer_count() -> int:
	if not multiplayer.has_multiplayer_peer():
		return 0
	return multiplayer.get_peers().size() + 1  # +1 para incluir este peer

func get_network_mode_string() -> String:
	match current_mode:
		NetworkMode.NONE:
			return "NONE"
		NetworkMode.WEBSOCKET_SERVER:
			return "WEBSOCKET_SERVER"
		NetworkMode.WEBSOCKET_CLIENT:
			return "WEBSOCKET_CLIENT"
		NetworkMode.ENET_SERVER:
			return "ENET_SERVER"
		NetworkMode.ENET_CLIENT:
			return "ENET_CLIENT"
		_:
			return "UNKNOWN"

# ==================== 📊 DEBUG ====================

func print_status() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  NetworkManager Status")
	print("  Mode: ", get_network_mode_string())
	print("  Connected: ", network_connected)
	print("  Is Server: ", is_server())
	print("  Peer ID: ", get_unique_id())
	print("  Peers: ", get_peer_count())
	print("  Deployment: ", ConstantsScript.get_deployment_mode())
	print("╚═══════════════════════════════════════╝")

# ==================== 🆕 HELPERS PARA CONFIGURACIÓN ====================

## Configurar servidor para Google Cloud (headless)
func setup_cloud_server(port: int = 8080) -> Error:
	print("╔═══════════════════════════════════════╗")
	print("  🌩️  GOOGLE CLOUD SERVER SETUP")
	print("  Port: ", port)
	print("╚═══════════════════════════════════════╝")
	
	return create_server(port, true)  # true = forzar WebSocket

## Configurar cliente web (HTML5)
func setup_web_client(server_url: String, port: int = 8080) -> Error:
	print("╔═══════════════════════════════════════╗")
	print("  🌐 WEB CLIENT SETUP")
	print("  Server: ", server_url, ":", port)
	print("╚═══════════════════════════════════════╝")
	
	return join_server(server_url, port, true)  # true = forzar WebSocket

## Configurar para testing local
func setup_local_testing(is_host: bool, port: int = 3500) -> Error:
	print("╔═══════════════════════════════════════╗")
	print("  🧪 LOCAL TESTING SETUP")
	print("  Mode: ", "HOST" if is_host else "CLIENT")
	print("  Port: ", port)
	print("╚═══════════════════════════════════════╝")
	
	if is_host:
		return create_server(port, false)  # false = usar ENet
	else:
		return join_server("localhost", port, false)
