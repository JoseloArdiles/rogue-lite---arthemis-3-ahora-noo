extends Node
class_name LobbyServerManager

## 🌐 LOBBY SERVER MANAGER - WEBSOCKET REAL
## ✅ Implementación con detección automática de plataforma + WSS
## 🔒 LÍMITE: 12 JUGADORES MÁXIMO (incluye bots)

# ==================== SEÑALES ====================

signal server_created()
signal server_creation_failed(error: String)
signal connection_established()
signal peer_connected_notification(peer_id: int)
signal peer_disconnected_notification(peer_id: int)
signal server_disconnected()
signal server_full()  # 🆕 Nueva señal cuando servidor está lleno

# ==================== CONFIGURACIÓN ====================

# 🆕 NUEVA CONFIGURACIÓN WSS
@export var use_wss: bool = true  # Usar WebSocket Seguro
@export var wss_url: String = "wss://game.joseloardiles.online/ws"

# Configuración legacy (para ENet desktop)
@export var server_ip: String = "34.30.118.177"
@export var server_port: int = 8080

# 🔒 LÍMITE GLOBAL DE JUGADORES
const MAX_PLAYERS: int = 12  # ✅ LÍMITE FIJO: 12 jugadores máximo
var lobby_bots_data: Array[Dictionary] = []
# ==================== ESTADO ====================

var multiplayer_peer = null
var is_hosting: bool = false
var is_in_lobby: bool = false
var connected_players: Array[int] = []
var connection_attempt_count: int = 0
var max_connection_attempts: int = 3

var current_server_name: String = ""
var current_server_password: String = ""
var current_max_players: int = MAX_PLAYERS  # 🆕 Límite actual del servidor
var current_bots: int = 0  # 🆕 Cantidad de bots en la sala

# ==================== SETUP ====================

func initialize() -> void:
	print("✅ LobbyServerManager inicializado (WebSocket REAL)")
	if use_wss:
		print("  🔒 Modo: WSS (Seguro)")
		print("  📡 URL: ", wss_url)
	else:
		print("  📡 Servidor: ", server_ip, ":", server_port)
	print("  🌐 Plataforma: ", _get_platform_name())
	print("  👥 Límite jugadores: ", MAX_PLAYERS)
	reset()

func _get_platform_name() -> String:
	if OS.has_feature("web"):
		return "WEB (WebSocket)"
	else:
		return "DESKTOP (ENet)"

func get_lobby_bots_data() -> Array[Dictionary]:
	return lobby_bots_data
	
func generate_random_bots(count: int) -> Array[Dictionary]:
	if count <= 0:
		return []
	
	var bot_types = ["knight", "archer", "cleric"]
	var random_bots: Array[Dictionary] = []
	
	for i in range(count):
		var random_type = bot_types[randi() % bot_types.size()]
		var bot_data = {
			"type": random_type,
			"name": "Bot_" + str(randi() % 1000),
			"ai_controller": "companion_ai",
			"is_bot": true,
			"bot_id": "lobby_bot_" + str(i + 1)
		}
		random_bots.append(bot_data)
	
	return random_bots
	
# ==================== CREAR SERVIDOR (HOST) ====================

func create_online_server(server_config: Dictionary) -> void:
	print("╔═══════════════════════════════════════╗")
	print("🌐 CREANDO SERVIDOR COMO HOST...")
	print("  Nombre: ", server_config.get("name", "Mi Sala"))
	if use_wss:
		print("  🔒 Conectando a: ", wss_url)
	else:
		print("  Conectando a: ", server_ip, ":", server_port)
	
	# 🆕 VALIDACIÓN: Verificar que bots + jugadores no excedan límite
	var requested_max = server_config.get("max_players", 4)
	var requested_bots = server_config.get("bots", 0)
	current_bots = requested_bots
	lobby_bots_data = generate_random_bots(requested_bots)
	print("  🤖 Generated ", lobby_bots_data.size(), " random bots for lobby")
	var _generated_bots = generate_random_bots(requested_bots)

	if requested_max > MAX_PLAYERS:
		var error_msg = "Máximo de jugadores no puede exceder " + str(MAX_PLAYERS)
		print("  ❌ ", error_msg)
		server_creation_failed.emit(error_msg)
		return
	
	if requested_bots >= requested_max:
		var error_msg = "Los bots deben dejar al menos 1 espacio para jugadores"
		print("  ❌ ", error_msg)
		server_creation_failed.emit(error_msg)
		return
	
	print("  Máx. Jugadores: ", requested_max)
	print("  Bots: ", requested_bots)
	print("╚═══════════════════════════════════════╝")
	
	current_server_name = server_config.get("name", "Mi Sala")
	current_server_password = server_config.get("password", "")
	current_max_players = requested_max
	current_bots = requested_bots
	
	# 🆕 CREAR PEER SEGÚN PLATAFORMA
	var error = _create_client_connection()
	
	if error != OK:
		var error_msg = "Error al conectar: " + str(error)
		print("❌ ", error_msg)
		server_creation_failed.emit(error_msg)
		return
	
	multiplayer.multiplayer_peer = multiplayer_peer
	_connect_multiplayer_signals()
	
	is_hosting = true
	is_in_lobby = true
	
	print("⏳ Conectando al servidor headless...")

