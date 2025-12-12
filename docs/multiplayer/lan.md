# Redes Locales (LAN)

Sistema de descubrimiento de peers, conexión local sin servidor central y administración de sesiones multiplayer en red de área local.

## Arquitectura LAN

```
Peer Discovery
├── Broadcasting (UDP)
├── Peer Detection
└── Connection Handshake

Session Management
├── Host Selection
├── Player Registration
└── Level Sync

Network Transport
├── TCP/IP (Godot Multiplayer)
├── Direct P2P
└── Fallback
```

## Descubrimiento de Peers (Peer Discovery)

### UDP Broadcasting

```gdscript
class_name LANDiscovery
extends Node

const BROADCAST_PORT: int = 27015
const BROADCAST_MESSAGE: String = "ARTHEMIS_GAME_DISCOVERY"

var udp_server: PacketPeerUDP
var discovered_peers: Dictionary = {}  # peer_id → {ip, port, name}

func _ready() -> void:
    udp_server = PacketPeerUDP.new()
    udp_server.set_broadcast_enabled(true)
    udp_server.bind(BROADCAST_PORT)

func broadcast_presence(player_name: String, game_port: int) -> void:
    var message = "%s|%s|%d" % [BROADCAST_MESSAGE, player_name, game_port]
    udp_server.set_dest_address("255.255.255.255", BROADCAST_PORT)
    udp_server.put_packet(message.to_utf8_buffer())

func _process(delta: float) -> void:
    # Escuchar broadcasts de otros
    while udp_server.is_port_listening():
        if udp_server.is_port_listening():
            var packet = udp_server.get_packet().get_string_from_utf8()
            
            if packet.begins_with(BROADCAST_MESSAGE):
                _handle_peer_broadcast(packet)
```

### Análisis de Broadcast

```gdscript
func _handle_peer_broadcast(packet: String) -> void:
    var parts = packet.split("|")
    if parts.size() != 3:
        return
    
    var player_name = parts[1]
    var game_port = int(parts[2])
    var peer_ip = udp_server.get_packet_peer()
    
    # Ignorar broadcast del propio jugador
    if game_port == MultiplayerManager.local_game_port:
        return
    
    var peer_id = "%s:%d" % [peer_ip, game_port]
    
    if not discovered_peers.has(peer_id):
        discovered_peers[peer_id] = {
            "ip": peer_ip,
            "port": game_port,
            "name": player_name,
            "ping": -1
        }
        
        peer_discovered.emit(peer_id, discovered_peers[peer_id])
```

## Conexión Manual

### Join by IP

```gdscript
func connect_to_peer(peer_ip: String, peer_port: int) -> Error:
    var error = multiplayer.connect_peer(
        ENetConnection.new(),
        peer_ip,
        peer_port
    )
    
    if error == OK:
        return OK
    else:
        printerr("Error conectando a %s:%d - %s" % [peer_ip, peer_port, error_string(error)])
        return error
```

### Join by Discovery

```gdscript
func join_discovered_game(peer_id: String) -> Error:
    if not discovered_peers.has(peer_id):
        return ERR_DOES_NOT_EXIST
    
    var peer = discovered_peers[peer_id]
    return connect_to_peer(peer["ip"], peer["port"])
```

## Anfitrión Local (Host)

### Creación de Sesión

```gdscript
class_name LANHost:
    extends Node
    
    var game_port: int = 27016
    var player_name: String
    var max_players: int = 4
    var current_players: Array[String] = []
    
    func create_game() -> Error:
        # Configurar servidor local
        var peer = ENetMultiplayerPeer.new()
        var error = peer.create_server(game_port, max_players)
        
        if error != OK:
            return error
        
        multiplayer.set_multiplayer_peer(peer)
        
        # Comenzar broadcast
        LANDiscovery.broadcast_presence(player_name, game_port)
        
        return OK
    
    func _on_peer_connected(peer_id: int) -> void:
        # Nuevo jugador conectado
        var player_name = "Player_%d" % peer_id
        current_players.append(player_name)
        
        player_joined.emit(peer_id, player_name)
        
        # Sincronizar estado del juego
        _sync_game_state.rpc_id(peer_id)
    
    @rpc("reliable")
    func _sync_game_state() -> void:
        # Enviar config de nivel, personajes, etc.
        pass
```

