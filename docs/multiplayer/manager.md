# Multiplayer

Este documento describe el sistema de multiplayer, incluyendo sincronización de red, lobby, LAN y composición de equipos.

## Arquitectura General

```
MultiplayerManager
├── Gestión de conexiones y peers
├── Spawn de jugadores remotos
└── Manejo de desconexiones

PlayerCharacter._sync_state()
├── Sincronización de posición
├── Sincronización de velocidad
├── Sincronización de animaciones
└── RPC a otros jugadores

CharacterSpawner
├── Instancia personajes locales y remotos
├── Maneja autoridad
└── Tracking de personajes

AIPartyManager
└── Gestión de composición IA
```

## MultiplayerManager

**Ubicación:** `scripts/multiplayer/multiplayer_manager.gd`

Coordina conexiones, spawn de jugadores remotos y desconexiones.

### Responsabilidades

- Detectar nuevos peers conectados
- Spawnear personaje del nuevo jugador
- Notificar sobre jugadores existentes
- Manejar desconexiones

### Atributos Principales

```gdscript
@export var spawn_points: Array[Vector2] = [
    Vector2(200, 300),
    Vector2(800, 300),
    Vector2(200, 500),
    Vector2(800, 500)
]

@export var random_spawn_range: Vector2 = Vector2(100, 100)
var next_spawn_index: int = 0
```

### Callbacks de Red

#### `_on_peer_connected(id: int) -> void`

Se ejecuta cuando un nuevo peer se conecta (solo en servidor):

```gdscript
1. Esperar 0.3s para estabilización
2. Obtener posición de spawn
3. Usar CharacterSpawner.spawn_remote_player()
4. Notificar al cliente sobre jugadores existentes
```

#### `_on_peer_disconnected(id: int) -> void`

Se ejecuta cuando un peer se desconecta:

```gdscript
1. Remover personaje desconectado
2. Limpiar referencias
```

## Sincronización de Estado

**Ubicación:** `scripts/characters/player_character.gd` - `_sync_state()`

Sincroniza el estado del personaje con otros jugadores mediante RPC.

### Variables Sincronizadas

```gdscript
var last_synced_position: Vector2 = Vector2.ZERO
var last_synced_velocity: Vector2 = Vector2.ZERO
var last_synced_animation: String = ""
var last_synced_flip: bool = false
var last_sync_time: float = 0.0
```

### Flujo de Sincronización

```
_sync_state(delta)
├─ Si posición cambió significativamente:
│  └─ sync_character.rpc_unreliable() → broadcast a otros
├─ Si velocidad cambió:
│  └─ Incluir en RPC
├─ Si animación cambió:
│  └─ Incluir en RPC
└─ Actualizar last_synced_*

Al recibir sync remoto:
├─ Interpolar posición: lerp(current, new_pos, 0.3)
├─ Usar velocidad para suavidad
└─ Aplicar flip y animación
```

### RPC Sincronización

```gdscript
@rpc("unreliable")
func sync_character(pos: Vector2, vel: Vector2, anim: String, flip: bool) -> void:
    last_synced_position = pos
    last_synced_velocity = vel
    last_synced_animation = anim
    last_synced_flip = flip
```

## Control Local vs Remoto

### Determinación de Control

En `PlayerCharacter._setup_control()`:

```gdscript
func _setup_control() -> void:
    if not multiplayer.has_multiplayer_peer():
        # Single player: jugador local o IA
        is_local_player = not is_ai_controlled
        return
    
    # Multiplayer: verificar ownership
    var my_id = multiplayer.get_unique_id()
    var node_name_as_int = name.to_int() if name.is_valid_int() else -1
    
    is_local_player = (node_name_as_int == my_id) and not is_ai_controlled
    
    if is_local_player:
        set_multiplayer_authority(my_id)
    
    if not is_local_player and not is_ai_controlled:
        set_process_input(false)  # No input para remotos
```

### Procesamiento por Tipo

