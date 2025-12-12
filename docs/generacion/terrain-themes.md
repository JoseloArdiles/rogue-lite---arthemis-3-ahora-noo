# Temas de Terreno

Sistema de tematización visual y funcional para niveles procedurales, definiendo paletas de color, tipos de tiles, características ambientales y skins de objetos.

## Arquitectura

```
TerrainTheme (recurso)
├── Configuración Visual
│   ├── Paleta de Colores
│   ├── Tileset Base
│   └── Objetos Decorativos
├── Configuración Funcional
│   ├── Tipo de Terreno
│   ├── Propiedades Físicas
│   └── Efectos Ambientales
└── Instancias Temáticas
    ├── Paredes
    ├── Suelo
    ├── Obstáculos
    └── Efectos Especiales
```

## TerrainTheme

**Ubicación:** `scripts/level_generation/terrain_theme.gd`

Recurso que define toda la estética y características de un tema.

### Atributos

```gdscript
class_name TerrainTheme
extends Resource

# Identificación
@export var theme_name: String = "Default"
@export var description: String = ""

@export_group("Configuración Visual")
@export var floor_color: Color = Color.GRAY
@export var wall_color: Color = Color.DARK_GRAY
@export var decoration_color: Color = Color.DIM_GRAY
@export var accent_color: Color = Color.WHITE

@export_group("Tileset")
@export var floor_tile_id: int = 0
@export var wall_tile_id: int = 1
@export var spike_tile_id: int = 2
@export var ice_tile_id: int = 3

@export_group("Física")
@export var floor_friction: float = 1.0
@export var wall_friction: float = 0.0
@export var spike_damage: int = 10

@export_group("Efectos Ambientales")
@export var ambient_light_color: Color = Color.WHITE
@export var ambient_light_strength: float = 0.5
@export var particle_effect_type: String = "none"  # "dust", "snow", "rain", "none"
@export var particle_color: Color = Color.WHITE
@export var background_texture: Texture2D

@export_group("Decoraciones")
@export var decorative_objects: Array[PackedScene] = []
@export var decoration_density: float = 0.1  # 0.0 - 1.0

@export_group("Música")
@export var ambient_music: AudioStream
@export var music_volume: float = -10.0  # dB
```

## Temas Predefinidos

### Oficina (Office)

```gdscript
# office.tres
theme_name = "Office"
floor_color = Color(0.8, 0.8, 0.85)      # Gris claro
wall_color = Color(0.6, 0.6, 0.65)       # Gris
decoration_color = Color(0.2, 0.2, 0.25) # Gris oscuro
accent_color = Color(0.0, 0.5, 1.0)      # Azul

floor_friction = 1.0
particle_effect_type = "dust"
particle_color = Color(0.9, 0.9, 0.9)

ambient_light_color = Color(1.0, 0.95, 0.9)
ambient_light_strength = 0.7

# Decoraciones: escritorios, sillas, computadoras
```

### Almacén (Warehouse)

```gdscript
# warehouse.tres
theme_name = "Warehouse"
floor_color = Color(0.5, 0.45, 0.4)       # Marrón claro
wall_color = Color(0.35, 0.3, 0.25)       # Marrón oscuro
decoration_color = Color(0.2, 0.15, 0.1)
accent_color = Color(1.0, 0.8, 0.0)       # Amarillo

floor_friction = 0.8
particle_effect_type = "dust"
particle_color = Color(0.8, 0.75, 0.7)

ambient_light_color = Color(1.0, 0.95, 0.85)
ambient_light_strength = 0.5

# Decoraciones: cajas, estanterías, contenedores
```

### Neón (Neon/Cyberpunk)

```gdscript
# neon.tres
theme_name = "Neon"
floor_color = Color(0.1, 0.1, 0.15)       # Negro
wall_color = Color(0.05, 0.05, 0.08)      # Negro más oscuro
decoration_color = Color(0.3, 0.3, 0.35)
accent_color = Color(0.0, 1.0, 0.8)       # Cyan

floor_friction = 1.2
particle_effect_type = "rain"
particle_color = Color(0.0, 1.0, 0.8)

ambient_light_color = Color(0.2, 1.0, 1.0)
ambient_light_strength = 0.3

# Glow/emisivos: letreros neón, líneas brillantes
```

### Laboratorio (Lab)

```gdscript
# lab.tres
theme_name = "Lab"
floor_color = Color(0.7, 0.7, 0.75)       # Gris claro
wall_color = Color(0.5, 0.6, 0.65)        # Gris azulado
decoration_color = Color(0.2, 0.3, 0.4)
accent_color = Color(0.0, 1.0, 0.5)       # Verde lima

floor_friction = 1.0
particle_effect_type = "dust"
particle_color = Color(0.0, 1.0, 0.5, 0.5)

ambient_light_color = Color(0.8, 1.0, 0.9)
ambient_light_strength = 0.8

spike_damage = 15  # Más peligroso

# Decoraciones: tubos, cristales, equipamiento científico
```

## Métodos

### `get_tile_color(tile_id: int) -> Color`

```gdscript
func get_tile_color(tile_id: int) -> Color:
    match tile_id:
        0:  # Suelo
            return floor_color
        1:  # Pared
            return wall_color
        2:  # Púas
            return Color.RED.lerp(wall_color, 0.3)
        3:  # Hielo
            return Color.CYAN.lerp(floor_color, 0.5)
        _:
            return decoration_color
```

