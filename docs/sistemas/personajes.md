# Personajes

Este documento describe la arquitectura del sistema de personajes, incluyendo la jerarquía de clases, estadísticas de combate, control (jugador/IA), sincronización multijugador y las tres clases jugables: Knight, Archer y Cleric.

## Estructura de Clases

El sistema de personajes utiliza herencia profunda con métodos virtuales (hooks) para permitir que subclases extiendan la funcionalidad:

```
CharacterBody2D
└── Character (character_base.gd)
    └── PlayerCharacter (player_character.gd)
        ├── Knight (knight.gd)
        ├── Archer (archer.gd)
        └── Cleric (cleric.gd)
```

### Character (Base)

**Ubicación:** `scripts/core/character_base.gd`

Clase abstracta que proporciona funcionalidad común a todos los personajes (jugadores, IA, enemigos):

**Responsabilidades:**
- Gestión de vida (HP) y daño
- Movimiento básico con velocidad, aceleración y fricción
- Sistema de knockback (retroceso)
- Señales de eventos (health_changed, damaged, healed, death)
- Sistema de derribado (downed)
- Efectos visuales (VFX) de daño y curación

**Atributos principales:**
```gdscript
@export var combat_stats: CombatStats      # Estadísticas de combate
@export var hit_effects: HitEffectsConfig  # Configuración de efectos visuales

var current_hp: int                        # HP actual
var is_dead: bool                          # Estado de muerte
var is_taking_knockback: bool              # Si está siendo empujado
var mov_direction: Vector2                 # Dirección del movimiento
```

**Métodos clave:**
- `_ready()` - Inicialización de stats, efectos, HP
- `_physics_update(delta)` - Movimiento, regeneración pasiva
- `take_damage(amount, direction, force)` - Recibir daño con efectos
- `heal(amount)` - Curación con efectos
- `move()` - Movimiento básico (puede ser sobrescrito)

**Métodos virtuales (para subclases):**
```gdscript
func _on_ready() -> void: pass              # Setup personalizado
func _physics_update(_delta: float) -> void: pass  # Lógica de movimiento
func _on_healed(_amount: int) -> void: pass        # Efectos de curación
```

**Signals emitidas:**
```gdscript
signal health_changed(new_hp: int, max_hp: int)  # Cambio de HP
signal healed(amount: int)                       # Se curó
signal damaged(amount: int)                      # Recibió daño
signal death()                                   # Murió
```

### CombatStats (Resource)

**Ubicación:** `scripts/core/combat_stats.gd`

Resource reutilizable que contiene todas las estadísticas de combate. Se puede asignar en el inspector para cada personaje.

**Atributos:**
```gdscript
# Health
max_hp: int = 10
hp_regen_rate: float = 0.0

# Movement
move_speed: int = 100
acceleration: int = 40

# Combat
base_damage: int = 1
knockback_force: int = 300
attack_range: float = 100.0
attack_cooldown: float = 1.0

# Defense
knockback_recovery: float = 0.3
invulnerability_time: float = 0.0
```

**Métodos útiles:**
```gdscript
func duplicate_stats() -> CombatStats   # Crear copia
func apply_multiplier(stat_name, multiplier)  # Buff/debuff
```

### PlayerCharacter

**Ubicación:** `scripts/characters/player_character.gd`

Clase intermedia para personajes jugables (humanos o controlados por IA).

**Responsabilidades:**
- Determinar si es jugador local, remoto o IA
- Captura de input (jugador) o consulta de IA
- Sincronización de estado en multijugador (posición, velocidad, animación)
- Gestión de color distintivo por jugador en multijugador
- Sistema de revivido de aliados derribados
- Indicadores visuales (typing, mensajes overhead)

**Atributos principales:**
```gdscript
var is_ai_controlled: bool = false
var ai_controller: AIController = null

var is_local_player: bool = false
@export var player_color: Color = Color.WHITE

# Sincronización
var last_synced_position: Vector2
var last_synced_velocity: Vector2
var last_synced_animation: String
var last_sync_time: float = 0.0

# Revivido
var is_reviving_ally: bool = false
var reviving_target: Character = null
```

**Métodos clave:**
- `_setup_control()` - Determina si es jugador local, remoto o IA
- `_sync_state(delta)` - Sincroniza posición, velocidad, animación
- `_check_for_downed_allies(delta)` - Detecta aliados derribados cercanos
- `get_input()` - Obtiene input del jugador o IA
- `get_ai_attack_target()` - Obtiene objetivo de ataque para IA

**Flujo de control:**
```
PlayerCharacter (local player)
├─ get_input() → _get_player_input() [entrada del usuario]
├─ sync_state() → Envía posición/animación a otros jugadores
└─ move_and_slide() → Movimiento físico

PlayerCharacter (IA controlled)
├─ get_input() → _get_ai_input() [consulta AIController]
├─ should_ai_attack()
└─ get_ai_attack_target()

PlayerCharacter (remote player)
└─ Interpola posición desde last_synced_position
```

