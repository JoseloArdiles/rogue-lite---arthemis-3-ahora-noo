extends Node

## 🖥️ SERVIDOR HEADLESS - Con soporte WebSocket
## ✅ Acepta conexiones de ENet (desktop) y WebSocket (web)
## 🔒 LÍMITE: 12 JUGADORES MÁXIMO

@export var server_port: int = 8080
const MAX_PLAYERS: int = 12  # 🔒 LÍMITE FIJO GLOBAL
@export var use_websocket: bool = true  # 🆕 Activar WebSocket por defecto

var players: Dictionary = {}  # peer_id -> player_data
var server_peer = null

func _ready() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  🖥️  SERVIDOR HEADLESS INICIADO")
	print("  Puerto: ", server_port)
	print("  Máx. Jugadores: ", MAX_PLAYERS)
	print("  WebSocket: ", "ENABLED" if use_websocket else "DISABLED")
	print("╚═══════════════════════════════════════╝")
	
	# 🆕 Detectar si estamos en headless
	if DisplayServer.get_name() == "headless":
		print("  ✅ Modo headless detectado")
		use_websocket = true  # Forzar WebSocket en headless
	
	# Crear servidor
	_create_server()

func _create_server() -> void:
	if use_websocket:
		# 🌐 Servidor WebSocket
		print("  🌐 Creando servidor WebSocket...")
		server_peer = WebSocketMultiplayerPeer.new()
		
		# 🔧 CORREGIDO: WebSocket solo acepta puerto
		var error = server_peer.create_server(server_port)
		
		if error == OK:
			print("  ✅ Servidor WebSocket activo en puerto ", server_port)
			print("  ⚠️  NOTA: WebSocket no limita conexiones por API")
			print("  📊 Control de límite será manual en _on_peer_connected")
			multiplayer.multiplayer_peer = server_peer
			_connect_signals()
		else:
			print("  ❌ Error al crear servidor WebSocket: ", error)
			_try_enet_fallback()
	else:
		# 🖥️ Servidor ENet (legacy)
		_create_enet_server()

func _try_enet_fallback() -> void:
	print("  🔄 Intentando fallback a ENet...")
	_create_enet_server()

func _create_enet_server() -> void:
	print("  🖥️ Creando servidor ENet...")
	server_peer = ENetMultiplayerPeer.new()
	
	# ENet SÍ acepta max_players como segundo parámetro
	var error = server_peer.create_server(server_port, MAX_PLAYERS)
	
	if error == OK:
		print("  ✅ Servidor ENet activo en puerto ", server_port)
		print("  📊 Límite de conexiones: ", MAX_PLAYERS)
		multiplayer.multiplayer_peer = server_peer
		_connect_signals()
	else:
		print("  ❌ Error al crear servidor: ", error)
		get_tree().quit()

func _connect_signals() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	print("  ✅ Señales conectadas")

func _on_peer_connected(id: int) -> void:
	print("📡 Jugador conectado: ", id)
	
	# 🔒 VALIDACIÓN DE LÍMITE
	if players.size() >= MAX_PLAYERS:
		print("  ⚠️  SERVIDOR LLENO! (", players.size(), "/", MAX_PLAYERS, ")")
		print("  🚫 Rechazando conexión de peer: ", id)
		
		# 🆕 RECHAZAR CONEXIÓN
		if server_peer is WebSocketMultiplayerPeer:
			server_peer.disconnect_peer(id, true)  # close_handshake = true
		elif server_peer is ENetMultiplayerPeer:
			server_peer.disconnect_peer(id, true)
		
		return
	
	# Crear datos del jugador
	players[id] = {
		"id": id,
		"name": "Player" + str(id),
		"position": Vector2(500, 300),
		"character_type": "KNIGHT",
		"health": 100,
		"level": 1,
		"connected_at": Time.get_unix_time_from_system()
	}
	
	print("  ├─ Total jugadores: ", players.size(), "/", MAX_PLAYERS)
	print("  ├─ Espacios disponibles: ", MAX_PLAYERS - players.size())
	print("  └─ Peer type: ", "WebSocket" if server_peer is WebSocketMultiplayerPeer else "ENet")
	
	# 🆕 Notificar a todos los jugadores del nuevo jugador
	_broadcast_player_joined(id)

func _on_peer_disconnected(id: int) -> void:
	print("📡 Jugador desconectado: ", id)
	
	if players.has(id):
		var duration = Time.get_unix_time_from_system() - players[id].connected_at
		print("  ├─ Duración sesión: ", snappedf(duration, 0.1), "s")
		print("  └─ Jugadores restantes: ", players.size() - 1, "/", MAX_PLAYERS)
		players.erase(id)
		
		# 🆕 Notificar a todos
		_broadcast_player_left(id)

# ==================== 🆕 RPCs DE SINCRONIZACIÓN ====================

func _broadcast_player_joined(player_id: int) -> void:
	"""Notifica a todos los clientes que un jugador se unió"""
	for peer_id in multiplayer.get_peers():
		if peer_id != player_id:
			notify_player_joined.rpc_id(peer_id, player_id, players[player_id])

func _broadcast_player_left(player_id: int) -> void:
	"""Notifica a todos los clientes que un jugador se fue"""
	for peer_id in multiplayer.get_peers():
		notify_player_left.rpc_id(peer_id, player_id)

@rpc("authority", "call_remote", "reliable")
func notify_player_joined(player_id: int, player_data: Dictionary) -> void:
	pass  # Los clientes reciben esta notificación

@rpc("authority", "call_remote", "reliable")
func notify_player_left(player_id: int) -> void:
	pass  # Los clientes reciben esta notificación

# ==================== PROCESAMIENTO ====================

func _process(_delta: float) -> void:
	# Aquí puedes agregar lógica del servidor como spawneo de enemigos, etc.
	pass

# ==================== GESTIÓN DE JUGADORES ====================

func get_player_count() -> int:
	return players.size()

func get_player_data(peer_id: int) -> Dictionary:
	return players.get(peer_id, {})

func is_server_full() -> bool:
	return players.size() >= MAX_PLAYERS

func get_available_slots() -> int:
	return MAX_PLAYERS - players.size()

func print_status() -> void:
	print("═══════════════════════════════════════")
	print("SERVER STATUS")
	print("  Tipo: ", "WebSocket" if server_peer is WebSocketMultiplayerPeer else "ENet")
	print("  Puerto: ", server_port)
	print("  Jugadores: ", get_player_count(), "/", MAX_PLAYERS)
	print("  Disponibles: ", get_available_slots())
	
	for id in players.keys():
		var p = players[id]
		var duration = Time.get_unix_time_from_system() - p.connected_at
		print("    - ID: ", id, " | ", p.name, " | ", snappedf(duration, 0.1), "s")
	
	print("═══════════════════════════════════════")

# ==================== COMANDOS DE CONSOLA ====================

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_S:
				print_status()
			KEY_Q:
				print("Cerrando servidor...")
				get_tree().quit()

# ==================== HEARTBEAT ====================

func _ready_heartbeat() -> void:
	var timer = Timer.new()
	add_child(timer)
	timer.wait_time = 30.0
	timer.timeout.connect(_print_heartbeat)
	timer.start()

func _print_heartbeat() -> void:
	var uptime = Time.get_ticks_msec() / 1000.0
	var status = "FULL" if is_server_full() else "ACCEPTING"
	print("💓 Heartbeat - Status: ", status, " | Jugadores: ", players.size(), "/", MAX_PLAYERS, " | Uptime: ", snappedf(uptime, 1), "s")
