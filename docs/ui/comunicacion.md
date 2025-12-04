# Sistema de Comunicación

Sistema completo de comunicación entre jugadores incluyendo rueda de mensajes, pings en el mapa, chat persistente, indicadores de escritura y emotes.

## Arquitectura

```
CommunicationManager (centralizador)
├── CommunicationWheel (menú radial)
├── PingSystem (marcas en mapa)
├── ChatLog (historial de chat)
├── TypingIndicator (indicador escritura)
├── EmoteSystem (expresiones)
├── QuickResponse (respuestas rápidas)
├── ContextualMessages (mensajes contextuales)
└── OverheadMessageIndicator (mensajes flotantes)

Config:
└── CommunicationConfig (recurso centralizado)
```

## CommunicationConfig

**Ubicación:** `resources/communication_config.tres` / `scripts/resources/communication_config.gd`

Configuración centralizada de todo el sistema.

### Atributos

```gdscript
class_name CommunicationConfig
extends Resource

@export_group("Rueda de Comunicación")
@export var enable_communication_wheel: bool = true
@export var wheel_open_key: String = "space"
@export var wheel_radius: float = 150.0
@export var message_display_duration: float = 5.0

@export_group("Sistema de Pings")
@export var enable_ping_system: bool = true
@export var ping_input_mode: int = 1  # 1=Right Click, 2=Middle, 3=Alt+Click
@export var ping_max_distance: float = 500.0
@export var ping_duration: float = 3.0
@export var ping_color: Color = Color.YELLOW

@export_group("Chat Log")
@export var enable_chat_log: bool = true
@export var chat_max_messages: int = 50
@export var chat_fade_when_inactive: bool = true
@export var chat_inactive_opacity: float = 0.3
@export var chat_active_opacity: float = 0.9

@export_group("Emotes")
@export var enable_emotes: bool = true
@export var emote_display_duration: float = 2.0

@export_group("Mensajes Contextuales")
@export var enable_contextual_messages: bool = true
```

## CommunicationWheel

**Ubicación:** `scripts/ui/communication_wheel.gd`

Rueda radial de comunicación que se abre con tecla configurada.

### Atributos

```gdscript
const MESSAGES = {
    "common": [
        "¡Buen trabajo, equipo!",
        "¡Gracias!",
        "¡Cuidado!",
        "¡Sígueme!"
    ],
    "knight": [
        "Yo lo resuelvo",
        "¡Protejan al healer!",
        "¡Aguanten la línea!",
        "¡Vamos juntos!"
    ],
    "archer": [
        "¡Necesito un cafecito!",
        "¡Cubriendo desde atrás!",
        "¡Enemigos a la vista!",
        "¡Despejando la zona!"
    ],
    "cleric": [
        "¡Enviando un café cargado!",
        "¡Me quedé sin café!",
        "¡Necesito cobertura!",
        "¡Mantenganse cerca!"
    ]
}

var is_open: bool = false
var character_type: String = "common"
var available_messages: Array[String] = []
var wheel_radius: float = 150.0
```

### Métodos

#### `toggle_wheel() -> void`

Abre/cierra la rueda.

```gdscript
func toggle_wheel() -> void:
    if is_open:
        close_wheel()
    else:
        open_wheel()

func open_wheel() -> void:
    is_open = true
    visible = true
    
    # Cargar mensajes del personaje actual
    if character_type in MESSAGES:
        available_messages = MESSAGES[character_type]
    else:
        available_messages = MESSAGES["common"]
    
    # Animar entrada
    var tween = create_tween()
    tween.tween_property(self, "modulate:a", 1.0, 0.2)

func close_wheel() -> void:
    is_open = false
    
    # Animar salida
    var tween = create_tween()
    tween.tween_property(self, "modulate:a", 0.0, 0.2)
    await tween.finished
    visible = false
```

#### `send_message(message: String) -> void`

Envía mensaje seleccionado a todos.

