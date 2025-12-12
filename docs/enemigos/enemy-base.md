# Enemigos

Este documento describe el sistema de enemigos, incluyendo la clase base Enemy, tipos de enemigos, spawning y comportamientos de IA.

## Clase Base: Enemy

**Ubicación:** `scripts/enemies/enemy_base.gd`

Clase base que hereda de `Character` y proporciona funcionalidad común a todos los enemigos.

```
Character (scripts/core/character_base.gd)
└── Enemy (scripts/enemies/enemy_base.gd)
    ├── FlyingCreature (scripts/enemies/flying_creature/flying_creatura.gd)
    ├── [Otros tipos de enemigos]
    └── Boss (scripts/boss/deadline_boss.gd o similar)
```

### Responsabilidades

- Búsqueda de objetivo (personaje jugable más cercano)
- Persecución automática del objetivo
- Ataque continuo mediante hitbox
- Manejo de inteligencia artificial básica
- Integración con sistema de downed (derribado)
- Comunicación con spawner para registro de muerte

### Atributos Principales

```gdscript
# Referencias
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var path_timer: Timer = $PathTimer
@onready var hitbox: Area2D = get_node_or_null("Hitbox")

# Objetivo
var target_character: Character = null
var target_search_timer: float = 0.0
var target_search_interval: float = 0.5

# Navegación (pathing)
var current_path: PackedVector2Array = []
var path_index: int = 0
```

### Métodos Clave

#### `_find_target_character() -> void`
Busca el personaje jugable más cercano que NO esté muerto.

```gdscript
func _find_target_character() -> void:
    await get_tree().create_timer(0.1).timeout
    target_character = find_closest_playable_character()
```

#### `find_closest_playable_character() -> Character`
Encuentra el objetivo más cercano, con lógica especial para derribados:

```gdscript
func find_closest_playable_character() -> Character:
    var characters = get_tree().get_nodes_in_group("playable_character")
    
    # Iterar todos los personajes disponibles
    for c in characters:
        if c.is_dead:
            continue
        
        # Verificar si está derribado
        var is_downed = downed_system.is_character_downed(c)
        
        if is_downed:
            # Opción 1: Ignorar derribados
            if not downed_system.config.enemies_attack_downed:
                continue
            
            # Opción 2: Priorizar derribados (distancia * 0.5)
            if downed_system.config.enemies_prioritize_downed:
                distance = c.global_position.distance_to(global_position) * 0.5
        else:
            distance = global_position.distance_to(c.global_position)
        
        # Actualizar si es el más cercano
        if distance < min_distance:
            min_distance = distance
            closest = c
    
    return closest
```

#### `_physics_update(delta: float) -> void`
Loop principal de actualización del enemigo:

```gdscript
func _physics_update(delta: float) -> void:
    if is_dead:
        return
    
    # 1. Buscar nuevo objetivo cada 0.5 segundos
    target_search_timer += delta
    if target_search_timer >= target_search_interval:
        target_search_timer = 0.0
        if not is_instance_valid(target_character) or target_character.is_dead:
            target_character = find_closest_playable_character()
    
    # 2. Recalcular pathfinding (cada 0.2s via path_timer)
    # 3. Mover hacia objetivo
    if is_instance_valid(target_character):
        mov_direction = (target_character.global_position - global_position).normalized()
```

### Setup de Enemy

```gdscript
func _on_ready() -> void:
    # 1. Configurar colisiones
    Constants.setup_collision(self, "enemy")
    add_to_group("enemies")
    
    # 2. Solo spawner en servidor (single player o server)
    if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
        queue_free()
        return
    
    # 3. Configurar hitbox de ataque
    if hitbox:
        Constants.setup_collision(hitbox, "enemy_hitbox")
        hitbox.damage = combat_stats.base_damage
        hitbox.knockback_force = combat_stats.knockback_force
        hitbox.target_players = true
        hitbox.target_enemies = false
        hitbox.continuous_damage = true  # Daño repetido mientras está en contacto
        hitbox.damage_interval = 0.5     # Cada 0.5 segundos
        hitbox.enable()
    
    # 4. Buscar objetivo inicial
    call_deferred("_find_target_character")
    
    # 5. Configurar pathfinding timer
    path_timer.timeout.connect(_on_path_timer_timeout)
    path_timer.wait_time = 0.2
    path_timer.start()
    
    # 6. Setup específico de subclase
    _on_enemy_ready()
```