### `get_random_decoration() -> PackedScene`

```gdscript
func get_random_decoration() -> PackedScene:
    if decorative_objects.is_empty():
        return null
    return decorative_objects[randi() % decorative_objects.size()]
```

### `apply_theme_to_tilemap(tilemap: TileMap) -> void`

```gdscript
func apply_theme_to_tilemap(tilemap: TileMap) -> void:
    # Modular colores de los tiles existentes
    for cell in tilemap.get_used_cells(0):
        var source_id = tilemap.get_cell_source_id(0, cell)
        var atlas_coords = tilemap.get_cell_atlas_coords(0, cell)
        
        # Obtener color basado en tipo
        var color = get_tile_color(source_id)
        
        # Aplicar modulación de color
        tilemap.set_cell(0, cell, source_id, atlas_coords)
        tilemap.set_cell_source_id(0, cell, source_id)
```

## Integración con LevelGenerator

En `level_generator.gd`:

```gdscript
class_name LevelGenerator
extends Node

@export var available_themes: Array[TerrainTheme] = []
var current_theme: TerrainTheme

func generate_level(config: LevelGeneratorConfig) -> void:
    # Seleccionar tema aleatorio
    current_theme = available_themes[randi() % available_themes.size()]
    
    # Generar mapa base
    var tilemap = _generate_tilemap(config)
    
    # Aplicar tema
    _apply_theme(tilemap, current_theme)
    
    # Agregar decoraciones
    _add_decorations(tilemap, current_theme)

func _apply_theme(tilemap: TileMap, theme: TerrainTheme) -> void:
    current_theme.apply_theme_to_tilemap(tilemap)
    
    # Aplicar iluminación ambiente
    var lighting = CanvasModulate.new()
    lighting.color = theme.ambient_light_color
    add_child(lighting)
    
    # Efectos de partículas
    if theme.particle_effect_type != "none":
        _create_particle_effect(theme)
```

## Transiciones Entre Temas

```gdscript
func transition_theme(from_theme: TerrainTheme, to_theme: TerrainTheme, duration: float = 2.0) -> void:
    var tween = create_tween()
    tween.set_trans(Tween.TRANS_SINE)
    
    # Transicionar color de iluminación
    var start_light = from_theme.ambient_light_color
    var end_light = to_theme.ambient_light_color
    
    var elapsed = 0.0
    while elapsed < duration:
        var progress = elapsed / duration
        var current_color = start_light.lerp(end_light, progress)
        
        # Aplicar a canvas modulate
        get_tree().root.get_node("CanvasModulate").color = current_color
        
        await get_tree().process_frame
        elapsed += get_process_delta_time()
```

## Personalización de Tema

```gdscript
# Crear tema personalizado en runtime
var custom_theme = TerrainTheme.new()
custom_theme.theme_name = "Custom"
custom_theme.floor_color = Color.PURPLE
custom_theme.wall_color = Color.DARK_MAGENTA
custom_theme.accent_color = Color.MAGENTA
custom_theme.ambient_light_color = Color.PURPLE
custom_theme.particle_effect_type = "rain"
custom_theme.particle_color = Color.MAGENTA

available_themes.append(custom_theme)
```

## Datos de Temas

| Tema | Color Piso | Color Pared | Partículas | Luz Ambiente | Densidad Deco |
|------|-----------|-----------|-----------|-------------|--------------|
| Oficina | Gris claro | Gris | Polvo | Blanco cálido | 0.15 |
| Almacén | Marrón claro | Marrón oscuro | Polvo | Blanco frío | 0.12 |
| Neón | Negro | Negro + | Lluvia | Cyan | 0.08 |
| Laboratorio | Gris azulado | Gris azulado | Polvo | Verde-Blanco | 0.1 |

## Efectos Ambientales

### Sistema de Partículas

```gdscript
func _create_particle_effect(theme: TerrainTheme) -> void:
    match theme.particle_effect_type:
        "dust":
            _create_dust_particles(theme)
        "snow":
            _create_snow_particles(theme)
        "rain":
            _create_rain_particles(theme)
```

### Iluminación Dinámica

```gdscript
func update_theme_lighting(theme: TerrainTheme, time_of_day: float) -> void:
    # time_of_day: 0.0 (noche) a 1.0 (día)
    var darkness = sin(time_of_day * PI)
    var light_color = theme.ambient_light_color
    
    # Oscurecer en noche
    if time_of_day < 0.5:
        light_color = light_color.darkened(darkness)
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/level_generation/terrain_theme.gd` | Clase TerrainTheme |
| `resources/themes/office.tres` | Tema Oficina |
| `resources/themes/warehouse.tres` | Tema Almacén |
| `resources/themes/neon.tres` | Tema Neón |
| `resources/themes/lab.tres` | Tema Laboratorio |
| `scripts/level_generation/level_generator.gd` | Integración |

## Próximas Mejoras

- Más temas: Dungeon, Forest, Industrial, Underground
- Variantes de clima (lluvia, nieve, tormenta)
- Sistema de shader personalizado por tema
- Temas dinámicos que evolucionan con progresión del juego
