# Inteligencia Artificial (IA)

Este documento describe el sistema de IA para personajes controlados por máquina, incluyendo el controlador base, comportamientos específicos por clase y estrategias de grupo.

## Arquitectura General

```
AIController (Base)
├── update_interval, detection_range, attack_range
├── initialize(character) - Setup robustro
├── get_movement_direction() - Dirección de movimiento
├── should_attack() - ¿Atacar ahora?
├── get_attack_target() - Objetivo de ataque
├── NavigationAgent2D - Pathfinding automático
└── Subclases específicas:
    ├── AIKnightController
    ├── AIArcherController
    └── AIClericController

AIPartyManager
├── Gestión de composición del equipo IA
├── add_ai_character(), remove_ai_character()
├── get_composition(), get_party_stats()
└── Límites: max_ai_characters_solo, max_total_characters_multiplayer
```

## AIController (Base)

**Ubicación:** `scripts/ai/ai_controller.gd`

Clase base que proporciona funcionalidad común a todos los controladores de IA.

### Inicialización

El proceso de inicialización es **robusto** y espera a que el árbol de escena esté listo:

```gdscript
func _ready() -> void:
    # NO hacer nada aquí - esperar a initialize()
    pass

func initialize(character: Character) -> void:
    # 1. Verificar que no esté inicializado
    if is_initialized:
        return
    
    controlled_character = character
    
    # 2. Esperar a estar en el árbol
    if not is_inside_tree():
        await tree_entered
    
    # 3. Esperar un frame para estabilización
    await get_tree().process_frame
    
    # 4. Crear timers para decisiones periódicas
    _create_timers()
    
    # 5. Crear NavigationAgent2D como hijo del personaje
    _create_navigation_agent()
    
    # 6. Encontrar sistema de derribado
    _find_downed_system()
    
    # 7. Iniciar timers
    update_timer.start()
    path_timer.start()
    
    is_initialized = true
```

### Atributos Principales

```gdscript
var controlled_character: Character = null
var update_timer: Timer = null
var path_timer: Timer = null
var navigation_agent: NavigationAgent2D = null
var downed_system: DownedSystem = null

var is_initialized: bool = false
var is_reviving: bool = false
var revive_target: Character = null

@export var update_interval: float = 0.2        # Decisiones cada 0.2s
@export var detection_range: float = 500.0      # Rango de detección
@export var attack_range: float = 150.0         # Rango de ataque
@export var path_update_interval: float = 0.3   # Actualizar path cada 0.3s
```

### Métodos Clave

#### `get_movement_direction() -> Vector2`
Retorna dirección de movimiento para el personaje IA.

**Llamado desde:** `PlayerCharacter._get_ai_input()`

```gdscript
func get_movement_direction() -> Vector2:
    if not is_initialized or not controlled_character:
        return Vector2.ZERO
    
    # Usar NavigationAgent para pathfinding
    if is_navigating and navigation_agent and current_navigation_target != Vector2.ZERO:
        var next_pos = navigation_agent.get_next_path_position()
        var direction = (next_pos - controlled_character.global_position).normalized()
        return direction
    
    return Vector2.ZERO
```

#### `should_attack() -> bool`
Determina si el IA debe atacar en este frame.

**Llamado desde:** `PlayerCharacter.should_ai_attack()` (opcional, depende de clase)

```gdscript
func should_attack() -> bool:
    # Implementar en subclases
    return false
```

#### `get_attack_target() -> Node2D`
Retorna el objetivo actual de ataque.

**Llamado desde:** `PlayerCharacter.get_ai_attack_target()` / `Archer._process_ai_bow_rotation()`

```gdscript
func get_attack_target() -> Node2D:
    return current_target
```

#### `navigate_to_node(target: Node2D) -> void`
Navega hacia un nodo específico usando NavigationAgent2D.

```gdscript
func navigate_to_node(target: Node2D) -> void:
    if not navigation_agent or not target:
        return
    
    current_navigation_target = target.global_position
    is_navigating = true
    navigation_agent.target_position = target.global_position
```

#### `stop_navigation() -> void`
Detiene la navegación actual.

```gdscript
func stop_navigation() -> void:
    is_navigating = false
    current_navigation_target = Vector2.ZERO
    navigation_agent.target_position = controlled_character.global_position
```

### Métodos de Búsqueda

#### `find_nearest_enemy() -> Enemy`
Encuentra el enemigo más cercano en `detection_range`.

```gdscript
func find_nearest_enemy() -> Enemy:
    var enemies = get_tree().get_nodes_in_group("enemies")
    var nearest: Enemy = null
    var min_distance = detection_range
    
    for enemy in enemies:
        if not is_instance_valid(enemy) or enemy.is_dead:
            continue
        
        var distance = controlled_character.global_position.distance_to(enemy.global_position)
        if distance < min_distance:
            min_distance = distance
            nearest = enemy
    
    return nearest
```

