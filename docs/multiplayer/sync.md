# Sincronización de Red

Sistema de sincronización de estado entre clientes en arquitectura multiplayer, usando RPCs no confiables para optimizar ancho de banda y latencia.

## Arquitectura de Sincronización

```
Peer A (Local)                      Peer B (Remote)
├─ PlayerCharacter                  ├─ PlayerCharacter (ghost)
│  ├─ position                      │  ├─ position (interpolada)
│  ├─ velocity                      │  ├─ velocity (predicho)
│  ├─ animation_state               │  └─ animation_state (remoto)
│  └─ _sync_state() → RPC           │
│                                   ├─ Recibir RPC
│                                   ├─ Interpolar posición
│                                   └─ Aplicar estado
```

## Protocolo RPC

**Método Principal:** `_sync_state()`

```gdscript
# En PlayerCharacter
@rpc("unreliable")
func _sync_state(
    sync_position: Vector2,
    sync_velocity: Vector2,
    sync_animation: String,
    sync_health: int
) -> void:
    # Actualizar estado remoto
    if not is_multiplayer_authority():
        # Interpolación suave
        var tween = create_tween()
        tween.set_trans(Tween.TRANS_LINEAR)
        tween.tween_property(self, "position", sync_position, 0.1)
        
        velocity = sync_velocity
        current_animation = sync_animation
        current_hp = sync_health
```

## Envío de Sincronización

### Intervalo de Sincronización

```gdscript
# En PlayerCharacter
var sync_timer: float = 0.0
var SYNC_INTERVAL: float = 0.1  # 100ms (10 veces por segundo)

func _process(delta: float) -> void:
    sync_timer += delta
    
    if sync_timer >= SYNC_INTERVAL and is_multiplayer_authority():
        _send_sync_state()
        sync_timer = 0.0

func _send_sync_state() -> void:
    # Enviar estado a todos
    _sync_state.rpc_unreliable(
        position,
        velocity,
        current_animation,
        current_hp
    )
```

## Interpolación

```gdscript
class RemoteCharacterState:
    var target_position: Vector2
    var current_position: Vector2
    var interpolation_time: float = 0.0
    var interpolation_duration: float = 0.1
    
    func interpolate(delta: float) -> Vector2:
        interpolation_time += delta
        var progress = min(1.0, interpolation_time / interpolation_duration)
        
        # Easing suave
        progress = ease(progress, -1.5)  # EASE_OUT
        
        return current_position.lerp(target_position, progress)
```

### Predicción de Movimiento

```gdscript
func predict_next_position(current_pos: Vector2, velocity: Vector2, time_delta: float) -> Vector2:
    # Predecir donde estará el personaje en el siguiente sync
    return current_pos + velocity * time_delta
```

## Compresión de Datos

Para optimizar, comprimir datos antes de enviar:

```gdscript
# Transmitir posición como ints (píxeles) en lugar de floats
func _encode_position(pos: Vector2) -> Vector2i:
    return Vector2i(int(pos.x), int(pos.y))

func _decode_position(pos: Vector2i) -> Vector2:
    return Vector2(float(pos.x), float(pos.y))

# RPC optimizado
@rpc("unreliable")
func _sync_state_compact(
    pos: Vector2i,
    vel: Vector2i,
    anim_state_id: int,
    health: int
) -> void:
    var actual_pos = _decode_position(pos)
    var actual_vel = _decode_position(vel) * 0.1  # Escala
    # ...
```

## Estados Críticos

Ciertos estados deben sincronizarse CONFIABLEMENTE (daño, muerte, buff):

```gdscript
@rpc("reliable")
func take_damage_sync(amount: int, direction: Vector2) -> void:
    # Garantizar que todos reciben daño crítico
    apply_damage(amount, direction)

@rpc("reliable")
func apply_buff_sync(buff_type: String, duration: float) -> void:
    apply_buff(buff_type, duration)

@rpc("reliable")
func death_sync() -> void:
    die()
```

