extends Resource
class_name LevelGeneratorConfig

## Configuration resource for procedural level generation
## All parameters are exposed for inspector editing
## ✨ ACTUALIZADO: Agregados enums y propiedades faltantes

# ==================== ENUMS ====================

enum GenerationMethod {
	NOISE = 0,
	CELLULAR_AUTOMATA = 1,
	GRID_BASED = 2,
	OFFICE_LAYOUT = 3  # ✨ Layout realista de oficina
}

enum TransitionType {
	DOOR = 0,
	PORTAL = 1,
	BOTH = 2
}

enum TransitionAnimation {
	FADE = 0,
	SLIDE = 1,
	ZOOM = 2,
	SPIN = 3
}

## ✨ NUEVO: Posición de puerta/portal en el nivel
enum DoorPosition {
	RIGHT = 0,
	LEFT = 1,
	TOP = 2,
	BOTTOM = 3,
	RANDOM = 4
}

## ✨ NUEVO: Modo de transición (teleport vs smooth)
enum TransitionMode {
	TELEPORT = 0,  # Teleport instantáneo al llegar al centro
	SMOOTH = 1     # Atracción suave hacia el centro
}

# ==================== GENERAL ====================

@export_group("General Settings")
@export var seed_value: int = 0
@export var use_seeding: bool = true
@export var enable_procedural: bool = true

# ==================== 🏢 OFFICE LAYOUT SETTINGS ====================

@export_group("Office Layout (NEW)")
## Usar generador realista de oficina en lugar de algoritmos aleatorios
@export var use_office_layout: bool = true

## Ruta al OfficeTileConfig resource
@export var office_tile_config_path: String = "res://office_tile_config.tres"

## Densidad de salas (más = más salas pequeñas, menos = salas más grandes y abiertas)
@export_range(0.1, 1.0) var office_room_density: float = 0.6

## Ancho mínimo de pasillos en tiles
@export_range(4, 10) var office_hallway_width: int = 6

## Probabilidad de oficinas privadas cerradas (vs cubículos abiertos)
@export_range(0.0, 1.0) var office_private_room_chance: float = 0.3

## Probabilidad de salas de reuniones
@export_range(0.0, 1.0) var office_meeting_room_chance: float = 0.2

## Espaciado entre salas en tiles
@export_range(1, 5) var office_room_spacing: int = 2

# ==================== WORLD SIZE ====================

@export_group("World Size")
## Tamaño base para 1920x1080 (120 tiles × 67 tiles con tile_size=16)
@export var base_level_width: int = 120  # 1920 / 16
@export var base_level_height: int = 67  # 1080 / 16

@export var width_per_player: int = 20
@export var height_per_player: int = 15
@export var min_level_width: int = 100
@export var max_level_width: int = 200
@export var min_level_height: int = 60
@export var max_level_height: int = 120
@export var tile_size: int = 16

# ==================== ✨ LEVEL BOUNDARIES (NUEVO) ====================

@export_group("Level Boundaries")
## Crear área completamente cerrada con paredes
@export var create_enclosed_area: bool = true

## Grosor de las paredes perimetrales (en tiles)
@export_range(1, 5) var wall_thickness: int = 2

## Agregar capa interna decorativa de paredes
@export var add_inner_wall_layer: bool = false

## Posición de la puerta/portal de salida
@export var door_position: DoorPosition = DoorPosition.RIGHT

## Tamaño de la apertura de la puerta (en tiles)
@export_range(2, 6) var door_opening_size: int = 3

# ==================== GENERATION ALGORITHM ====================

@export_group("Generation Algorithm")
@export var generation_method: GenerationMethod = GenerationMethod.OFFICE_LAYOUT
@export var noise_scale: float = 50.0
@export var noise_threshold: float = 0.45
@export var cellular_automata_iterations: int = 4
@export var cellular_automata_death_limit: int = 3
@export var cellular_automata_birth_limit: int = 4

# ==================== TERRAIN FEATURES ====================

@export_group("Terrain Features")
@export var enable_safe_zones: bool = true
@export var safe_zone_radius: float = 150.0
@export var safe_zone_count: int = 1
@export var safe_zone_at_spawn: bool = true

@export var enable_obstacles: bool = false
@export var obstacle_density: float = 0.15
@export var min_obstacle_size: int = 3
@export var max_obstacle_size: int = 8

# ==================== DESTRUCTIBLE OBJECTS ====================

@export_group("Destructible Objects")
@export var enable_destructibles: bool = true
@export var destructible_density: float = 0.08

## ✨ Escenas de objetos destructibles
@export var destructible_desk_scene: String = "res://scenes/level_objects/mesa.tscn"
@export var destructible_chair_scene: String = "res://scenes/level_objects/silla.tscn"
@export var destructible_door_scene: String = "res://scenes/level_objects/puerta.tscn"

