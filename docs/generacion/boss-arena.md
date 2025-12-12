# Arena del Jefe

Sistema de generación y configuración de arena especializada para encuentros de jefe, con características únicas, disposición táctica y mecánicas exclusivas.

## Arquitectura

```
BossArenaGenerator (generador especializado)
├── Layouts Predefinidos
│   ├── Circular
│   ├── Rectangular
│   ├── Hexagonal
│   └── Asimétrico
├── Objetos de Arena
│   ├── Obstáculos Tácticos
│   ├── Zonas Peligrosas
│   ├── Plataformas
│   └── Decoraciones Épicas
└── Configuración de Encuentro
    ├── Fases de Jefe
    ├── Mecánicas Especiales
    └── Escala de Dificultad
```

## BossArenaGenerator

**Ubicación:** `scripts/level_generation/boss_arena_generator.gd`

Generador especializado para arenas de jefe.

### Atributos

```gdscript
class_name BossArenaGenerator
extends Node

@export var arena_width: int = 40
@export var arena_height: int = 30

@export_group("Configuración de Arena")
@export var layout_type: String = "circular"  # circular, rectangular, hexagonal
@export var enable_obstacles: bool = true
@export var obstacle_density: float = 0.15
@export var enable_hazards: bool = true
@export var hazard_type: String = "spikes"   # spikes, lava, ice, etc

@export_group("Dificultad")
@export var difficulty_level: int = 1        # 1-5
@export var enable_phase_transitions: bool = true

@export_group("Decoración Épica")
@export var decoration_scenes: Array[PackedScene] = []
@export var enable_background_effects: bool = true
```

### Métodos Principales

#### `generate_arena(config: LevelGeneratorConfig, theme: TerrainTheme) -> void`

Genera la arena completa del jefe.

```gdscript
func generate_arena(config: LevelGeneratorConfig, theme: TerrainTheme) -> void:
    # 1. Crear base de la arena
    var tilemap = _create_base_tilemap(config, theme)
    add_child(tilemap)
    
    # 2. Generar layout
    match layout_type:
        "circular":
            _create_circular_layout(tilemap, config, theme)
        "rectangular":
            _create_rectangular_layout(tilemap, config, theme)
        "hexagonal":
            _create_hexagonal_layout(tilemap, config, theme)
        "asymmetric":
            _create_asymmetric_layout(tilemap, config, theme)
    
    # 3. Agregar obstáculos y peligros
    if enable_obstacles:
        _add_tactical_obstacles(tilemap, config, theme)
    
    if enable_hazards:
        _add_hazard_zones(tilemap, config, theme)
    
    # 4. Agregar decoraciones épicas
    _add_epic_decorations(tilemap, theme)
    
    # 5. Crear puntos de spawn
    _create_spawn_points()
    
    # 6. Efectos ambientales
    if enable_background_effects:
        _create_background_effects(theme)
```

## Layouts de Arena

### Circular

```gdscript
func _create_circular_layout(tilemap: TileMap, config: LevelGeneratorConfig, theme: TerrainTheme) -> void:
    var center = Vector2(arena_width / 2.0, arena_height / 2.0)
    var radius = min(arena_width, arena_height) / 2.5
    
    for x in range(arena_width):
        for y in range(arena_height):
            var distance = center.distance_to(Vector2(x, y))
            
            # Crear anillo de suelo
            if distance < radius and distance > radius - 2:
                tilemap.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))
            # Paredes externas
            elif distance >= radius:
                tilemap.set_cell(0, Vector2i(x, y), 1, Vector2i(0, 0))
    
    # Centro abierto para jefe
    for x in range(int(center.x - 3), int(center.x + 3)):
        for y in range(int(center.y - 3), int(center.y + 3)):
            tilemap.erase_cell(0, Vector2i(x, y))
```

### Rectangular

