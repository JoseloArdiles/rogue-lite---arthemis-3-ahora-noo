# Generación de Niveles

Este documento describe el sistema de generación procedural de niveles, incluyendo el generador principal, configuración, temas y arena de jefes.

## Arquitectura General

```
LevelGenerator (orchestrator)
├── LevelGeneratorConfig (configuración)
├── ProceduralLevelBuilder (generación de terreno)
├── TerrainTheme (temas y colores)
├── BossArenaGenerator (arena de jefes)
├── LevelTransitionManager (transiciones entre niveles)
└── Destructible Objects (objetos destructibles)
```

## LevelGeneratorConfig (Resource)

**Ubicación:** `scripts/level_generation/level_generator_config.gd`

Resource configurable que controla todos los parámetros de generación de niveles.

### Secciones de Configuración

**General Settings:**
```gdscript
@export var seed_value: int = 0
@export var use_seeding: bool = true          # Reproducibilidad
@export var enable_procedural: bool = true    # Activar/desactivar generación
```

**World Size (escala según jugadores):**
```gdscript
@export var base_level_width: int = 80        # Ancho base
@export var base_level_height: int = 60       # Alto base
@export var width_per_player: int = 20        # Agregado por jugador
@export var height_per_player: int = 15
@export var min_level_width: int = 60
@export var max_level_width: int = 150
@export var tile_size: int = 16               # Píxeles por tile
```

**Generation Algorithm:**
```gdscript
enum GenerationMethod {
    NOISE = 0,
    CELLULAR_AUTOMATA = 1,
    GRID_BASED = 2
}

@export var generation_method: GenerationMethod = GenerationMethod.NOISE
@export var noise_scale: float = 50.0
@export var noise_threshold: float = 0.45
@export var cellular_automata_iterations: int = 4
@export var cellular_automata_death_limit: int = 3
@export var cellular_automata_birth_limit: int = 4
```

**Terrain Features:**
```gdscript
# Zonas seguras
@export var enable_safe_zones: bool = true
@export var safe_zone_radius: float = 150.0
@export var safe_zone_count: int = 1
@export var safe_zone_at_spawn: bool = true

# Obstáculos
@export var enable_obstacles: bool = true
@export var obstacle_density: float = 0.15
@export var min_obstacle_size: int = 3
@export var max_obstacle_size: int = 8

# Objetos destructibles
@export var enable_destructibles: bool = true
@export var destructible_density: float = 0.08
@export var destructible_object_scene: String = ""
```

## LevelGenerator

**Ubicación:** `scripts/level_generation/level_generator.gd`

Orquestrador principal que coordina la generación de niveles y sus componentes.

### Métodos Principales

#### `generate_level(player_count: int, difficulty: int, force_seed: int = -1) -> Dictionary`

Genera un nivel completo procedural.

```
1. Validar config
2. Setear seed (si use_seeding=true)
3. Calcular dimensiones según player_count
4. Generar terreno usando ProceduralLevelBuilder
5. Crear TileMap
6. Colocar zonas seguras
7. Colocar obstáculos
8. Colocar objetos destructibles
9. Crear transiciones a siguientes niveles
10. Emitir signal: level_generated
```

#### `generate_boss_arena(player_count: int) -> Dictionary`

Genera una arena especial para jefe con cobertura táctica.

## TerrainTheme

**Ubicación:** `scripts/level_generation/terrain_theme.gd`

Sistema de temas visuales: office, warehouse, neon, lab.

### Temas Disponibles

- **office:** Color corporativo, suelo gris
- **warehouse:** Industrial, tonos oscuros
- **neon:** Cyberpunk, acentos neón
- **lab:** Limpio, tonos luz

## BossArenaGenerator

**Ubicación:** `scripts/level_generation/boss_arena_generator.gd`

Generador especializado para arenas de jefes con cobertura y posiciones estratégicas.

## Flujo Completo de Generación

```
LevelGenerator.generate_level(player_count)
├─ Calcular dimensiones: width = base + (player_count * width_per_player)
├─ ProceduralLevelBuilder.generate_terrain()
├─ _create_tilemap()
├─ _place_safe_zones()
├─ _place_obstacles()
├─ _place_destructibles()
└─ signal level_generated.emit()
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/level_generation/level_generator.gd` | Orchestrador |
| `scripts/level_generation/level_generator_config.gd` | Configuración |
| `scripts/level_generation/procedural_level_builder.gd` | Generador de terreno |
| `scripts/level_generation/terrain_theme.gd` | Temas visuales |
| `scripts/level_generation/boss_arena_generator.gd` | Arena de jefes |
| `resources/level_generator_config.tres` | Config por defecto |