## Cliente Local (Client)

### Unirse a Juego Existente

```gdscript
class_name LANClient:
    extends Node
    
    var host_ip: String
    var host_port: int
    var player_name: String
    
    func join_game(ip: String, port: int) -> Error:
        var peer = ENetMultiplayerPeer.new()
        var error = peer.create_client(ip, port)
        
        if error != OK:
            return error
        
        multiplayer.set_multiplayer_peer(peer)
        
        # Esperar respuesta del host
        await get_tree().process_frame
        
        # Registrar con host
        register_player.rpc_id(1, player_name)
        
        return OK
    
    @rpc("reliable")
    func register_player(name: String) -> void:
        # Host recibe registro
        pass
```

## Sincronización de Sesión

```gdscript
class LANSessionSync:
    # Estructura de sesión
    class SessionData:
        var host_id: int
        var players: Array[String]
        var current_level: String
        var game_mode: String
        var difficulty: int
        var started: bool
    
    var current_session: SessionData
    
    func share_session_state() -> void:
        # Host envía estado a todos
        sync_session.rpc(current_session)
    
    @rpc("reliable")
    func sync_session(session_data: SessionData) -> void:
        current_session = session_data
        session_synchronized.emit()
```

## Manejo de Desconexión

```gdscript
func _on_peer_disconnected(peer_id: int) -> void:
    print("Peer %d desconectado" % peer_id)
    
    # Si es host, otros clients deben encontrar nuevo host
    if peer_id == 1:  # Server es siempre 1
        if multiplayer.is_server():
            # Este client se convierte en nuevo host
            _become_new_host()
        else:
            # Esperar nuevo host
            await get_tree().create_timer(1.0).timeout
            await_new_host.emit()

func _become_new_host() -> void:
    # Promover cliente a host
    var new_peer = ENetMultiplayerPeer.new()
    new_peer.create_server(game_port, max_players)
    multiplayer.set_multiplayer_peer(new_peer)
    
    # Notificar a otros
    announce_new_host.emit(multiplayer.get_unique_id())
```

## Protocolo de Latencia

Medir ping LAN:

```gdscript
func _send_ping(peer_id: int) -> void:
    var timestamp = Time.get_ticks_msec()
    request_pong.rpc_id(peer_id, timestamp)

@rpc("unreliable")
func request_pong(timestamp: int) -> void:
    # Responder inmediatamente
    send_pong.rpc(timestamp)

@rpc("unreliable")
func send_pong(timestamp: int) -> void:
    var latency = Time.get_ticks_msec() - timestamp
    peer_latencies[get_multiplayer().get_remote_sender_id()] = latency
```

## Resolución de Conflictos

Si dos peers crean servidor simultáneamente:

```gdscript
func resolve_host_conflict(other_peer_id: int) -> void:
    # El peer con ID menor se convierte en host
    if multiplayer.get_unique_id() < other_peer_id:
        _become_new_host()
    else:
        # Desconectarse y unirse a otro
        var peer = ENetMultiplayerPeer.new()
        peer.create_client(get_peer_ip(other_peer_id), game_port)
        multiplayer.set_multiplayer_peer(peer)
```

## Configuración de Red

```
LAN Requirements:
├── Puerto (default 27016)
├── UDP habilitado (27015 para discovery)
├── Firewall configurado (permitir aplicación)
└── Todos en misma subred
```

## Diagrama de Flujo

```
User A (crea):               User B (busca):
├─ Create Game              ├─ Broadcast Listen
├─ Start Broadcast          ├─ Detecta User A
├─ Aguardar conexión        ├─ Selecciona User A
└─ Accept User B    ←─────→ └─ Conecta
                            └─ Registra en sesión
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/multiplayer/lan_discovery.gd` | Descubrimiento de peers |
| `scripts/multiplayer/lan_host.gd` | Anfitrión local |
| `scripts/multiplayer/lan_client.gd` | Cliente local |
| `scripts/multiplayer/multiplayer_manager.gd` | Coordinación |

## Próximas Mejoras

- IPv6 support
- Universal Plug and Play (UPnP)
- Relay server fallback
- NAT traversal
