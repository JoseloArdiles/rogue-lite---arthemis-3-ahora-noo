extends Node2D
class_name LevelGenerator

## Main orchestrator for procedural level generation
## Handles generation, transitions, multiplayer scaling, and level management

# ==================== CONSTANTS / PRELOADS ====================

# ❌ Se elimina la línea 'const PlaceholderMesh = QuadMesh.new()'
# para evitar los errores de 'Assigned value for constant isn't a constant expression' y 'Cannot assign a new value to a constant'.

# ==================== REFERENCES ====================

@export var config: LevelGeneratorConfig = null
@onready var navigation_region: NavigationRegion2D = get_node_or_null("NavigationRegion2D")

# ==================== INTERNAL COMPONENTS ====================

var builder: ProceduralLevelBuilder = null
var transition_manager: LevelTransitionManager = null
var terrain_theme: TerrainTheme = null
var boss_arena_generator: BossArenaGenerator = null

# ==================== STATE ====================

var current_level: Dictionary = {}
var current_player_count: int = 1
var is_boss_level: bool = false
var destructible_objects: Array[DestructibleObject] = []
var level_seed: int = 0

# ==================== SIGNALS ====================

signal level_generated
signal level_transitioning
signal level_loaded
signal destructible_destroyed(object: DestructibleObject)

# ==================== LIFECYCLE ====================

func _ready() -> void:
	# Validate config
	if not config:
		push_error("LevelGenerator: No config assigned!")
		return
	
	if not config.validate():
		push_error("LevelGenerator: Config validation failed!")
		return
	
	# Create internal systems
	builder = ProceduralLevelBuilder.new()
	transition_manager = LevelTransitionManager.new()
	terrain_theme = TerrainTheme.new()
	boss_arena_generator = BossArenaGenerator.new()
	
	add_child(builder)
	add_child(transition_manager)
	add_child(terrain_theme)
	add_child(boss_arena_generator)
	
	print("✓ LevelGenerator initialized with config: ", config.theme_name)

# ==================== GENERATION ====================

## Generate a complete level
func generate_level(player_count: int = 1, difficulty: int = 1, force_seed: int = -1) -> Dictionary:
	print("═══════════════════════════════════════")
	print("🎮 Generating Level")
	print("  Players: ", player_count)
	print("  Difficulty: ", difficulty)
	print("═══════════════════════════════════════")
	
	current_player_count = player_count
	
	# Setup seeding
	if config.use_seeding:
		if force_seed >= 0:
			level_seed = force_seed
		else:
			level_seed = randi()
		seed(level_seed)
		print("  Seed: ", level_seed)
	
	# Get dimensions
	var dims = config.get_level_dimensions(player_count)
	
	# Generate terrain
	var terrain_data = builder.generate_terrain(
		dims.x,
		dims.y,
		config
	)
	
	# Create TileMap
	var tilemap = _create_tilemap(terrain_data, dims)
	
	# Place safe zones
	if config.enable_safe_zones:
		_place_safe_zones(terrain_data, dims)
	
	# Place obstacles
	if config.enable_obstacles:
		_place_obstacles(terrain_data, dims)
	
	# Place destructibles
	if config.enable_destructibles:
		_place_destructibles(terrain_data, dims)
	
	# Create transitions
	if config.enable_level_transitions:
		_create_level_transitions()
	
	# Store level data
	current_level = {
		"terrain": terrain_data,
		"dimensions": dims,
		"difficulty": difficulty,
		"seed": level_seed,
		"tilemap": tilemap,
		"player_count": player_count
	}
	
	level_generated.emit()
	print("✓ Level generated successfully")
	return current_level

## Generate boss arena
func generate_boss_arena(player_count: int = 1) -> Dictionary:
	print("═══════════════════════════════════════")
	print("👹 Generating Boss Arena")
	print("  Players: ", player_count)
	print("═══════════════════════════════════════")
	
	is_boss_level = true
	current_player_count = player_count
	
	var config_boss = config.duplicate_config()
	config_boss.is_boss_arena = true
	
	var arena_data = boss_arena_generator.generate_arena(
		config_boss,
		player_count
	)
	
	# Create arena TileMap
	var tilemap = _create_tilemap(arena_data["terrain"], arena_data["dimensions"])
	
	# Place boss cover (mesas)
	_place_boss_cover(arena_data)
	
	current_level = {
		"terrain": arena_data["terrain"],
		"dimensions": arena_data["dimensions"],
		"is_boss": true,
		"seed": level_seed,
		"tilemap": tilemap,
		"player_count": player_count
	}
	
	level_generated.emit()
	print("✓ Boss arena generated")
	return current_level