```gdscript
func _create_rectangular_layout(tilemap: TileMap, config: LevelGeneratorConfig, theme: TerrainTheme) -> void:
    var padding = 2
    
    # Piso central
    for x in range(padding, arena_width - padding):
        for y in range(padding, arena_height - padding):
            tilemap.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))
    
    # Paredes de borde
    for x in range(arena_width):
        tilemap.set_cell(0, Vector2i(x, padding - 1), 1, Vector2i(0, 0))
        tilemap.set_cell(0, Vector2i(x, arena_height - padding), 1, Vector2i(0, 0))
    
    for y in range(arena_height):
        tilemap.set_cell(0, Vector2i(padding - 1, y), 1, Vector2i(0, 0))
        tilemap.set_cell(0, Vector2i(arena_width - padding, y), 1, Vector2i(0, 0))
```

### Hexagonal

```gdscript
func _create_hexagonal_layout(tilemap: TileMap, config: LevelGeneratorConfig, theme: TerrainTheme) -> void:
    var center = Vector2(arena_width / 2.0, arena_height / 2.0)
    var size = min(arena_width, arena_height) / 3
    
    # 6 esquinas del hexágono
    var corners = []
    for i in range(6):
        var angle = float(i) * PI / 3.0
        var corner = center + Vector2(cos(angle), sin(angle)) * size
        corners.append(corner)
    
    # Llenar hexágono
    for x in range(arena_width):
        for y in range(arena_height):
            if _point_in_hexagon(Vector2(x, y), corners):
                tilemap.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))
            else:
                tilemap.set_cell(0, Vector2i(x, y), 1, Vector2i(0, 0))
```

## Obstáculos Tácticos

```gdscript
func _add_tactical_obstacles(tilemap: TileMap, config: LevelGeneratorConfig, theme: TerrainTheme) -> void:
    var used_cells = tilemap.get_used_cells(0)
    var obstacle_count = int(used_cells.size() * obstacle_density)
    
    for _i in range(obstacle_count):
        var random_cell = used_cells[randi() % used_cells.size()]
        
        # No cubrir centro (espacio del jefe)
        var center = Vector2(arena_width / 2.0, arena_height / 2.0)
        if random_cell.distance_to(center) < 4:
            continue
        
        # Crear pilar/obstáculo
        tilemap.set_cell(0, random_cell, 1, Vector2i(0, 0))
        
        # Obstáculos de cobertura adicional
        if randf() > 0.6:
            var adjacent = random_cell + Vector2i(randi_range(-1, 1), randi_range(-1, 1))
            tilemap.set_cell(0, adjacent, 1, Vector2i(0, 0))
```

## Zonas Peligrosas

```gdscript
func _add_hazard_zones(tilemap: TileMap, config: LevelGeneratorConfig, theme: TerrainTheme) -> void:
    match hazard_type:
        "spikes":
            _add_spike_hazards(tilemap)
        "lava":
            _add_lava_hazards(tilemap)
        "ice":
            _add_ice_hazards(tilemap)
        "electric":
            _add_electric_hazards(tilemap)

func _add_spike_hazards(tilemap: TileMap) -> void:
    var hazard_count = int((arena_width * arena_height) * 0.05)
    
    for _i in range(hazard_count):
        var random_x = randi_range(2, arena_width - 2)
        var random_y = randi_range(2, arena_height - 2)
        
        tilemap.set_cell(0, Vector2i(random_x, random_y), 2, Vector2i(0, 0))  # Spike tile

func _add_lava_hazards(tilemap: TileMap) -> void:
    # Crear streams de lava
    var start_x = randi_range(2, arena_width - 2)
    var start_y = randi_range(2, arena_height - 2)
    
    for step in range(8):
        var current_x = start_x + step
        var current_y = start_y + randi_range(-1, 1)
        
        tilemap.set_cell(0, Vector2i(current_x, current_y), 4, Vector2i(0, 0))  # Lava tile
```

## Puntos de Spawn