## Configuración antigua (mantener compatibilidad)
@export var destructible_object_scene: String = "res://scenes/level_objects/mesa.tscn"
@export var destructible_min_clusters: int = 2
@export var destructible_max_clusters: int = 6
@export var destructibles_per_cluster: int = 3
@export var destructible_cluster_radius: float = 50.0

# ==================== THEME ====================

@export_group("Theme Settings")
@export var theme_name: String = "office"
@export var primary_color: Color = Color(0.78, 0.76, 0.74, 1.0)
@export var secondary_color: Color = Color(0.68, 0.66, 0.64, 1.0)
@export var accent_color: Color = Color(0.88, 0.86, 0.84, 1.0)
@export var enable_color_overlay: bool = true
@export_range(0.0, 1.0) var color_overlay_strength: float = 0.3

# ==================== TILESET ====================

@export_group("Tileset Configuration")
@export var tileset: TileSet = null
@export var use_tileset: bool = true
@export var default_tile_layer: int = 0

## IDs de tiles (para sistema viejo)
@export var floor_tile_id: int = 0
@export var wall_tile_id: int = 5
@export var obstacle_tile_id: int = 10

# ==================== TRANSITIONS ====================

@export_group("Level Transitions")
@export var enable_level_transitions: bool = true
@export var transition_type: TransitionType = TransitionType.DOOR
@export_range(0.1, 3.0) var transition_duration: float = 1.0
@export var transition_animation_type: TransitionAnimation = TransitionAnimation.FADE
@export var spawn_transition_portal: bool = true
@export var portal_animation_enabled: bool = true

## ✨ NUEVO: Modo de transición
@export var transition_mode: TransitionMode = TransitionMode.SMOOTH

## ✨ NUEVO: Radio de atracción del portal/puerta (en píxeles)
@export_range(50.0, 300.0) var transition_attract_radius: float = 150.0

## ✨ NUEVO: Fuerza de atracción hacia el centro
@export_range(100.0, 1000.0) var transition_attract_force: float = 400.0

# ==================== MULTIPLAYER ====================

@export_group("Multiplayer Settings")
@export var scale_by_player_count: bool = true
@export_range(1.0, 2.0) var scale_multiplier: float = 1.2
@export var min_spawn_distance: float = 100.0
@export var spawn_safety_radius: float = 150.0

# ==================== BOSS ARENA ====================

@export_group("Boss Arena Settings")
@export var is_boss_arena: bool = false
@export var boss_arena_radius: float = 300.0
@export var boss_arena_width: int = 400
@export var boss_arena_height: int = 300
@export var boss_arena_center_spawn: bool = true
@export var boss_arena_cover_density: float = 0.12
@export var boss_arena_cover_min_size: int = 2
@export var boss_arena_cover_max_size: int = 5

# ==================== DIFFICULTY ====================

@export_group("Difficulty Scaling")
@export var difficulty_level: int = 1
@export_range(0.5, 2.0) var enemy_spawn_multiplier: float = 1.0
@export_range(0.5, 2.0) var obstacle_multiplier: float = 1.0
@export_range(0.5, 2.0) var destructible_multiplier: float = 1.0

# ==================== 🔧 COLLISION LAYERS ====================

@export_group("Collision Configuration")
## Configurar automáticamente collision layers según Constants.gd
@export var auto_setup_collisions: bool = true

## Layer para paredes (bloquean todo)
@export var wall_collision_layer: int = 1  # Constants.LAYERS.WORLD

## Layer para muebles (bloquean movimiento, no proyectiles)
@export var furniture_collision_layer: int = 1  # Constants.LAYERS.WORLD

## Mask para muebles (qué pueden bloquear)
@export var furniture_collision_mask: int = 6  # PLAYERS | ENEMIES (no PROJECTILES)

# ==================== 🗺️ NAVIGATION ====================

@export_group("Navigation Settings")
## Generar automáticamente NavigationPolygon después de crear el nivel
@export var auto_generate_navigation: bool = true

## Actualizar NavigationPolygon existente en lugar de crear uno nuevo
@export var update_existing_navigation: bool = true

## Margen de navegación alrededor de obstáculos (en pixels)
@export var navigation_margin: float = 8.0

# ==================== VISUAL PLACEHOLDERS ====================

@export_group("Placeholder Graphics (No Tileset)")
@export var use_placeholder_graphics: bool = false
@export var placeholder_floor_color: Color = Color(0.78, 0.76, 0.74, 1.0)
@export var placeholder_wall_color: Color = Color(0.3, 0.3, 0.3, 1.0)
@export var placeholder_obstacle_color: Color = Color(0.5, 0.5, 0.5, 1.0)
@export var placeholder_safe_zone_color: Color = Color(0.3, 0.8, 0.3, 0.2)
@export var placeholder_grid_enabled: bool = true
@export var placeholder_grid_color: Color = Color(0.5, 0.5, 0.5, 0.2)

