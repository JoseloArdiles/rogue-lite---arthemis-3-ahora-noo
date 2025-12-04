# FSM - Máquinas de Estados Finitas

Este documento describe el sistema de máquinas de estados finitas utilizado para controlar el comportamiento de personajes y enemigos. El proyecto implementa un FSM basado en **estado identificado por índice** con métodos virtuales para subclases.

## Arquitectura General

```
FiniteStateMachine (FSM.gd)
├── Estados registrados por nombre (Dictionary)
├── Estado actual (int)
├── Métodos virtuales para lógica de estado y transiciones
└── Sobrescrito por subclases específicas
    ├── Character FSM (finite_state_machine.gd)
    └── Enemy FSM (custom por cada enemigo)
```

## Clase Base: FiniteStateMachine

**Ubicación:** `scripts/FSM.gd`

La clase base proporciona la infraestructura mínima para máquinas de estados:

### Estructura de Datos

```gdscript
var states: Dictionary = {}      # {"Idle": 0, "Move": 1, "Attack": 2, ...}
var previous_state: int = -1     # ID del estado anterior
var state: int = -1              # ID del estado actual
```

### Métodos Principales

**`_add_state(new_state: String) -> void`**
- Registra un nuevo estado con su nombre
- Asigna índice automático (0, 1, 2, ...)
- Se llama en `_ready()` de subclases

```gdscript
func _add_state(new_state: String) -> void:
    states[new_state] = states.size()

# Ejemplo de uso:
_add_state("Idle")    # states["Idle"] = 0
_add_state("Move")    # states["Move"] = 1
_add_state("Attack")  # states["Attack"] = 2
```

**`set_state(new_state: int) -> void`**
- Cambia de estado
- Llama `_exit_state(old)` → `_enter_state(old, new)`
- Es el punto central de transición

```gdscript
func set_state(new_state: int) -> void:
    _exit_state(state)          # Exit del estado anterior
    previous_state = state
    state = new_state
    _enter_state(previous_state, state)  # Enter del nuevo
```

**`_physics_process(delta: float) -> void`**
- Loop principal ejecutado cada frame
- Si hay estado válido (`state != -1`):
  1. Ejecuta `_state_logic(delta)`
  2. Verifica si hay transición con `_get_transition()`
  3. Si hay transición, cambia con `set_state()`

```gdscript
func _physics_process(delta: float) -> void:
    if state != -1:
        _state_logic(delta)
        var transition: int = _get_transition()
        if transition != -1:
            set_state(transition)
```

### Métodos Virtuales (Override en Subclases)

**`_state_logic(delta: float) -> void`**
- Ejecutado cada frame si hay estado activo
- Implementar lógica específica del estado actual
- Verificar transiciones

```gdscript
func _state_logic(_delta: float) -> void:
    # Override en subclases para lógica de estado
    match state:
        states.Idle:
            # Lógica de Idle
            pass
        states.Move:
            # Lógica de Move
            pass
```

**`_get_transition() -> int`**
- Debe retornar el índice del nuevo estado si hay transición
- Retorna `-1` si no hay transición
- Evaluada cada frame DESPUÉS de `_state_logic()`

```gdscript
func _get_transition() -> int:
    # Override en subclases
    match state:
        states.Idle:
            if player.velocity.length() > 10:
                return states.Move
        states.Move:
            if player.velocity.length() < 10:
                return states.Idle
    return -1
```

**`_enter_state(previous_state: int, new_state: int) -> void`**
- Llamado cuando se entra a un nuevo estado
- Inicializar variables, reproducir animaciones, etc.

```gdscript
func _enter_state(_previous: int, _new: int) -> void:
    # Override en subclases
    match _new:
        states.Idle:
            animation_player.play("Idle")
        states.Move:
            animation_player.play("Move")
        states.Attack:
            animation_player.play("Attack")
```

**`_exit_state(state_exited: int) -> void`**
- Llamado cuando se sale de un estado
- Cleanup, parar timers, etc.

```gdscript
func _exit_state(_state: int) -> void:
    # Override si necesario
    pass
```

## Implementación Concreta: Character FSM

**Ubicación:** `scripts/finite_state_machine.gd`

Subclase que implementa el FSM para personajes jugables.

### Definición de Estados

```gdscript
func _init() -> void:
    _add_state("Idle")    # ID: 0
    _add_state("Move")    # ID: 1
    _add_state("hurt")    # ID: 2
    _add_state("dead")    # ID: 3
```

### Lógica de Estados

```gdscript
func _state_logic(_delta: float) -> void:
    if state == states.Idle or state == states.Move:
        parent.get_input()  # Procesar entrada del jugador
        parent.move()       # Aplicar movimiento
    # En otros estados (hurt, dead) no hacemos nada
```

### Transiciones

```gdscript
func _get_transition() -> int:
    match state:
        states.Idle:
            if parent.velocity.length() > 10:
                return states.Move
        
        states.Move:
            if parent.velocity.length() < 10:
                return states.Idle
        
        states.hurt:
            # Esperamos a que termine la animación
            if not animation_player.is_playing():
                return states.Idle
    
    return -1  # Sin transición
```

### Animaciones

```gdscript
func _enter_state(_previous_state: int, _new_state: int) -> void:
    match _new_state:
        states.Idle:
            animation_player.play("Idle")
        states.Move:
            animation_player.play("move")
        states.hurt:
            animation_player.play("hurt")
        states.dead:
            animation_player.play("dead")
```

## Flujo de Ejecución Completo