## Caché Local

Mantener estado local para evitar desincronización:

```gdscript
class_name LocalCharacterCache:
    var last_sync_position: Vector2
    var last_sync_velocity: Vector2
    var last_sync_animation: String
    var last_sync_health: int
    
    func update(character: Character) -> bool:
        # Detectar cambios
        var changed = false
        
        if character.position != last_sync_position:
            last_sync_position = character.position
            changed = true
        
        if character.velocity != last_sync_velocity:
            last_sync_velocity = character.velocity
            changed = true
        
        if character.current_animation != last_sync_animation:
            last_sync_animation = character.current_animation
            changed = true
        
        if character.current_hp != last_sync_health:
            last_sync_health = character.current_hp
            changed = true
        
        return changed
    
    func should_sync() -> bool:
        return last_sync_position.distance_to(Vector2.ZERO) > 2.0 or changed
```

## Priorización de Eventos

```gdscript
# Alta prioridad: sincronizar inmediatamente
const HIGH_PRIORITY_EVENTS = [
    "take_damage",
    "death",
    "ability_activate"
]

# Media prioridad: cada 2-3 frames
const MEDIUM_PRIORITY_EVENTS = [
    "position",
    "animation_change"
]

# Baja prioridad: cada 5+ frames
const LOW_PRIORITY_EVENTS = [
    "micro_position_update"
]
```

## Manejo de Latencia

```gdscript
# Compensar latencia estimada
var estimated_latency: float = 0.05  # 50ms

func apply_latency_compensation() -> void:
    # Interpolar más allá de lo que ya se envió
    var predicted_distance = velocity * estimated_latency
    display_position = position + predicted_distance
```

## Rollback Local

Si se recibe actualización de servidor, aplicar corrección suave:

```gdscript
func reconciliate(server_position: Vector2, server_velocity: Vector2) -> void:
    # Diferencia máxima permitida
    var max_delta = 5.0  # píxeles
    var delta = server_position.distance_to(position)
    
    if delta > max_delta:
        # Corrección inmediata (desincronización crítica)
        position = server_position
    else:
        # Interpolación suave hacia estado servidor
        var tween = create_tween()
        tween.set_trans(Tween.TRANS_LINEAR)
        tween.tween_property(self, "position", server_position, 0.2)
```

## Flujo Completo de Sincronización

```
Frame 1:
├─ PlayerCharacter (Peer A) mueve a (100, 50)
├─ velocity = (5, 0)
├─ Esperar SYNC_INTERVAL...

Frame 10 (~0.1s):
├─ timer alcanzó SYNC_INTERVAL
├─ Llamar _sync_state.rpc_unreliable(...)
├─ Mensaje enviado en red

Peer B recibe RPC:
├─ _sync_state(100, 50, 5, 0, ...)
├─ target_position = (100, 50)
├─ Iniciar interpolación
├─ Cada frame: interpolate(delta) → suave movimiento

Frames 11-20:
├─ Mostrar interpolación suave hacia (100, 50)
├─ Si otro RPC llega, ajustar target
└─ Si no llega nada, extrapolar con velocity
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/multiplayer/player_character.gd` | RPCs de sync |
| `scripts/core/character_base.gd` | Sincronización base |
| `scripts/multiplayer/multiplayer_manager.gd` | Coordinación |

## Latencia de Red Típica

| Red | Latencia | Efecto |
|-----|----------|--------|
| LAN (Ethernet) | 5-10ms | Imperceptible |
| LAN (WiFi) | 10-30ms | Muy suave |
| Internet Local | 30-50ms | Aceptable |
| Internet Regional | 50-100ms | Notorio pero jugable |
| Internet Global | 100-200ms | Desafiante |

## Próximas Mejoras

- Delta compression (solo cambios)
- Snapshot replay para debugging
- Jitter buffer para estabilidad
- Adaptive sync interval basado en latencia
