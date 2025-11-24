extends Resource
class_name LevelGeneratorConfig

## Configuration resource for procedural level generation
## All parameters are exposed for inspector editing

# ==================== ENUMS ====================

enum GenerationMethod {
	NOISE = 0,
	CELLULAR_AUTOMATA = 1,
	GRID_BASED = 2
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

# ==================== GENERAL ====================

@export_group("General Settings")
@export var seed_value: int = 0
@export var use_seeding: bool = true
@export var enable_procedural: bool = true

# ==================== WORLD SIZE ====================

@export_group("World Size")
@export var base_level_width: int = 80
@export var base_level_height: int = 60
@export var width_per_player: int = 20
@export var height_per_player: int = 15
@export var min_level_width: int = 60
@export var max_level_width: int = 150
@export var min_level_height: int = 45
@export var max_level_height: int = 120
@export var tile_size: int = 16

# ==================== GENERATION ALGORITHM ====================

@export_group("Generation Algorithm")
@export var generation_method: GenerationMethod = GenerationMethod.NOISE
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

@export var enable_obstacles: bool = true
@export var obstacle_density: float = 0.15
@export var min_obstacle_size: int = 3
@export var max_obstacle_size: int = 8

# ==================== DESTRUCTIBLE OBJECTS ====================

@export_group("Destructible Objects")
@export var enable_destructibles: bool = true
@export var destructible_density: float = 0.08
@export var destructible_object_scene: String = ""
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
@export var use_tileset: bool = false
@export var default_tile_layer: int = 0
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

# ==================== VISUAL PLACEHOLDERS ====================

@export_group("Placeholder Graphics (No Tileset)")
@export var use_placeholder_graphics: bool = true
@export var placeholder_floor_color: Color = Color(0.78, 0.76, 0.74, 1.0)
@export var placeholder_wall_color: Color = Color(0.3, 0.3, 0.3, 1.0)
@export var placeholder_obstacle_color: Color = Color(0.5, 0.5, 0.5, 1.0)
@export var placeholder_safe_zone_color: Color = Color(0.3, 0.8, 0.3, 0.2)
@export var placeholder_grid_enabled: bool = true
@export var placeholder_grid_color: Color = Color(0.5, 0.5, 0.5, 0.2)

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

## Validate configuration
func validate() -> bool:
	if base_level_width < 20 or base_level_height < 20:
		push_warning("Level too small!")
		return false
	
	if noise_threshold < 0.0 or noise_threshold > 1.0:
		push_warning("Invalid noise threshold!")
		return false
	
	return true