```
Local Player:
├─ get_input() → procesar usuario
├─ _sync_state() → enviar a otros
└─ move_and_slide() → movimiento

Remote Player:
├─ Recibir sync periódicamente
└─ Interpolar visualmente

IA Player:
├─ get_input() → desde AIController
└─ move_and_slide() → movimiento
```

## CharacterSpawner

**Ubicación:** `scripts/character_spawner.gd`

Gestor centralizado de spawn de personajes (local y remoto).

### Métodos Principales

```gdscript
func spawn_player_character(
    character_type: PlayerManager.CharacterType,
    spawn_position: Vector2,
    is_ai: bool = false
) -> Character

func spawn_remote_player(
    character_type: PlayerManager.CharacterType,
    spawn_position: Vector2,
    peer_id: int
) -> Character

func spawn_ai_party(
    ai_composition: Dictionary
) -> Array[Character]
```

### Flujo de Spawn

```
1. Instancia escena del personaje
2. Setea posición
3. Setea nombre (peer_id para remotos)
4. Configura autoridad multiplayer
5. add_child(character)
6. Inicializa:
   ├─ setup_collision()
   ├─ AIController.initialize() si IA
   └─ Otros setup específicos
7. Marca como "fully initialized"
8. Emite signal: character_fully_initialized
```

## AIPartyManager

**Ubicación:** `scripts/ai/ai_party_manager.gd`

Gestiona la composición del equipo IA (cuántos Knights, Archers, Clerics).

### Composición del Equipo

```gdscript
var ai_composition: Dictionary = {
    "knight": 0,
    "archer": 0,
    "cleric": 0
}
```

### Límites

```gdscript
@export var max_ai_characters_solo: int = 2
@export var max_total_characters_multiplayer: int = 4
```

### Métodos

```gdscript
func add_ai_character(character_type: PlayerManager.CharacterType) -> bool
func remove_ai_character(character_type: PlayerManager.CharacterType) -> bool
func can_add_ai_character() -> bool
func get_total_ai_count() -> int
func get_composition() -> Dictionary
func get_party_stats() -> Dictionary
```

## Color Distintivo Multijugador

Cada jugador remoto obtiene un color único:

```gdscript
func _apply_player_color() -> void:
    var hue = randf()
    player_color = Color.from_hsv(hue, 0.7, 1.0)
    
    if animated_sprite:
        animated_sprite.modulate = player_color
```

## Flujo Completo: Conectar y Jugar

```
1. Jugador A selecciona caracteres (ej: Knight + 2 IA Archer)
2. Jugador A crea sesión (servidor)
3. MainLoop._spawn_server_characters():
   ├─ Spawn jugador A
   └─ Spawn 2 IA Archer

4. Jugador B se une
5. MultiplayerManager._on_peer_connected(peer_B):
   └─ Spawn personaje de B

6. Durante juego:
   ├─ Jugador A se mueve → _sync_state()
   ├─ Envía RPC a Jugador B
   ├─ Jugador B recibe e interpola
   └─ Repeat cada sync_interval

7. Jugador B se desconecta
8. MultiplayerManager._on_peer_disconnected():
   └─ Remover personaje de B
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/multiplayer/multiplayer_manager.gd` | Gestor de conexiones |
| `scripts/multiplayer/player_manager.gd` | Información del jugador |
| `scripts/character_spawner.gd` | Spawn centralizado |
| `scripts/ai/ai_party_manager.gd` | Composición del equipo IA |
| `scripts/characters/player_character.gd` | _sync_state() RPC |

## Configuración de Multiplayer

### Single Player

```
- Jugador local (input)
- Hasta 2 IA (AIController)
- Sin sincronización de red
```

### Multiplayer Local (LAN)

```
- Hasta 4 jugadores en red
- Cada uno puede agregar IA (limitado)
- Sincronización RPC unreliable
- Mismo seed de nivel para consistencia
```

## Próximos Pasos

- Documentar UI y HUD en `ui/`
- Documentar efectos visuales en `efectos/`