## Enemy Spawner

**Ubicación:** `scripts/enemies/enemy_spawner.gd`

Sistema encargado de generar enemigos de manera progresiva con dificultad escalable.

### Responsabilidades

- Spawnear enemigos a intervalos configurables
- Limitar número máximo de enemigos simultáneos
- Escalar dificultad conforme pasa el tiempo
- Solo activo en servidor (multiplayer) o en single player

### Atributos Principales

```gdscript
# Escenas disponibles
@export var enemy_scenes: Array[PackedScene] = []

# Spawn básico
@export var spawn_rate: float = 2.0        # Enemigos por segundo
@export var max_enemies: int = 50          # Máximo activo
@export var spawn_enabled: bool = true

# Área de spawn
@export var spawn_margin: float = 100.0    # Píxeles fuera de pantalla
@export var min_distance_from_player: float = 200.0

# Dificultad escalable
@export var enable_difficulty_scaling: bool = true
@export var spawn_rate_increase: float = 0.1     # Por minuto
@export var max_spawn_rate: float = 10.0

# Internas
var current_enemies: Array[Node2D] = []
var current_spawn_rate: float = 0.0
var is_active: bool = false
```

### Flujo de Spawning

```
_ready()
├─ Verificar si está en servidor (multiplayer) o single player
├─ Si cliente multijugador: desactivar
└─ Si servidor o single: is_active = true

_process()
├─ Si no es_active o spawn_enabled=false: return
├─ Contar enemigos vivos en current_enemies
├─ Si count < max_enemies:
│  ├─ Seleccionar escena aleatoria de enemy_scenes
│  ├─ Instanciar enemigo
│  ├─ Calcular posición de spawn (borde pantalla + margin)
│  ├─ Setear global_position del enemigo
│  ├─ add_child(enemy)
│  ├─ Guardar en current_enemies
│  └─ enemies_spawned++
└─ Aplicar scaling de dificultad
   ├─ Si enable_difficulty_scaling:
   │  └─ Cada minuto: current_spawn_rate += spawn_rate_increase
   │     (capped a max_spawn_rate)
```

### Métodos Clave

#### `_spawn_enemy() -> Enemy`
Instancia un enemigo aleatorio en posición válida:

```gdscript
func _spawn_enemy() -> Enemy:
    # 1. Seleccionar escena aleatoria
    var scene = enemy_scenes[randi() % enemy_scenes.size()]
    var enemy = scene.instantiate() as Enemy
    
    # 2. Calcular posición en borde de pantalla
    var pos = _get_spawn_position()
    enemy.global_position = pos
    
    # 3. Agregar a escena
    add_child(enemy)
    current_enemies.append(enemy)
    enemies_spawned += 1
    
    # 4. Conectar señal de muerte
    if enemy.has_signal("death"):
        enemy.death.connect(_on_enemy_death.bindv([enemy]))
    
    return enemy
```

#### `_on_enemy_death(enemy: Enemy) -> void`
Limpia enemigo al morir:

```gdscript
func _on_enemy_death(enemy: Enemy) -> void:
    if enemy in current_enemies:
        current_enemies.erase(enemy)
    # enemy.queue_free() - ya ocurre automáticamente
```

## Tipo: Flying Creature

**Ubicación:** `scripts/enemies/flying_creature/flying_creatura.gd`

Enemigo volador que patrulla y persigue al jugador.

### Características

- Movimiento aéreo sin pathfinding (vuela directamente)
- Ataque simple por contacto
- Comportamiento simple: patrulla → detecta jugador → persigue

### Atributos

```gdscript
@export var patrol_speed: float = 80.0
@export var chase_speed: float = 150.0
@export var detect_range: float = 300.0
@export var patrol_distance: float = 200.0
```

### FSM (FlyingCreatureFSM.gd)