## ✨ NUEVO: Opciones visuales para placeholders
@export var placeholder_add_depth: bool = true
@export var placeholder_add_borders: bool = true

# ==================== HELPER METHODS ====================

## Calculate final level dimensions based on player count
func get_level_dimensions(player_count: int = 1) -> Vector2i:
	var width = base_level_width
	var height = base_level_height
	
	if scale_by_player_count and player_count > 1:
		width = int(width + (width_per_player * (player_count - 1)))
		height = int(height + (height_per_player * (player_count - 1)))
	
	width = clampi(width, min_level_width, max_level_width)
	height = clampi(height, min_level_height, max_level_height)
	
	return Vector2i(width, height)

## Get level size in pixels
func get_level_size_pixels(player_count: int = 1) -> Vector2:
	var dims = get_level_dimensions(player_count)
	return Vector2(dims.x * tile_size, dims.y * tile_size)

## Duplicate for creating variations
func duplicate_config() -> LevelGeneratorConfig:
	var new_config = LevelGeneratorConfig.new()
	
	# Copy all properties
	for property in get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE:
			new_config.set(property.name, get(property.name))
	
	return new_config

## Create a copy with modified difficulty
func create_difficulty_variant(new_difficulty: int) -> LevelGeneratorConfig:
	var variant = duplicate_config()
	variant.difficulty_level = new_difficulty
	variant.enemy_spawn_multiplier = 0.8 + (0.3 * new_difficulty)
	variant.obstacle_multiplier = 1.0 + (0.1 * new_difficulty)
	variant.destructible_multiplier = 1.0
	return variant

## ✨ Verificar si debemos usar office layout
func should_use_office_layout() -> bool:
	return use_office_layout and generation_method == GenerationMethod.OFFICE_LAYOUT

## Validate configuration
func validate() -> bool:
	if base_level_width < 20 or base_level_height < 20:
		push_warning("Level too small!")
		return false
	
	if noise_threshold < 0.0 or noise_threshold > 1.0:
		push_warning("Invalid noise threshold!")
		return false
	
	# ✨ Validar configuración de office layout
	if should_use_office_layout():
		if not ResourceLoader.exists(office_tile_config_path):
			push_warning("OfficeTileConfig not found at: ", office_tile_config_path)
			print("  ↳ Will use default tile config")
		
		if not use_tileset:
			push_warning("Office layout requires use_tileset = true")
			return false
	
	# ✨ Validar grosor de paredes
	if create_enclosed_area and wall_thickness < 1:
		push_warning("Wall thickness must be at least 1!")
		return false
	
	return true

## ✨ Imprimir configuración actual
func print_config_summary() -> void:
	print("╔════════════════════════════════════════════╗")
	print("║  📋 LEVEL GENERATOR CONFIG                ║")
	print("╚════════════════════════════════════════════╝")
	print("  Generation Method: ", _get_method_name())
	print("  Dimensions: ", base_level_width, "x", base_level_height, " tiles")
	print("  Size (px): ", base_level_width * tile_size, "x", base_level_height * tile_size)
	print("  Enclosed Area: ", create_enclosed_area)
	print("  Wall Thickness: ", wall_thickness, " tiles")
	print("  Door Position: ", _get_door_position_name())
	print("  Use TileSet: ", use_tileset)
	print("  Use Office Layout: ", should_use_office_layout())
	print("  Transition Mode: ", _get_transition_mode_name())
	print("  Destructibles: ", enable_destructibles)
	print("  Auto Navigation: ", auto_generate_navigation)
	print("════════════════════════════════════════════")

func _get_method_name() -> String:
	match generation_method:
		GenerationMethod.NOISE: return "Perlin Noise"
		GenerationMethod.CELLULAR_AUTOMATA: return "Cellular Automata"
		GenerationMethod.GRID_BASED: return "Grid-Based"
		GenerationMethod.OFFICE_LAYOUT: return "Office Layout (Realistic)"
		_: return "Unknown"

func _get_door_position_name() -> String:
	match door_position:
		DoorPosition.RIGHT: return "Right"
		DoorPosition.LEFT: return "Left"
		DoorPosition.TOP: return "Top"
		DoorPosition.BOTTOM: return "Bottom"
		DoorPosition.RANDOM: return "Random"
		_: return "Unknown"

func _get_transition_mode_name() -> String:
	match transition_mode:
		TransitionMode.TELEPORT: return "Teleport"
		TransitionMode.SMOOTH: return "Smooth Attraction"
		_: return "Unknown"