```gdscript
func _create_spawn_points() -> void:
    var spawn_marker = Marker2D.new()
    spawn_marker.name = "BossSpawnPoint"
    
    # Centro de la arena
    spawn_marker.position = Vector2(arena_width * 8, arena_height * 8)  # Convertir a píxeles
    add_child(spawn_marker)
    
    # Puntos para jugadores (esquinas)
    var player_spawn_points = []
    var corners = [
        Vector2(4, 4),
        Vector2(arena_width - 4, 4),
        Vector2(4, arena_height - 4),
        Vector2(arena_width - 4, arena_height - 4)
    ]
    
    for corner in corners:
        var marker = Marker2D.new()
        marker.name = "PlayerSpawnPoint_%d" % len(player_spawn_points)
        marker.position = corner * 8  # Convertir a píxeles
        add_child(marker)
        player_spawn_points.append(marker)
```

## Decoraciones Épicas

```gdscript
func _add_epic_decorations(tilemap: TileMap, theme: TerrainTheme) -> void:
    if decoration_scenes.is_empty():
        return
    
    var center = Vector2(arena_width / 2.0, arena_height / 2.0)
    var decoration_count = 3 + difficulty_level  # Más decoraciones en dificultad alta
    
    for _i in range(decoration_count):
        var scene = decoration_scenes[randi() % decoration_scenes.size()]
        var instance = scene.instantiate()
        
        # Posicionar alrededor del centro (no exactamente en centro)
        var angle = randf() * TAU
        var distance = randi_range(8, 15)
        var position = center + Vector2(cos(angle), sin(angle)) * distance
        
        instance.position = position * 8  # Convertir a píxeles
        add_child(instance)
```

## Efectos de Fondo

```gdscript
func _create_background_effects(theme: TerrainTheme) -> void:
    # Crear CanvasLayer para fondo
    var bg_layer = CanvasLayer.new()
    bg_layer.layer = -1
    add_child(bg_layer)
    
    # Agregar sprite de fondo
    if theme.background_texture:
        var bg_sprite = Sprite2D.new()
        bg_sprite.texture = theme.background_texture
        bg_sprite.centered = true
        bg_sprite.scale = Vector2(2, 2)
        bg_layer.add_child(bg_sprite)
    
    # Luz ambiente especial para jefe
    var light = PointLight2D.new()
    light.energy = 1.5
    light.blend_mode = CanvasItem.BLEND_MODE_ADD
    light.color = theme.accent_color
    light.position = Vector2(arena_width * 4, arena_height * 4)
    add_child(light)
```

## Configuración por Dificultad

| Dificultad | Obstáculos | Peligros | Decoraciones | Layout |
|-----------|-----------|---------|------------|--------|
| 1 (Fácil) | 0.10 | 0.05 | Simple | Circular |
| 2 (Medio) | 0.15 | 0.10 | Medio | Rectangular |
| 3 (Normal) | 0.20 | 0.15 | Completo | Hexagonal |
| 4 (Difícil) | 0.25 | 0.20 | Épico | Asimétrico |
| 5 (Legendario) | 0.30 | 0.30 | Máximo | Aleatorio |

## Integración con LevelGenerator

```gdscript
func generate_boss_encounter(difficulty: int) -> void:
    var config = LevelGeneratorConfig.new()
    var theme = _select_theme_for_boss()
    
    var arena_gen = BossArenaGenerator.new()
    arena_gen.difficulty_level = difficulty
    arena_gen.layout_type = ["circular", "rectangular", "hexagonal", "asymmetric"][randi() % 4]
    
    add_child(arena_gen)
    arena_gen.generate_arena(config, theme)
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/level_generation/boss_arena_generator.gd` | Generador de arena |
| `scripts/level_generation/terrain_theme.gd` | Temas visuales |
| `scenes/boss/` | Escenas de decoración |

## Próximas Mejoras

- Sistema de fases con transformación de arena
- Hazards dinámicos que cambian durante encuentro
- Plataformas móviles y caminos variables
- Trampas activadas por eventos
- Arena personalizada por tipo de jefe