```
Frame N:
├─ _physics_process()
│  ├─ state_logic() si state != -1
│  │  └─ match state → ejecutar lógica específica
│  │     ├─ Idle: verificar input
│  │     └─ Move: mover y validar condición
│  └─ get_transition()
│     └─ match state → retornar nuevo estado si aplica
│        ├─ Si Idle y velocity > 10: retornar states.Move
│        ├─ Si Move y velocity < 10: retornar states.Idle
│        └─ Si hurt y animación termina: retornar states.Idle
│
├─ Si _get_transition() retorna -1:
│  └─ Sin cambio, repetir estado
│
└─ Si _get_transition() retorna N != -1:
   ├─ set_state(N)
   │  ├─ _exit_state(old)
   │  ├─ state = new
   │  └─ _enter_state(old, new)
   │     ├─ Si Move: play("move")
   │     ├─ Si Idle: play("Idle")
   │     └─ Etc.
   └─ Siguiente frame usa nuevo estado
```

## Patrones Comunes

### 1. Transición Disparada por Señal Externa

Para cambiar de estado desde fuera del FSM (p. ej., cuando recibes daño):

```gdscript
# En Character._on_damaged():
func _on_damaged():
    state_machine.set_state(state_machine.states.hurt)

# FSM detecta que animación "hurt" termina:
# y automáticamente vuelve a Idle
```

### 2. Estado con Duración Fija

```gdscript
func _state_logic(_delta: float) -> void:
    if state == states.StunImmune:
        invuln_timer += _delta
```

### 3. Estado con Subtransiciones

Para comportamientos complejos, puede haber "subestados":

```gdscript
# En lugar de un estado "Attack", podrías tener:
# - AttackWindup
# - AttackSwing
# - AttackRecovery
# Y transiciones entre ellos
```

### 4. Debugging: Ver Estado Actual

```gdscript
func _physics_process(delta: float) -> void:
    if state != -1:
        # Mapear índice a nombre para debug
        var state_name = ""
        for name in states:
            if states[name] == state:
                state_name = name
                break
        print("[FSM] Current state: ", state_name)
```

## Estados Típicos por Tipo de Personaje

### Personaje Jugable (Player)
- **Idle:** Esperando input
- **Move:** Moviéndose
- **Attack:** Atacando (transición temporal a este)
- **Hurt/Stagger:** Recibió daño, animación de daño
- **Dead:** Muerto
- **Downed:** (Sistema especial - puede no ser parte de FSM base)

### Enemigo Básico
- **Idle/Patrol:** Movimiento patrulla
- **Alerted:** Detectó al jugador
- **Chase:** Persigue al jugador
- **Attack:** Atacando
- **Flee/Retreat:** Huyendo
- **Dead:** Muerto

## Ventajas de este Diseño

✅ **Simple y eficiente:** Un índice (int) es muy rápido  
✅ **Extensible:** Subclases pueden sobrescribir métodos sin tocar la base  
✅ **Predecible:** Loop claro: logic → transition → enter  
✅ **Debuggeable:** Fácil ver estado actual e historial (previous_state)  

## Limitaciones y Mejoras Futuras

⚠️ **Sin composición jerárquica:** No hay subestados automáticos  
⚠️ **Sin callbacks de error:** Si nombre de estado no existe, falla silenciosa  
⚠️ **Sin historial de transiciones:** Solo previous_state

**Mejoras propuestas:**
- Agregar logging de transiciones (auditoría)
- Sistema de subestados para comportamientos complejos
- Validación de estados al registrar

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/FSM.gd` | Clase base FiniteStateMachine |
| `scripts/finite_state_machine.gd` | FSM para Player (Idle/Move/Hurt/Dead) |
| `scripts/enemies/*/fsm.gd` | FSM específico de cada tipo de enemigo |

## Ejemplo Completo: Crear un Nuevo FSM

```gdscript
extends FiniteStateMachine
class_name BarbBarianFSM

func _init() -> void:
    _add_state("Idle")
    _add_state("Move")
    _add_state("RageAttack")
    _add_state("Hurt")
    _add_state("Dead")

func _ready() -> void:
    set_state(states.Idle)

func _state_logic(delta: float) -> void:
    match state:
        states.Idle, states.Move:
            parent.get_input()
            parent.move()
        states.RageAttack:
            # Lógica especial de ataque furioso
            if not animation_player.is_playing():
                parent.velocity = Vector2.ZERO

func _get_transition() -> int:
    match state:
        states.Idle:
            if parent.velocity.length() > 10:
                return states.Move
            if Input.is_action_just_pressed("attack"):
                return states.RageAttack
        
        states.Move:
            if parent.velocity.length() < 10:
                return states.Idle
            if Input.is_action_just_pressed("attack"):
                return states.RageAttack
        
        states.RageAttack:
            if not animation_player.is_playing():
                return states.Idle
    
    return -1

func _enter_state(_previous: int, _new: int) -> void:
    match _new:
        states.Idle:
            animation_player.play("Idle")
        states.Move:
            animation_player.play("Move")
        states.RageAttack:
            animation_player.play("RageAttack")
        states.Hurt:
            animation_player.play("Hurt")
        states.Dead:
            animation_player.play("Dead")
            parent.is_dead = true
```

## Próximos Pasos

- Documentar enemigos específicos y sus FSMs en `enemigos/`
- Documentar sistema de downed (comportamiento especial) en `sistemas/downed.md`
- Documentar IA y controllers en `ia/`
