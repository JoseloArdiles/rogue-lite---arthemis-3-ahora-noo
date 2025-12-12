extends Node

## 🖥️ SERVER MANAGER - AUTOLOAD PARA SERVIDOR HEADLESS
## Este script debe estar como Autoload en Project Settings
## 🔒 LÍMITE: 12 JUGADORES MÁXIMO

const PORT = 8080
const MAX_PLAYERS = 12  # ✅ LÍMITE CONSISTENTE

var server_peer: WebSocketMultiplayerPeer = null
var is_server_running: bool = false
var connected_players: Dictionary = {}  # 🆕 Tracking de jugadores

func _ready():
	# Solo iniciar servidor si estamos en modo headless
	if _is_dedicated_server():
		print("╔═══════════════════════════════════════╗")
		print("║   🖥️  SERVIDOR HEADLESS DETECTADO    ║")
		print("╚═══════════════════════════════════════╝")
		start_dedicated_server()
	else:
		print("📱 Cliente normal - No se inicia servidor")

func _is_dedicated_server() -> bool:
	# Detectar si estamos corriendo en modo servidor
	var args = OS.get_cmdline_args()
	
	# Verificar argumentos de línea de comandos
	for arg in args:
		if arg == "--server" or arg == "--headless":
			return true
	
	# También verificar feature tags
	if OS.has_feature("dedicated_server"):
		return true
	
	return false

func start_dedicated_server() -> void:
	print("🚀 Iniciando servidor dedicado...")
	print("  ├─ Puerto: ", PORT)
	print("  ├─ Máx. Jugadores: ", MAX_PLAYERS)
	print("  └─ Protocolo: WebSocket")
	
	# Crear peer de servidor WebSocket
	server_peer = WebSocketMultiplayerPeer.new()
	
	var error = server_peer.create_server(PORT, "0.0.0.0")
	
	if error != OK:
		print("❌ ERROR al crear servidor WebSocket: ", error)
		print("  Código de error: ", error)
		push_error("No se pudo iniciar el servidor en puerto " + str(PORT))
		return
	
	# Asignar el peer al multiplayer
	multiplayer.multiplayer_peer = server_peer
	
	# Conectar señales
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	
	is_server_running = true
	
	print("✅ Servidor WebSocket iniciado exitosamente")
	print("  ├─ Escuchando en: 0.0.0.0:", PORT)
	print("  ├─ Estado: ACTIVO")
	print("  ├─ Límite: ", MAX_PLAYERS, " jugadores")
	print("  └─ Esperando conexiones...")
	print("")
	print("╔═══════════════════════════════════════╗")
	print("║   🎮 SERVIDOR LISTO PARA JUGAR        ║")
	print("╚═══════════════════════════════════════╝")

func _on_peer_connected(peer_id: int) -> void:
	print("📡 Nuevo cliente conectado!")
	print("  ├─ Peer ID: ", peer_id)
	
	# 🔒 VALIDACIÓN DE LÍMITE
	if connected_players.size() >= MAX_PLAYERS:
		print("  ⚠️  SERVIDOR LLENO! (", connected_players.size(), "/", MAX_PLAYERS, ")")
		print("  🚫 Rechazando conexión de peer: ", peer_id)
		
		# Rechazar conexión
		if server_peer:
			server_peer.disconnect_peer(peer_id, true)
		
		return
	
	# Registrar jugador
	connected_players[peer_id] = {
		"id": peer_id,
		"connected_at": Time.get_unix_time_from_system(),
		"name": "Player" + str(peer_id)
	}
	
	print("  ├─ Jugadores totales: ", connected_players.size(), "/", MAX_PLAYERS)
	print("  ├─ Espacios disponibles: ", MAX_PLAYERS - connected_players.size())
	print("  └─ Timestamp: ", Time.get_datetime_string_from_system())
	
	# Enviar mensaje de bienvenida al cliente
	_send_welcome_message(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	print("📡 Cliente desconectado")
	print("  ├─ Peer ID: ", peer_id)
	
	# 🆕 Calcular duración de sesión
	if connected_players.has(peer_id):
		var duration = Time.get_unix_time_from_system() - connected_players[peer_id].connected_at
		print("  ├─ Duración: ", snappedf(duration, 0.1), "s")
		connected_players.erase(peer_id)
	
	print("  ├─ Jugadores restantes: ", connected_players.size(), "/", MAX_PLAYERS)
	print("  └─ Timestamp: ", Time.get_datetime_string_from_system())

func _send_welcome_message(peer_id: int) -> void:
	# Aquí puedes enviar datos iniciales al cliente
	print("  ├─ Enviando mensaje de bienvenida a ", peer_id)
	print("  └─ Slots disponibles: ", get_available_slots())

func get_connected_players_count() -> int:
	if not is_server_running:
		return 0
	return connected_players.size()

func is_server_full() -> bool:
	return connected_players.size() >= MAX_PLAYERS

func get_available_slots() -> int:
	return max(0, MAX_PLAYERS - connected_players.size())

func _process(_delta: float) -> void:
	# Mantener el servidor vivo y procesando
	if is_server_running and server_peer:
		server_peer.poll()

func _exit_tree() -> void:
	if is_server_running and server_peer:
		print("🛑 Cerrando servidor...")
		
		# Desconectar todos los clientes
		for peer_id in connected_players.keys():
			server_peer.disconnect_peer(peer_id)
		
		server_peer.close()
		is_server_running = false
		connected_players.clear()
		print("✅ Servidor cerrado correctamente")