# ==================== TILEMAP CREATION ====================

func _create_tilemap(terrain_data: Array, dimensions: Vector2i) -> TileMapLayer:
	#  Crear TileMapLayer en lugar de TileMap
	var tilemap = TileMapLayer.new()
	tilemap.name = "GeneratedTileMapLayer"
	tilemap.z_index = 0
	
	# Set tileset if available
	if config.use_tileset and config.tileset:
		tilemap.tile_set = config.tileset
	
	# Fill tilemap
	for x in range(dimensions.x):
		for y in range(dimensions.y):
			var tile_type = terrain_data[x + y * dimensions.x]
			var tile_id = _get_tile_id(tile_type)
			
			if tile_id >= 0:
				#  TileMapLayer usa set_cell con 3 parámetros
				tilemap.set_cell(Vector2i(x, y), 0, Vector2i(tile_id, 0))
	
	# Add to scene
	if navigation_region:
		navigation_region.add_child(tilemap)
	else:
		add_child(tilemap)
	
	return tilemap

func _get_tile_id(tile_type: int) -> int:
	match tile_type:
		0:# Floor
			return config.floor_tile_id
		1:# Wall
			return config.wall_tile_id
		2:# Obstacle
			return config.obstacle_tile_id
		_:
			return -1

# ==================== PLACEMENT ====================

func _place_safe_zones(terrain_data: Array, dimensions: Vector2i) -> void:
	if not config.enable_safe_zones:
		return
	
	var count = config.safe_zone_count
	
	for i in range(count):
		var pos = Vector2(randf_range(50, dimensions.x - 50), randf_range(50, dimensions.y - 50))
		
		# Mark safe zone in terrain (don't place objects here)
		for dx in range(-config.safe_zone_radius, config.safe_zone_radius):
			for dy in range(-config.safe_zone_radius, config.safe_zone_radius):
				var x = int(pos.x + dx)
				var y = int(pos.y + dy)
				
				if x >= 0 and x < dimensions.x and y >= 0 and y < dimensions.y:
					if randf() < 0.1:# Mark 10% of zone
						terrain_data[x + y * dimensions.x] = 3# Safe zone marker

func _place_obstacles(terrain_data: Array, dimensions: Vector2i) -> void:
	if not config.enable_obstacles:
		return
	
	var obstacle_count = int(dimensions.x * dimensions.y * config.obstacle_density * config.obstacle_multiplier)
	
	for _i in range(obstacle_count):
		var x = randi() % dimensions.x
		var y = randi() % dimensions.y
		
		if terrain_data[x + y * dimensions.x] == 0:# Floor only
			terrain_data[x + y * dimensions.x] = 2# Obstacle

func _place_destructibles(_terrain_data: Array, dimensions: Vector2i) -> void:
	if not config.enable_destructibles:
		return
	
	var cluster_count = randi_range(config.destructible_min_clusters, config.destructible_max_clusters)
	
	for _i in range(cluster_count):
		# Random cluster center
		var cluster_center = Vector2(
			randf_range(50, dimensions.x - 50) * config.tile_size,
			randf_range(50, dimensions.y - 50) * config.tile_size
		)
		
		# Place objects in cluster
		for _j in range(config.destructibles_per_cluster):
			var offset = Vector2(
				randf_range(-config.destructible_cluster_radius, config.destructible_cluster_radius),
				randf_range(-config.destructible_cluster_radius, config.destructible_cluster_radius)
			)
			
			var pos = cluster_center + offset
			_create_destructible_at(pos)