```gdscript
func send_message(message: String) -> void:
    if not message:
        return
    
    # Emitir señal local
    message_sent.emit(message, name)
    
    # Sincronizar con otros (RPC)
    if multiplayer.has_multiplayer_peer():
        broadcast_message.rpc_unreliable(name, message)
    
    close_wheel()
```

## PingSystem

**Ubicación:** `scripts/ui/communication/ping_system.gd`

Sistema de pings en el mapa para marcar ubicaciones.

### Métodos

#### `_input(event: InputEvent) -> void`

Detecta input para crear ping.

```gdscript
func _input(event: InputEvent) -> void:
    if not config or not config.enable_ping_system:
        return
    
    var should_ping = false
    
    if event is InputEventMouseButton:
        match config.ping_input_mode:
            1:  # Right Click
                should_ping = event.button_index == MOUSE_BUTTON_RIGHT and event.pressed
            2:  # Middle Click
                should_ping = event.button_index == MOUSE_BUTTON_MIDDLE and event.pressed
            3:  # Alt+Click
                should_ping = event.button_index == MOUSE_BUTTON_LEFT and event.pressed and Input.is_key_pressed(KEY_ALT)
    
    if should_ping:
        var mouse_pos = get_viewport().get_mouse_position()
        create_ping(mouse_pos)
```

#### `create_ping(world_position: Vector2) -> void`

Crea ping en posición.

```gdscript
func create_ping(world_position: Vector2) -> void:
    var player = _get_local_player()
    if not player:
        return
    
    # Verificar distancia máxima
    var distance = player.global_position.distance_to(world_position)
    if distance > config.ping_max_distance:
        print("Ping too far!")
        return
    
    # Crear localmente
    _spawn_ping_marker(world_position)
    
    # Sincronizar con otros
    if multiplayer.has_multiplayer_peer():
        sync_ping.rpc("any_peer", world_position, player.name)
    
    ping_created.emit(world_position, player.name)
```

## ChatLog

**Ubicación:** `scripts/ui/communication/chat_log.gd`

Sistema de chat persistente en esquina.

### Atributos

```gdscript
var messages: Array[Dictionary] = []  # {sender, message, type, timestamp}
var is_active: bool = false
var inactivity_timer: float = 0.0
```

### Métodos

#### `add_message(sender_name: String, message: String, character_type: String) -> void`

Agrega mensaje al chat.

```gdscript
func add_message(sender_name: String, message: String, character_type: String) -> void:
    if not config.enable_chat_log:
        return
    
    messages.append({
        "sender": sender_name,
        "message": message,
        "type": character_type,
        "timestamp": Time.get_ticks_msec()
    })
    
    # Limitar cantidad de mensajes
    if messages.size() > config.chat_max_messages:
        messages.pop_front()
    
    # Crear label visual
    _create_message_label(sender_name, message, character_type)
    
    # Scroll al final
    scroll_container.scroll_vertical = scroll_container.get_v_scroll_bar().max_value
    
    # Activar fade timer
    is_active = true
    inactivity_timer = 0.0
```

#### `_process(delta: float) -> void`

Maneja fade del chat cuando está inactivo.

```gdscript
func _process(delta: float) -> void:
    if config.chat_fade_when_inactive:
        inactivity_timer += delta
        
        if is_active and inactivity_timer > config.chat_fade_duration:
            # Desvanecer
            var tween = create_tween()
            tween.tween_property(self, "modulate:a", config.chat_inactive_opacity, 1.0)
            is_active = false
        
        # Reactivar si hay input
        if Input.is_action_pressed("ui_chat"):
            var tween = create_tween()
            tween.tween_property(self, "modulate:a", config.chat_active_opacity, 0.3)
            is_active = true
            inactivity_timer = 0.0
```

## TypingIndicator

**Ubicación:** `scripts/ui/communication/typing_indicator.gd`

Muestra indicador de que alguien está escribiendo.