## Clases Jugables

### Knight ⚔️

**Ubicación:** `scripts/characters/knight.gd`

Guerrero cuerpo a cuerpo con auto-ataque configurable.

**Características únicas:**
- **Arma:** Espada (sword node)
- **Ataque:** Hitbox de melee con slash animation
- **Auto-ataque:** Ataca automáticamente al enemigo más cercano (configurable)
- **Knockback:** Genera retroceso importante al golpear

**Atributos específicos:**
```gdscript
@export var auto_attack_enabled: bool = true
@export var auto_attack_range: float = 150.0
@export var force_auto_attack: bool = false  # No puede desactivarse
```

**Estructura de escena:**
```
Knight
├── AnimatedSprite2D (sprite del personaje)
├── FiniteStateMachine
├── AnimationPlayer
└── sword (Node2D)
    ├── SwordAnimationPlayer
    ├── SlashSprite2D (visible durante ataque)
    └── Node2D/Sprite2D/Hitbox (Area2D)
```

**Métodos clave:**
- `_on_player_ready()` - Setup de hitbox y grupo
- `_physics_process()` - Input, ataque, movimiento
- `_process()` - Rotación de espada y targeting de auto-ataque
- `_perform_attack()` - Activación de hitbox, animación de slash

### Archer 🏹

**Ubicación:** `scripts/characters/archer.gd`

Atacante a distancia con disparo de flechas.

**Características únicas:**
- **Arma:** Arco (bow node)
- **Ataque:** Dispara flechas que viajan en línea recta
- **Auto-ataque:** Dispara automáticamente al enemigo más cercano
- **Rotación:** El arco apunta siempre al objetivo/ratón

**Atributos específicos:**
```gdscript
@export var arrow_speed: float = 400.0
@export var arrow_lifetime: float = 3.0
@export var auto_attack_enabled: bool = true
@export var auto_attack_range: float = 350.0
```

**Estructura de escena:**
```
Archer
├── AnimatedSprite2D
├── FiniteStateMachine
├── AnimationPlayer
└── bow (Node2D)
    ├── Sprite2D
    └── ArrowSpawnPoint (Marker2D) [posición de spawn]
```

**Flujo de ataque:**
1. Auto-ataque detecta enemigo cercano o jugador apunta con ratón
2. Arco se rota hacia objetivo
3. `_perform_attack()` instancia `scenes/arrow.tscn`
4. Flecha vuela durante `arrow_lifetime` segundos
5. Flecha desaparece o impacta enemigo

### Cleric ⚕️

**Ubicación:** `scripts/characters/cleric.gd`

Sanador del equipo con capacidad de lanzar pociones curativas.

**Características únicas:**
- **Arma:** Bastón (staff node)
- **Ataque:** Lanza copas de curación que sanan aliados
- **Auto-curación:** Apunta al aliado con menos HP
- **Radio de curación:** Las copas curan aliados en un radio

**Atributos específicos:**
```gdscript
@export var heal_amount: int = 2
@export var cup_speed: float = 250.0
@export var cup_lifetime: float = 2.0
@export var cup_heal_radius: float = 80.0
```

**Estructura de escena:**
```
Cleric
├── AnimatedSprite2D
├── FiniteStateMachine
├── AnimationPlayer
└── staff (Node2D)
    ├── Sprite2D
    └── CupSpawnPoint (Marker2D) [posición de spawn]
```

**Flujo de curación:**
1. Auto-curación detecta aliado con menor HP
2. Bastón se rota hacia ese aliado
3. `_perform_attack()` instancia `scenes/healing_cup.tscn`
4. Copa vuela hacia la posición de spawn del aliado
5. Al llegar, cura todos los personajes en `cup_heal_radius`

## Ciclo de Vida

### Inicialización

```
1. Escena cargada
   ↓
2. Character._ready() [inicializa stats, HP, signals]
   ↓
3. PlayerCharacter._ready() [setup control, multiplayer]
   ↓
4. Subclase._on_player_ready() [setup específico de clase]
   ↓
5. CharacterSpawner marca como "fully initialized"
```

### Movimiento y Control

**Cada frame (_physics_process):**
```
PlayerCharacter._physics_process(delta)
├─ get_input()
│  ├─ Si IA: consulta ai_controller.get_movement_direction()
│  └─ Si jugador: lee Input (WASD, flechas)
├─ Character.move() [aplica movimiento con velocidad/aceleración]
├─ move_and_slide() [movimiento físico de Godot]
└─ Sync (si multiplayer local): _sync_state(delta)
```

### Ataque

**Knight (auto-ataque + movimiento):**
```
_process()
├─ Si es IA: busca enemigo cercano en auto_attack_range
└─ Si es jugador: no se requiere input (ataque automático)

_physics_process()
└─ Si can_attack: 
    ├─ Activa sword_hitbox
    ├─ Reproduce animación de slash
    ├─ Inicia cooldown
    └─ Los enemigos que toquen hitbox reciben daño
```

