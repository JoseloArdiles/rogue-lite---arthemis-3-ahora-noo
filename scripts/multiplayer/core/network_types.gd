extends Node
class_name NetworkTypes

## 🌐 TIPOS Y ENUMS PARA SISTEMA MULTIPLAYER WEBSOCKET

# ==================== MODOS DE RED ====================

enum NetworkMode {
	NONE,
	ONLINE_WEBSOCKET    # Único modo soportado
}

enum ConnectionType {
	NONE,
	HOST,
	CLIENT
}

# ==================== ESTADOS ====================

enum NetworkState {
	DISCONNECTED,
	CONNECTING,
	CONNECTED,
	ERROR
}

# ==================== CONFIGURACIÓN ====================

class NetworkConfig:
	var mode: NetworkMode = NetworkMode.ONLINE_WEBSOCKET
	var connection_type: ConnectionType = ConnectionType.NONE
	
	# Configuración de servidor
	var server_name: String = "My Server"
	var server_port: int = 8080  # Puerto WebSocket estándar
	var max_players: int = 4
	var is_private: bool = false
	var password: String = ""
	
	# Configuración de cliente
	var server_address: String = ""
	
	func _init():
		pass
	
	func is_valid() -> bool:
		return true  # Siempre válido para WebSocket

# ==================== INFORMACIÓN DE SERVIDOR ====================

class ServerInfo:
	var name: String = ""
	var ip: String = ""
	var port: int = 8080  # WebSocket default
	var current_players: int = 0
	var max_players: int = 4
	var is_private: bool = false
	var ping: int = 0
	var host_name: String = ""
	
	func _init(data: Dictionary = {}):
		if not data.is_empty():
			from_dict(data)
	
	func from_dict(data: Dictionary) -> void:
		name = data.get("name", "")
		ip = data.get("ip", "")
		port = data.get("port", 8080)
		current_players = data.get("current_players", 0)
		max_players = data.get("max_players", 4)
		is_private = data.get("is_private", false)
		ping = data.get("ping", 0)
		host_name = data.get("host", "")
	
	func to_dict() -> Dictionary:
		return {
			"name": name,
			"ip": ip,
			"port": port,
			"current_players": current_players,
			"max_players": max_players,
			"is_private": is_private,
			"ping": ping,
			"host": host_name
		}

# ==================== HELPERS ====================

static func get_mode_name(_mode: NetworkMode) -> String:
	return "ONLINE_WEBSOCKET"  # Único modo

static func get_connection_name(conn: ConnectionType) -> String:
	match conn:
		ConnectionType.NONE:
			return "NONE"
		ConnectionType.HOST:
			return "HOST"
		ConnectionType.CLIENT:
			return "CLIENT"
		_:
			return "UNKNOWN"