# ==================== UNIRSE A SERVIDOR (CLIENTE) ====================

func join_online_server(server_address: String = "", password: String = "") -> void:
	print("╔═══════════════════════════════════════╗")
	print("🌐 UNIÉNDOSE A SERVIDOR...")
	
	if use_wss:
		print("  🔒 URL: ", wss_url)
	else:
		if server_address.is_empty():
			server_address = server_ip
		print("  Dirección: ", server_address, ":", server_port)
	
	print("╚═══════════════════════════════════════╝")
	
	current_server_password = password
	
	# 🆕 CREAR PEER SEGÚN PLATAFORMA
	var error = _create_client_connection()
	
	if error != OK:
		var error_msg = "Error al conectar: " + str(error)
		print("❌ ", error_msg)
		server_creation_failed.emit(error_msg)
		return
	
	multiplayer.multiplayer_peer = multiplayer_peer
	_connect_multiplayer_signals()
	
	is_hosting = false
	is_in_lobby = true
	
	print("⏳ Conectando al servidor headless...")

# ==================== 🆕 CREACIÓN DE PEER MULTI-PLATAFORMA ====================

func _create_client_connection() -> int:
	if OS.has_feature("web"):
		# 🌐 WEB: Usar WebSocket (siempre WSS en web)
		print("  📱 Usando WebSocketMultiplayerPeer")
		multiplayer_peer = WebSocketMultiplayerPeer.new()
		
		var url = wss_url if use_wss else "ws://" + server_ip + ":" + str(server_port)
		print("  🔗 URL: ", url)
		
		var error = multiplayer_peer.create_client(url)
		
		if error != OK:
			print("  ❌ Error WebSocket: ", error)
		else:
			print("  ✅ WebSocket client creado")
		
		return error
	else:
		# 🖥️ DESKTOP: Usar ENet (no soporta WSS, usa IP directa)
		print("  🖥️ Usando ENetMultiplayerPeer")
		print("  ⚠️ ENet no soporta WSS, usando conexión directa")
		multiplayer_peer = ENetMultiplayerPeer.new()
		
		var error = multiplayer_peer.create_client(server_ip, server_port)
		
		if error != OK:
			print("  ❌ Error ENet: ", error)
		else:
			print("  ✅ ENet client creado")
		
		return error

func _connect_multiplayer_signals() -> void:
	# Desconectar señales anteriores
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)
	
	if multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.disconnect(_on_server_disconnected)
	
	if multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.disconnect(_on_peer_connected)
	
	if multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.disconnect(_on_peer_disconnected)
	
	# Conectar señales
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

# ==================== CALLBACKS DE MULTIPLAYER ====================

func _on_connected_to_server() -> void:
	print("✅ Conexión establecida!")
	print("  ├─ Peer ID: ", multiplayer.get_unique_id())
	print("  ├─ Es host: ", is_hosting)
	if use_wss:
		print("  └─ WSS: ", wss_url)
	else:
		print("  └─ Servidor: ", server_ip, ":", server_port)
	
	connection_attempt_count = 0
	
	if not connected_players.has(multiplayer.get_unique_id()):
		connected_players.append(multiplayer.get_unique_id())
	
	connection_established.emit()
	
	if is_hosting:
		server_created.emit()

func _on_connection_failed() -> void:
	connection_attempt_count += 1
	
	print("❌ Falló la conexión (Intento ", connection_attempt_count, "/", max_connection_attempts, ")")
	
	if connection_attempt_count >= max_connection_attempts:
		var error_msg = "No se pudo conectar al servidor después de " + str(max_connection_attempts) + " intentos"
		print("❌ ", error_msg)
		cleanup()
		server_creation_failed.emit(error_msg)
	else:
		print("⏳ Reintentando en 2 segundos...")
		await get_tree().create_timer(2.0).timeout
		
		if multiplayer_peer:
			var error = _create_client_connection()
			if error != OK:
				_on_connection_failed()
			else:
				multiplayer.multiplayer_peer = multiplayer_peer
				_connect_multiplayer_signals()