```gdscript
class_name TypingIndicator
extends Label

func _ready() -> void:
    text = "Escribiendo"
    
    # Animar puntos suspensivos
    var tween = create_tween()
    tween.set_loops()
    
    tween.tween_callback(func(): text = "Escribiendo")
    tween.tween_interval(0.3)
    tween.tween_callback(func(): text = "Escribiendo.")
    tween.tween_interval(0.3)
    tween.tween_callback(func(): text = "Escribiendo..")
    tween.tween_interval(0.3)
    tween.tween_callback(func(): text = "Escribiendo...")
    tween.tween_interval(0.3)
```

## EmoteSystem

**Ubicación:** `scripts/ui/communication/emote_system.gd`

Sistema de emotes/expresiones.

### Emotes Disponibles

```gdscript
const EMOTES = {
    "joy": "😊",
    "angry": "😠",
    "confused": "😕",
    "party": "🎉",
    "love": "❤️",
    "thinking": "🤔"
}
```

## QuickResponse

**Ubicación:** `scripts/ui/communication/quick_response.gd`

Respuestas rápidas predefinidas.

```gdscript
const QUICK_RESPONSES = [
    "¡Afirmativo!",
    "¡Negativo!",
    "Entendido",
    "¡Jajaja!",
    "¡Wow!"
]
```

## ContextualMessages

**Ubicación:** `scripts/ui/communication/contextual_messages.gd`

Mensajes automáticos según contexto del juego.

```gdscript
func emit_contextual_message(context: String) -> void:
    match context:
        "player_killed":
            broadcast_message("Player defeated!")
        "boss_spawned":
            broadcast_message("¡Jefe detectado!")
        "low_health":
            broadcast_message("¡Necesito ayuda!")
        "healing_applied":
            broadcast_message("¡Curación aplicada!")
```

## OverheadMessageIndicator

**Ubicación:** `scripts/ui/communication/overhead_message_indicator.gd`

Muestra mensajes flotantes sobre la cabeza del personaje.

```gdscript
func _ready() -> void:
    # Label flotante
    var label = Label.new()
    label.text = message
    label.add_theme_font_size_override("font_sizes/font_size", 14)
    add_child(label)
    
    # Animar flotación
    var tween = create_tween()
    tween.set_parallel(true)
    tween.tween_property(label, "position:y", -50, duration)
    tween.tween_property(label, "modulate:a", 0.0, duration)
    
    await tween.finished
    queue_free()
```

## Integración RPC

```gdscript
@rpc("unreliable")
func broadcast_message(sender: String, message: String) -> void:
    # Todos reciben el mensaje
    chat_log.add_message(sender, message, "broadcast")
    overhead_indicator.show_message(sender, message)
```

## Flujo de Comunicación

```
Player A escribe mensaje
├─ CommunicationWheel.open()
├─ Selecciona opción
├─ send_message()
│  ├─ message_sent.emit()
│  ├─ broadcast_message.rpc()
│  └─ close_wheel()
│
Player B recibe RPC
├─ broadcast_message() se ejecuta
├─ ChatLog.add_message()
├─ OverheadIndicator.show()
└─ MessageDisplay actualiza
```

## Configuración por Personaje

| Clase | Mensajes Especiales |
|-------|-------------------|
| Knight | "¡Aguanten la línea!", "Yo lo resuelvo" |
| Archer | "¡Cubriendo desde atrás!", "¡Enemigos a la vista!" |
| Cleric | "¡Enviando un café!", "¡Me quedé sin café!" |

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/ui/communication_wheel.gd` | Rueda radial |
| `scripts/ui/communication/ping_system.gd` | Sistema de pings |
| `scripts/ui/communication/chat_log.gd` | Chat persistente |
| `scripts/ui/communication/typing_indicator.gd` | Indicador escritura |
| `scripts/ui/communication/emote_system.gd` | Emotes/expresiones |
| `scripts/ui/communication/quick_response.gd` | Respuestas rápidas |
| `scripts/ui/communication/overhead_message_indicator.gd` | Mensajes flotantes |
| `resources/communication_config.tres` | Configuración |

## Próximas Mejoras

- Voice chat integration
- Emojis customizados por servidor
- Sistema de notificaciones
- Historial de chat persistente
