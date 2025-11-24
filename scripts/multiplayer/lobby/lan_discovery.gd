extends Node
class_name LANDiscovery

## Sistema de descubrimiento de servidores en LAN
## Usa UDP broadcast para anunciar y detectar servidores

signal server_discovered(server_info: Dictionary)
signal server_lost(server_address: String)

# Puerto para broadcast (diferente al puerto del juego)
const BROADCAST_PORT: int = 3501
const BROADCAST_INTERVAL: float = 1.0  # Segundos entre broadcasts
const SERVER_TIMEOUT: float = 3.0  # Segundos antes de considerar servidor perdido

# UDP para enviar/recibir broadcasts
var udp_broadcast: PacketPeerUDP = PacketPeerUDP.new()
var udp_listener: PacketPeerUDP = PacketPeerUDP.new()

# Información del servidor
var is_broadcasting: bool = false
var server_info: Dictionary = {}

# Servidores descubiertos
var discovered_servers: Dictionary = {}  # {address: {info, last_seen}}

# Timers
var broadcast_timer: Timer
var cleanup_timer: Timer

func _ready() -> void:
	# Crear timers
	broadcast_timer = Timer.new()
	broadcast_timer.wait_time = BROADCAST_INTERVAL
	broadcast_timer.one_shot = false
	broadcast_timer.timeout.connect(_broadcast_server_info)
	add_child(broadcast_timer)
	
	cleanup_timer = Timer.new()
	cleanup_timer.wait_time = 1.0
	cleanup_timer.one_shot = false
	cleanup_timer.timeout.connect(_cleanup_old_servers)
	add_child(cleanup_timer)
	
	print("LANDiscovery initialized")

## Iniciar broadcast del servidor
func start_broadcasting(server_name: String, port: int, max_players: int, current_players: int = 1) -> void:
	server_info = {
		"name": server_name,
		"port": port,
		"max_players": max_players,
		"current_players": current_players,
		"timestamp": Time.get_unix_time_from_system()
	}
	
	# Configurar UDP para broadcast
	udp_broadcast.set_broadcast_enabled(true)
	udp_broadcast.set_dest_address("255.255.255.255", BROADCAST_PORT)
	
	is_broadcasting = true
	broadcast_timer.start()
	
	print("Started broadcasting server: ", server_name, " on port ", port)

## Detener broadcast
func stop_broadcasting() -> void:
	is_broadcasting = false
	broadcast_timer.stop()
	udp_broadcast.close()
	print("Stopped broadcasting")

## Iniciar búsqueda de servidores
func start_listening() -> void:
	# Configurar UDP para escuchar broadcasts
	var error = udp_listener.bind(BROADCAST_PORT)
	
	if error != OK:
		push_error("Failed to bind UDP listener on port " + str(BROADCAST_PORT) + ": " + str(error))
		return
	
	cleanup_timer.start()
	set_process(true)
	
	print("Started listening for servers on port ", BROADCAST_PORT)

## Detener búsqueda
func stop_listening() -> void:
	set_process(false)
	cleanup_timer.stop()
	udp_listener.close()
	discovered_servers.clear()
	print("Stopped listening for servers")

func _process(_delta: float) -> void:
	# Solo procesar si estamos escuchando
	if not udp_listener.is_bound():
		return
	
	# Leer paquetes UDP entrantes
	while udp_listener.get_available_packet_count() > 0:
		var packet = udp_listener.get_packet()
		var sender_address = udp_listener.get_packet_ip()
		var _sender_port = udp_listener.get_packet_port()
		
		# Ignorar nuestros propios broadcasts
		if is_broadcasting and sender_address == "127.0.0.1":
			continue
		
		# Parsear información del servidor
		var json = JSON.new()
		var parse_result = json.parse(packet.get_string_from_utf8())
		
		if parse_result == OK:
			var data = json.data
			if data is Dictionary:
				_process_server_info(sender_address, data)

func _broadcast_server_info() -> void:
	if not is_broadcasting:
		return
	
	# Actualizar timestamp
	server_info["timestamp"] = Time.get_unix_time_from_system()
	
	# Actualizar número de jugadores si hay multiplayer activo
	if multiplayer.has_multiplayer_peer():
		server_info["current_players"] = multiplayer.get_peers().size() + 1
	
	# Convertir a JSON
	var json_string = JSON.stringify(server_info)
	var packet = json_string.to_utf8_buffer()
	
	# Enviar broadcast
	var error = udp_broadcast.put_packet(packet)
	
	if error != OK:
		push_error("Failed to send broadcast: " + str(error))

func _process_server_info(address: String, info: Dictionary) -> void:
	# Validar que tiene todos los campos necesarios
	if not info.has("name") or not info.has("port") or not info.has("max_players"):
		return
	
	# Crear identificador único
	var server_key = address + ":" + str(info.get("port", 0))
	
	# Verificar si es un servidor nuevo
	var is_new_server = not discovered_servers.has(server_key)
	
	# Actualizar información
	discovered_servers[server_key] = {
		"info": info,
		"address": address,
		"last_seen": Time.get_unix_time_from_system()
	}
	
	# Emitir señal si es nuevo
	if is_new_server:
		var server_data = {
			"name": info.get("name", "Unknown"),
			"ip": address,
			"port": info.get("port", 0),
			"current_players": info.get("current_players", 0),
			"max_players": info.get("max_players", 4)
		}
		server_discovered.emit(server_data)
		print("Discovered server: ", server_data["name"], " at ", address, ":", info.get("port"))

func _cleanup_old_servers() -> void:
	var current_time = Time.get_unix_time_from_system()
	var servers_to_remove: Array[String] = []
	
	# Buscar servidores que no han enviado broadcast recientemente
	for server_key in discovered_servers:
		var server_data = discovered_servers[server_key]
		var time_since_last_seen = current_time - server_data["last_seen"]
		
		if time_since_last_seen > SERVER_TIMEOUT:
			servers_to_remove.append(server_key)
	
	# Eliminar servidores perdidos
	for server_key in servers_to_remove:
		var server_data = discovered_servers[server_key]
		discovered_servers.erase(server_key)
		server_lost.emit(server_data["address"])
		print("Server lost: ", server_data["address"])

## Obtener lista de servidores descubiertos
func get_discovered_servers() -> Array[Dictionary]:
	var servers: Array[Dictionary] = []
	
	for server_key in discovered_servers:
		var server_data = discovered_servers[server_key]
		var server_info_dict = {
			"name": server_data["info"].get("name", "Unknown"),
			"ip": server_data["address"],
			"port": server_data["info"].get("port", 0),
			"current_players": server_data["info"].get("current_players", 0),
			"max_players": server_data["info"].get("max_players", 4)
		}
		servers.append(server_info_dict)
	
	return servers

## Limpiar todo al salir
func _exit_tree() -> void:
	stop_broadcasting()
	stop_listening()