func _create_destructible_at(pos: Vector2) -> void:
	if not config.destructible_object_scene:
		# Create placeholder mesh
		var mesh_instance = MeshInstance2D.new()
		mesh_instance.position = pos
		
		#  CORRECCIÓN: Instanciar el QuadMesh localmente y configurarlo.
		# Esto resuelve el error de 'const' y 'Cannot assign a new value'.
		var placeholder_mesh = QuadMesh.new()
		placeholder_mesh.size = Vector2(config.tile_size, config.tile_size)
		mesh_instance.mesh = placeholder_mesh
		
		add_child(mesh_instance)
		return
	
	var scene = load(config.destructible_object_scene)
	if not scene:
		push_warning("Cannot load destructible scene: ", config.destructible_object_scene)
		return
	
	var obj = scene.instantiate()
	obj.position = pos
	add_child(obj)
	destructible_objects.append(obj)
	
	if obj.has_signal("destroyed"):
		obj.destroyed.connect(func(): destructible_destroyed.emit(obj))

func _place_boss_cover(arena_data: Dictionary) -> void:
	var dimensions = arena_data["dimensions"]
	var center = Vector2(dimensions.x, dimensions.y) / 2.0 * config.tile_size
	
	var cover_positions = arena_data.get("cover_positions", [])
	
	for pos in cover_positions:
		_create_destructible_at(center + pos)

# ==================== TRANSITIONS ====================

func _create_level_transitions() -> void:
	if not config.enable_level_transitions:
		return
	
	# Create transition portal/door
	var transition_pos = Vector2(
		config.tile_size * config.base_level_width - 50,
		config.tile_size * config.base_level_height / 2.0
	)
	
	transition_manager.create_transition_portal(
		self,
		transition_pos,
		config
	)

# ==================== LEVEL TRANSITION ====================

func transition_to_next_level(player_count: int = 1, next_difficulty: int = 1) -> void:
	print("🚪 Transitioning to next level...")
	
	level_transitioning.emit()
	
	# Clear current level
	_cleanup_level()
	
	# Wait for animation
	await get_tree().create_timer(config.transition_duration).timeout
	
	# Generate next level
	generate_level(player_count, next_difficulty)
	
	level_loaded.emit()

func transition_to_boss_arena(player_count: int = 1) -> void:
	print("👹 Transitioning to boss arena...")
	
	level_transitioning.emit()
	
	# Clear current level
	_cleanup_level()
	
	# Wait for animation
	await get_tree().create_timer(config.transition_duration).timeout
	
	# Generate boss arena
	generate_boss_arena(player_count)
	
	level_loaded.emit()

# ==================== CLEANUP ====================

func _cleanup_level() -> void:
	# Clear destructibles
	for obj in destructible_objects:
		if is_instance_valid(obj):
			obj.queue_free()
	destructible_objects.clear()
	
	# Clear tilemap
	#  Buscar TileMapLayer generado
	var tilemap = get_node_or_null("GeneratedTileMapLayer")
	if not tilemap and navigation_region:
		tilemap = navigation_region.get_node_or_null("GeneratedTileMapLayer")
		
	if tilemap:
		tilemap.queue_free()
	
	current_level.clear()

# ==================== GETTERS ====================

func get_level_dimensions() -> Vector2i:
	return config.get_level_dimensions(current_player_count)

func get_level_seed() -> int:
	return level_seed

func is_valid_spawn_position(pos: Vector2) -> bool:
	var spawn_area = config.spawn_safety_radius
	return pos.length() > spawn_area

func get_destructibles_in_range(center: Vector2, range_dist: float) -> Array[DestructibleObject]:
	var result: Array[DestructibleObject] = []
	
	for obj in destructible_objects:
		if is_instance_valid(obj):
			if center.distance_to(obj.global_position) <= range_dist:
				result.append(obj)
	
	return result

# ==================== DEBUG ====================

func print_level_info() -> void:
	print("═══════════════════════════════════════")
	print("📊 Level Information")
	print("  Theme: ", config.theme_name)
	print("  Seed: ", level_seed)
	print("  Dimensions: ", get_level_dimensions())
	print("  Size (px): ", config.get_level_size_pixels(current_player_count))
	print("  Destructibles: ", destructible_objects.size())
	print("  Is Boss: ", is_boss_level)
	print("═══════════════════════════════════════")