func _on_server_disconnected() -> void:
	print("⚠️ Servidor desconectado!")
	is_in_lobby = false
	connected_players.clear()
	server_disconnected.emit()

func _on_peer_connected(peer_id: int) -> void:
	print("📡 Peer conectado: ", peer_id)
	
	# 🆕 VALIDACIÓN: Verificar límite de jugadores
	var total_slots = current_max_players if is_hosting else MAX_PLAYERS
	var current_humans = connected_players.size() + 1  # +1 por el nuevo
	var total_occupied = current_humans + current_bots
	
	if total_occupied > total_slots:
		print("  ⚠️ SERVIDOR LLENO! (", total_occupied, "/", total_slots, ")")
		server_full.emit()
		
		# 🆕 RECHAZAR CONEXIÓN (solo si somos host)
		if is_hosting and multiplayer.is_server():
			multiplayer.multiplayer_peer.disconnect_peer(peer_id)
			print("  └─ Conexión rechazada: servidor lleno")
		return
	
	if not connected_players.has(peer_id):
		connected_players.append(peer_id)
		peer_connected_notification.emit(peer_id)
	
	print("  ├─ Total jugadores: ", connected_players.size())
	print("  └─ Espacios disponibles: ", total_slots - total_occupied)

func _on_peer_disconnected(peer_id: int) -> void:
	print("📡 Peer desconectado: ", peer_id)
	
	if connected_players.has(peer_id):
		connected_players.erase(peer_id)
		peer_disconnected_notification.emit(peer_id)

# ==================== LIMPIEZA ====================

func cleanup() -> void:
	print("🧹 Limpiando conexión...")
	
	# ✅ PRIMERO: Verificar si estamos en un contexto válido
	if not is_instance_valid(self):
		print("⚠️  LobbyServerManager ya no es válido, omitiendo cleanup")
		return
	
	# ✅ SEGUNDO: Guardar referencias a las señales antes de desconectar
	var signals_to_disconnect = [
		["connected_to_server", _on_connected_to_server],
		["connection_failed", _on_connection_failed],
		["server_disconnected", _on_server_disconnected],
		["peer_connected", _on_peer_connected],
		["peer_disconnected", _on_peer_disconnected]
	]
	
	# ✅ TERCERO: Desconectar señales de manera segura
	for signal_info in signals_to_disconnect:
		var signal_name = signal_info[0]
		var callable = signal_info[1]
		
		# Usar call_deferred para evitar problemas de concurrencia
		call_deferred("_safe_disconnect_signal", signal_name, callable)
	
	# ✅ CUARTO: Cerrar el peer si existe
	if multiplayer_peer and is_instance_valid(multiplayer_peer):
		if multiplayer_peer is WebSocketMultiplayerPeer:
			multiplayer_peer.close()
		elif multiplayer_peer is ENetMultiplayerPeer:
			multiplayer_peer.close()
		
		# NO asignar a multiplayer.multiplayer_peer = null aquí
		# Esto se hará en el método _exit_tree del lobby
	
	multiplayer_peer = null
	
	# ✅ QUINTO: Resetear estado
	reset()
	
	print("✅ Limpieza completa")

func _safe_disconnect_signal(signal_name: String, callable: Callable) -> void:
	# Verificar que multiplayer todavía exista
	if not multiplayer:
		print("⚠️  Multiplayer no disponible, no se puede desconectar: ", signal_name)
		return
	
	# Verificar que el árbol de escenas esté vivo
	if not get_tree():
		print("⚠️  Árbol de escenas no disponible, no se puede desconectar: ", signal_name)
		return
	
	# Desconectar de manera segura usando match
	match signal_name:
		"connected_to_server":
			if multiplayer.connected_to_server.is_connected(callable):
				multiplayer.connected_to_server.disconnect(callable)
		"connection_failed":
			if multiplayer.connection_failed.is_connected(callable):
				multiplayer.connection_failed.disconnect(callable)
		"server_disconnected":
			if multiplayer.server_disconnected.is_connected(callable):
				multiplayer.server_disconnected.disconnect(callable)
		"peer_connected":
			if multiplayer.peer_connected.is_connected(callable):
				multiplayer.peer_connected.disconnect(callable)
		"peer_disconnected":
			if multiplayer.peer_disconnected.is_connected(callable):
				multiplayer.peer_disconnected.disconnect(callable)

func reset() -> void:
	is_hosting = false
	is_in_lobby = false
	connected_players.clear()
	current_server_name = ""
	current_server_password = ""
	current_max_players = MAX_PLAYERS
	current_bots = 0
	connection_attempt_count = 0