#### `find_nearest_downed_ally() -> Character`
Encuentra un aliado derribado más cercano.

**Usado para revivir aliados.**

```gdscript
func find_nearest_downed_ally() -> Character:
    if not downed_system:
        return null
    
    var allies = get_tree().get_nodes_in_group("playable_character")
    var nearest: Character = null
    var min_distance = INF
    
    for ally in allies:
        if ally == controlled_character or not is_instance_valid(ally):
            continue
        
        if not downed_system.is_character_downed(ally):
            continue
        
        var distance = controlled_character.global_position.distance_to(ally.global_position)
        if distance < min_distance:
            min_distance = distance
            nearest = ally
    
    return nearest
```

#### `get_enemies_in_range(range: float) -> Array[Enemy]`
Obtiene todos los enemigos dentro de un rango específico.

```gdscript
func get_enemies_in_range(range: float) -> Array[Enemy]:
    var enemies = get_tree().get_nodes_in_group("enemies")
    var result: Array[Enemy] = []
    
    for enemy in enemies:
        if not is_instance_valid(enemy) or enemy.is_dead:
            continue
        
        var distance = controlled_character.global_position.distance_to(enemy.global_position)
        if distance <= range:
            result.append(enemy)
    
    return result
```

## Controladores Específicos por Clase

### AIKnightController

**Ubicación:** `scripts/ai/controllers/ai_knight_controller.gd`

Controlador para el Knight (guerrero cuerpo a cuerpo agresivo).

**Comportamiento:**
1. **Máxima prioridad:** Revivir aliados derribados (si config lo permite)
2. **Alta prioridad:** Proteger aliados débiles
3. **Normal:** Perseguir y atacar enemigos

**Atributos específicos:**
```gdscript
@export var chase_range: float = 400.0           # Persecución máxima
@export var melee_attack_range: float = 80.0     # Rango cuerpo a cuerpo
@export var protect_range: float = 200.0         # Detectar aliados para proteger
@export_range(0.0, 1.0) var ally_hp_threshold: float = 0.5  # % HP para proteger
```

**Estados internos:**
```gdscript
enum KnightState {
    IDLE,
    CHASE_ENEMY,
    PROTECT_ALLY,
    ATTACK,
    REVIVE_ALLY
}
```

**Lógica principal:**
```
1. ¿Hay aliados derribados? → REVIVE_ALLY
2. ¿Hay aliados con bajo HP? → PROTECT_ALLY (posicionarse entre aliado y enemigos)
3. ¿Hay enemigos cercanos? → CHASE_ENEMY → ATTACK (si en melee_attack_range)
4. Sino → IDLE
```

### AIArcherController

**Ubicación:** `scripts/ai/controllers/ai_archer_controller.gd`

Controlador para el Archer (atacante a distancia).

**Comportamiento:**
- Mantener distancia segura (fuera de rango de enemigos)
- Disparar al enemigo más débil o al que está atacando aliados
- Auto-aim hacia el objetivo

**Atributos específicos:**
```gdscript
@export var optimal_range: float = 300.0    # Distancia óptima para disparar
@export var min_safe_distance: float = 100.0 # Distancia mínima de enemigos
@export var kite_speed_multiplier: float = 1.2  # Multiplicador de velocidad al evadir
```

**Estrategia:**
```
1. Buscar enemigo más débil
2. Si enemigo está muy cerca (< min_safe_distance):
   └─ Alejarse manteniendo distancia
3. Si enemigo está lejos (> optimal_range):
   └─ Acercarse
4. Si está en optimal_range:
   └─ Disparar (auto_attack_enabled=true)
```

### AIClericController

**Ubicación:** `scripts/ai/controllers/ai_cleric_controller.gd`

Controlador para el Cleric (sanador de grupo).

**Comportamiento:**
- Priorizar curación de aliados con bajo HP
- Mantenerse a distancia segura
- Revivir aliados derribados
- Atacar solo si nadie necesita curación

**Atributos específicos:**
```gdscript
@export var healing_range: float = 200.0    # Distancia de curación efectiva
@export var heal_threshold: float = 0.5     # % HP para curar (50%)
@export var revive_priority: bool = true     # Prioridad absoluta en revivir
```

**Estrategia:**
```
1. ¿Hay aliados derribados? → Revivir (si revive_priority)
2. ¿Hay aliados con bajo HP? → Lanzar poción curativa
3. ¿Todos los aliados sanos? → Atacar enemigo debilitado
4. Mantener distancia de seguridad
```

## AIPartyManager

**Ubicación:** `scripts/ai/ai_party_manager.gd`

Gestiona la composición del equipo IA y límites de personajes.

### Responsabilidades

- Mantener límites de personajes activos
- Gestionar composición del equipo (qué tipos de IA)
- Proporcionar estadísticas del equipo
- Validar adiciones/remociones de personajes IA

### Métodos Principales

#### `add_ai_character(character_type: PlayerManager.CharacterType) -> bool`
Agregar un personaje IA a la composición.