**Archer/Cleric (auto-ataque con apuntado):**
```
_process()
├─ _process_ai/player_bow_rotation()
│  ├─ Rotación del arco/bastón
│  └─ Flip horizontal/vertical según dirección
└─ (Control para apuntar)

_physics_process()
└─ Si can_shoot/can_throw y objetivo cercano:
    ├─ Instancia escena de proyectil (arrow/healing_cup)
    ├─ Setea velocidad hacia objetivo
    ├─ Inicia cooldown
    └─ Proyectil se destruye al impactar o tiempo agotarse
```

## Daño y Curación

### Recibir Daño

```gdscript
take_damage(amount: int, direction: Vector2, force: int)

# Comprobaciones:
1. Si está muerto → ignorar
2. Si está invulnerable → ignorar
3. Si está derribado → aplicar multiplicador (si config lo permite)
4. Si NO es autoridad (multiplayer) → ignorar

# Aplicación:
1. Restar HP
2. Emitir signal: damaged(amount)
3. Emitir signal: health_changed(new_hp, max_hp)
4. VFXManager.damage_effect() → flota texto de daño
5. Si HP ≤ 0: marcar como dead, emit death()
```

### Curación

```gdscript
heal(amount: int)

# Si está muerto → ignorar

# Aplicación:
1. Sumar HP (max = max_hp)
2. Emitir signal: healed(actual_heal)
3. Emitir signal: health_changed(new_hp, max_hp)
4. VFXManager.heal_effect() → flota texto de curación
```

## Sincronización Multijugador

En modo multijugador, `PlayerCharacter` sincroniza el estado de otros jugadores:

```gdscript
_sync_state(delta)

# Cada sync_interval:
├─ Compara posición actual vs last_synced_position
├─ Si cambió: sync_character.rpc_unreliable() [broadcast]
└─ Actualiza last_synced_position, velocidad, animación

# Al recibir sync remoto:
├─ Interpola gradualmente (lerp) hacia nueva posición
└─ Usa last_synced_velocity para suavidad
```

## Configuración de Personajes

Cada personaje puede ser configurado en el inspector:

### Combat Stats (Resource)
- Crear archivo `.tres` en `resources/`
- Asignar en property `combat_stats` del prefab

**Ejemplo:** `resources/knight_stats.tres`
```yaml
[resource]
script = SubResource( "GDScript_knight" )
max_hp = 25
move_speed = 120
acceleration = 45
base_damage = 5
knockback_force = 400
attack_cooldown = 0.6
```

### Hit Effects Config (Resource)
- Define efectos visuales: trail, screen shake, floating damage
- Asignar en property `hit_effects`

**Ejemplo:** `resources/knight_effects.tres`
```yaml
enable_knockback_trail = true
screen_shake_intensity = 0.5
floating_damage_size = 20
floating_damage_color = Color(1, 0.3, 0.3, 1)
```

## Flujo de Juego Completo

```
MainLoop:
  1. Espera input del jugador (W/A/S/D + click izquierdo/derecho)
  2. PlayerCharacter.get_input() → actualiza mov_direction
  3. Character.move() → aplica velocidad/aceleración
  4. Detección de auto-ataque (si aplica)
  5. Si ataque: Instancia proyectil o activa hitbox
  6. Sync multijugador: Envía posición/animación
  7. Renderización y VFX
  8. Repeat
```

## Mapeo de Archivos

| Archivo | Tipo | Propósito |
|---------|------|----------|
| `scripts/core/character_base.gd` | Base class | Funcionalidad común |
| `scripts/core/combat_stats.gd` | Resource | Estadísticas |
| `scripts/characters/player_character.gd` | Class | Control/sync multijugador |
| `scripts/characters/knight.gd` | Class | Lógica del Knight |
| `scripts/characters/archer.gd` | Class | Lógica del Archer |
| `scripts/characters/cleric.gd` | Class | Lógica del Cleric |
| `scenes/character.tscn` | Scene | Prefab del personaje |
| `resources/*_effects.tres` | Resource | Config de efectos visuales |
| `resources/*_stats.tres` | Resource | Stats personalizados |

## Puntos de Extensión

Para crear una nueva clase de personaje:

```gdscript
extends PlayerCharacter
class_name Barbarian

func _on_player_ready() -> void:
    add_to_group("barbarian")
    # Setup específico

func get_character_type() -> String:
    return "barbarian"

func _get_player_input() -> void:
    # Input específico del Barbarian
    pass

func _process_attack() -> void:
    # Lógica de ataque único
    pass
```

## Próximos Pasos

- Documentar sistema de FSM y máquinas de estados en `sistemas/fsm.md`
- Documentar combate y colisiones en `sistemas/combate.md`
- Documentar IA y comportamientos en `ia/`