# ==================== GETTERS ====================

func get_connected_player_count() -> int:
	return connected_players.size()

func is_server_host() -> bool:
	return is_hosting

func is_in_active_lobby() -> bool:
	return is_in_lobby

func get_connected_players() -> Array[int]:
	return connected_players

func get_current_server_address() -> String:
	if use_wss:
		return wss_url
	return server_ip

func get_connection_status() -> String:
	if not is_in_lobby:
		return "Desconectado"
	elif is_hosting:
		return "Host - " + str(connected_players.size()) + "/" + str(current_max_players) + " jugadores"
	else:
		return "Conectado - " + str(connected_players.size()) + " jugadores"

# 🆕 NUEVO: Verificar si hay espacio disponible
func has_available_slots() -> bool:
	var total_occupied = connected_players.size() + current_bots
	return total_occupied < current_max_players

func get_available_slots() -> int:
	var total_occupied = connected_players.size() + current_bots
	return max(0, current_max_players - total_occupied)

# ==================== 🆕 MOCK DE LISTA DE SERVIDORES ====================

func get_mock_servers() -> Array[Dictionary]:
	var mock_servers: Array[Dictionary] = []
	
	# 🆕 ACTUALIZADO: Respetar límite de 12 jugadores
	mock_servers.append({
		"name": "Sala Principal",
		"host": "Jugador1",
		"ip": server_ip if not use_wss else wss_url,
		"port": server_port,
		"floor": 1,
		"players": 2,
		"max_players": 4,
		"is_private": false,
		"password": "",
		"bots": 0,
		"status": "waiting",
		"ping": 45
	})
	
	# Sala llena (ejemplo)
	mock_servers.append({
		"name": "Veteranos del Piso 15",
		"host": "ProGamer99",
		"ip": server_ip if not use_wss else wss_url,
		"port": server_port,
		"floor": 15,
		"players": 12,  # 🆕 12/12 = LLENO
		"max_players": 12,
		"is_private": false,
		"password": "",
		"bots": 0,
		"status": "full",
		"ping": 52
	})
	
	# Sala privada con bots
	mock_servers.append({
		"name": "Amigos Solamente",
		"host": "Carlos123",
		"ip": server_ip if not use_wss else wss_url,
		"port": server_port,
		"floor": 5,
		"players": 2,
		"max_players": 4,
		"is_private": true,
		"password": "secreto123",
		"bots": 1,  # 🆕 2 humanos + 1 bot = 3/4
		"status": "waiting",
		"ping": 38
	})
	
	# Sala en partida
	mock_servers.append({
		"name": "Speed Run Piso 10",
		"host": "Speedster",
		"ip": server_ip if not use_wss else wss_url,
		"port": server_port,
		"floor": 10,
		"players": 3,
		"max_players": 8,
		"is_private": false,
		"password": "",
		"bots": 2,  # 🆕 3 humanos + 2 bots = 5/8
		"status": "in_game",
		"ping": 67
	})
	
	# 🆕 Si somos host, agregar nuestra sala al inicio
	if is_hosting and multiplayer.has_multiplayer_peer():
		var our_server = {
			"name": current_server_name if not current_server_name.is_empty() else "Mi Sala",
			"host": "Tú (Host)",
			"ip": server_ip if not use_wss else wss_url,
			"port": server_port,
			"floor": 1,
			"players": connected_players.size(),
			"max_players": current_max_players,
			"is_private": not current_server_password.is_empty(),
			"password": current_server_password,
			"bots": current_bots,
			"status": "waiting",
			"ping": 5
		}
		
		# 🆕 Actualizar estado si está lleno
		var total_occupied = our_server.players + current_bots
		if total_occupied >= current_max_players:
			our_server.status = "full"
		
		mock_servers.insert(0, our_server)
	
	return mock_servers

# ==================== DEBUG ====================

func print_status() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  LobbyServerManager Status")
	print("  Platform: ", _get_platform_name())
	print("  Using WSS: ", use_wss)
	if use_wss:
		print("  WSS URL: ", wss_url)
	else:
		print("  Server: ", server_ip, ":", server_port)
	print("  Hosting: ", is_hosting)
	print("  In Lobby: ", is_in_lobby)
	print("  Connected: ", multiplayer.has_multiplayer_peer())
	if multiplayer.has_multiplayer_peer():
		print("  Peer ID: ", multiplayer.get_unique_id())
	print("  Players: ", connected_players.size(), "/", current_max_players)
	print("  Bots: ", current_bots)
	print("  Available slots: ", get_available_slots())
	for player_id in connected_players:
		print("    - ", player_id)
	print("╚═══════════════════════════════════════╝")