```gdscript
States:
- Patrol: Vuela en patrón, buscando al jugador
- Chase: Persigue al jugador detectado
- Attack: Golpea si el jugador está muy cerca
- Dead: Muerto

Transiciones:
- Patrol → Chase: Si jugador entra en detect_range
- Chase → Patrol: Si jugador sale del rango o 5s sin contacto
- Chase → Attack: Si jugador muy cercano (<50px)
- Cualquiera → Dead: Si HP ≤ 0
```

## Ciclo de Vida de un Enemigo

```
1. Spawn (EnemySpawner._spawn_enemy)
   ├─ Instancia escena
   ├─ Setea posición en borde pantalla
   ├─ add_child()
   └─ Conecta señal death

2. _ready() [Enemy._on_ready]
   ├─ Setup colisiones
   ├─ Habilita hitbox
   ├─ Busca objetivo
   └─ Inicia pathfinding timer

3. Comportamiento [cada frame]
   ├─ FSM ejecuta lógica de estado
   ├─ Busca objetivo si no hay (cada 0.5s)
   ├─ Se mueve hacia objetivo
   ├─ Hitbox daña si toca personaje
   └─ Si recibe daño:
      ├─ current_hp -= damage
      ├─ Emite signal damaged
      └─ Si HP ≤ 0:
         ├─ is_dead = true
         ├─ Emite signal death
         ├─ EnemySpawner._on_enemy_death()
         └─ queue_free()

4. Muerte
   ├─ Animación de muerte (si aplica)
   └─ queue_free() / se elimina de escena
```

## Configuración de Enemigos

### Asignar Stats

Cada enemigo puede tener su propia configuración de `CombatStats`:

```gdscript
# En el prefab del enemigo:
@export var combat_stats: CombatStats

# Crear resource: resources/flying_creature_stats.tres
max_hp = 5
move_speed = 100
base_damage = 2
knockback_force = 200
attack_cooldown = 1.0
```

### Configuración de Efectos

```gdscript
@export var hit_effects: HitEffectsConfig
# Crear: resources/flying_creature_effects.tres
```

## Sistema de Derribado

Los enemigos respetan la configuración de derribado:

```gdscript
# En resources/default_downed_config.tres:
enemies_attack_downed: bool = true/false
enemies_prioritize_downed: bool = true/false
enemies_attack_downed_damage_multiplier: float = 0.5
```

**Flujo:**
```
Enemy busca objetivo
└─ find_closest_playable_character()
   ├─ Itera todos los personajes jugables
   └─ Para cada uno:
      ├─ Si está derribado:
      │  ├─ Si enemies_attack_downed=false: ignorar
      │  ├─ Si enemies_prioritize_downed=true: distancia*0.5
      │  └─ Si ataca derribado: aplicar multiplicador
      └─ Si no está derribado: distancia normal
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/enemies/enemy_base.gd` | Clase base Enemy |
| `scripts/enemies/enemy_spawner.gd` | Sistema de spawning |
| `scripts/enemies/flying_creature/flying_creatura.gd` | Enemigo volador |
| `scripts/enemies/flying_creature/FlyingCreatureFSM.gd` | FSM del volador |
| `scenes/enemies/` | Prefabs de enemigos |
| `resources/*/stats.tres` | Stats configurables |
| `resources/*/effects.tres` | Efectos visuales |

## Balance y Tuning

### Aumentar Dificultad

1. **Aumentar spawn rate inicial:**
   - EnemySpawner.spawn_rate = 3.0 (en lugar de 2.0)

2. **Aumentar máximo de enemigos:**
   - EnemySpawner.max_enemies = 75

3. **Escalar dificultad más rápido:**
   - EnemySpawner.spawn_rate_increase = 0.2 (en lugar de 0.1)

4. **Aumentar daño individual:**
   - Modificar CombatStats.base_damage en prefab

5. **Hacer enemigos más resistentes:**
   - Aumentar CombatStats.max_hp

### Disminuir Dificultad

Invertir los pasos anteriores.

## Próximos Pasos

- Documentar tipos específicos de enemigos (Boss Deadline, etc.) en `enemigos/`
- Documentar IA y comportamientos avanzados en `ia/`
- Documentar sistem de generación de niveles en `generacion/`