```gdscript
func add_ai_character(character_type: PlayerManager.CharacterType) -> bool:
    if not can_add_ai_character():
        return false
    
    var type_name = PlayerManager.character_type_to_string(character_type)
    ai_composition[type_name] += 1
    
    print("AI character added: ", type_name)
    return true
```

#### `can_add_ai_character() -> bool`
Verifica si se puede añadir más personajes IA.

```gdscript
func can_add_ai_character() -> bool:
    var current_ai_count = get_total_ai_count()
    
    if multiplayer.has_multiplayer_peer():
        # En multijugador: límite total
        var human_players = multiplayer.get_peers().size() + 1
        return (human_players + current_ai_count) < max_total_characters_multiplayer
    else:
        # En single player: límite de IA
        return current_ai_count < max_ai_characters_solo
```

#### `get_composition() -> Dictionary`
Obtiene la composición actual del equipo IA.

```gdscript
# Retorna:
{
    "knight": 1,
    "archer": 1,
    "cleric": 1
}
```

#### `get_party_stats() -> Dictionary`
Obtiene estadísticas del equipo IA.

```gdscript
# Retorna:
{
    "total": 3,
    "alive": 3,
    "total_hp": 45,
    "max_total_hp": 50,
    "average_hp_percent": 0.9
}
```

## Flujo de Decisión Completo

```
Cada frame (PlayerCharacter._physics_process):
├─ Si is_ai_controlled:
│  └─ get_input()
│     └─ _get_ai_input()
│        └─ mov_direction = ai_controller.get_movement_direction()
│
Cada 0.2s (AIController.update_interval):
├─ update_ai_logic() [override en subclase]
│  ├─ Evaluar prioridades
│  │  ├─ Knight: revivir > proteger > atacar
│  │  ├─ Archer: mantener distancia > disparar > evadir
│  │  └─ Cleric: revivir > curar > atacar
│  ├─ Decidir estado y objetivo
│  └─ Navegar o posicionar
│
Cada frame (movimiento):
├─ get_movement_direction()
│  └─ Retorna direction normalized desde NavAgent
│
Auto-ataque (si enabled):
├─ Archer/Knight/Cleric ejecutan ataque automático
└─ get_attack_target() retorna objetivo calculado
```

## Prioridades y Estrategias

### Knight (Agresivo)

```
Prioridades (en orden):
1. Revivir aliados derribados (revive_distance=50px)
2. Proteger aliados débiles (<50% HP)
3. Atacar enemigo más cercano
4. Perseguir último enemigo conocido
```

### Archer (Defensivo/Ranged)

```
Prioridades:
1. Mantener optimal_range (300px)
2. Disparar al enemigo más débil
3. Evadir si enemigo muy cercano (<100px)
4. Atacar enemigo que ataca aliados
```

### Cleric (Support)

```
Prioridades:
1. Revivir aliados derribados (MÁXIMA)
2. Curar aliados con <50% HP
3. Lanzar poción preventiva si posible
4. Atacar enemigo cuando todos sanos
```

## Sistema de Derribado

Los controladores respetan la configuración de derribado:

```gdscript
# Acceso a config:
downed_system.config.ai_revive_allies        # ¿Los IA reviven?
downed_system.config.revive_distance         # Distancia de revivido
downed_system.config.enemies_attack_downed   # ¿Enemigos atacan derribados?
```

### Revivido de Aliados

```gdscript
# Knight:
if downed_system.config.ai_revive_allies:
    downed_ally = find_nearest_downed_ally()
    if downed_ally:
        navigate_to_node(downed_ally)
        if distance <= revive_distance:
            downed_system.revive_character(downed_ally)
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/ai/ai_controller.gd` | Controlador base |
| `scripts/ai/controllers/ai_knight_controller.gd` | Knight IA |
| `scripts/ai/controllers/ai_archer_controller.gd` | Archer IA |
| `scripts/ai/controllers/ai_cleric_controller.gd` | Cleric IA |
| `scripts/ai/ai_party_manager.gd` | Gestión del equipo IA |

## Parámetros de Tuning

### Dificultad IA (Más Inteligente)

```gdscript
# AIController
detection_range = 600.0  (aumentar desde 500)
update_interval = 0.15   (disminuir desde 0.2 - decisiones más rápidas)

# AIKnightController
chase_range = 500.0
protect_range = 250.0

# AIArcherController
optimal_range = 350.0
kite_speed_multiplier = 1.5
```

### Dificultad IA (Menos Inteligente)

```gdscript
detection_range = 300.0
update_interval = 0.4    (decisiones más lentas)

# Archer
optimal_range = 200.0
kite_speed_multiplier = 0.8
```

## Próximos Pasos

- Documentar sistema de generación de niveles en `generacion/`
- Documentar multiplayer en `multiplayer/`
- Documentar UI y efectos en `ui/` y `efectos/`
