extends Node2D
class_name LevelGenerator

## Main orchestrator for procedural level generation
## ✨ ACTUALIZADO: Integración con OfficeLayoutGenerator

# ==================== REFERENCES ====================

@export var config: LevelGeneratorConfig = null
@onready var navigation_region: NavigationRegion2D = get_node_or_null("NavigationRegion2D")

# ==================== INTERNAL COMPONENTS ====================

var builder: ProceduralLevelBuilder = null
var transition_manager: LevelTransitionManager = null
var terrain_theme: TerrainTheme = null
var boss_arena_generator: BossArenaGenerator = null

## ✨ NUEVO: Generador de layouts de oficina
var office_layout_generator: OfficeLayoutGenerator = null

# ==================== STATE ====================

var current_level: Dictionary = {}
var current_player_count: int = 1
var is_boss_level: bool = false
var destructible_objects: Array[DestructibleObject] = []
var level_seed: int = 0

## ✨ NUEVO: Layout actual generado
var current_office_layout: OfficeLayoutGenerator.GeneratedLayout = null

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
	
	## ✨ NUEVO: Crear generador de office layout
	office_layout_generator = OfficeLayoutGenerator.new()
	
	add_child(builder)
	add_child(transition_manager)
	add_child(terrain_theme)
	add_child(boss_arena_generator)
	add_child(office_layout_generator)
	
	print("✅ LevelGenerator initialized with config: ", config.theme_name)
	config.print_config_summary()

# ==================== GENERATION ====================

## Generate a complete level
func generate_level(player_count: int = 1, difficulty: int = 1, force_seed: int = -1) -> Dictionary:
	print("╔════════════════════════════════════════════╗")
	print("║  🎮 Generating Level                      ║")
	print("╚════════════════════════════════════════════╝")
	print("  Players: ", player_count)
	print("  Difficulty: ", difficulty)
	
	current_player_count = player_count
	
	# Setup seeding
	if config.use_seeding:
		if force_seed >= 0:
			level_seed = force_seed
		else:
			level_seed = randi()
		seed(level_seed)
		print("  Seed: ", level_seed)
	
	# ✨ NUEVO: Decidir qué método de generación usar
	if config.should_use_office_layout():
		return _generate_office_layout_level(player_count, difficulty)
	else:
		return _generate_procedural_level(player_count, difficulty)

## ✨ NUEVO: Generar nivel usando office layout realista
func _generate_office_layout_level(player_count: int, difficulty: int) -> Dictionary:
	print("  ├─ Using OFFICE LAYOUT generation")
	
	# Generar layout de oficina
	current_office_layout = office_layout_generator.generate_office_layout(config)
	
	# Convertir layout a TileMap
	var tilemap = _create_tilemap_from_office_layout(current_office_layout)
	
	# Instanciar muebles destructibles
	_spawn_office_furniture(current_office_layout)
	
	# Actualizar navegación
	if config.auto_generate_navigation:
		_update_navigation_region()
	
	# Store level data
	current_level = {
		"terrain": office_layout_generator.layout_to_tile_array(current_office_layout),
		"dimensions": Vector2i(current_office_layout.width, current_office_layout.height),
		"difficulty": difficulty,
		"seed": level_seed,
		"tilemap": tilemap,
		"player_count": player_count,
		"spawn_points": current_office_layout.spawn_points,
		"light_points": current_office_layout.light_points,
		"is_office_layout": true
	}
	
	level_generated.emit()
	print("✅ Office layout level generated successfully")
	return current_level

## Generar nivel usando método antiguo (compatibilidad)
func _generate_procedural_level(player_count: int, difficulty: int) -> Dictionary:
	print("  ├─ Using PROCEDURAL generation (legacy)")
	
	# Get dimensions
	var dims = config.get_level_dimensions(player_count)
	
	# Generate terrain
	var terrain_data = builder.generate_terrain(
		dims.x,
		dims.y,
		config
	)
	
	# Create TileMap
	var tilemap = _create_tilemap_legacy(terrain_data, dims)
	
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
		"player_count": player_count,
		"is_office_layout": false
	}
	
	level_generated.emit()
	print("✅ Level generated successfully")
	return current_level

## Generate boss arena
func generate_boss_arena(player_count: int = 1) -> Dictionary:
	print("╔════════════════════════════════════════════╗")
	print("║  👹 Generating Boss Arena                 ║")
	print("╚════════════════════════════════════════════╝")
	print("  Players: ", player_count)
	
	is_boss_level = true
	current_player_count = player_count
	
	var config_boss = config.duplicate_config()
	config_boss.is_boss_arena = true
	
	var arena_data = boss_arena_generator.generate_arena(
		config_boss,
		player_count
	)
	
	# Create arena TileMap
	var tilemap = _create_tilemap_legacy(arena_data["terrain"], arena_data["dimensions"])
	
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
	print("✅ Boss arena generated")
	return current_level

# ==================== ✨ TILEMAP CREATION (OFFICE LAYOUT) ====================

func _create_tilemap_from_office_layout(layout: OfficeLayoutGenerator.GeneratedLayout) -> TileMapLayer:
	print("  ├─ Creating TileMapLayer from office layout...")
	
	var tilemap = TileMapLayer.new()
	tilemap.name = "GeneratedTileMapLayer"
	tilemap.z_index = 0
	
	# Set tileset
	if config.use_tileset and config.tileset:
		tilemap.tile_set = config.tileset
		print("    └─ Using configured TileSet")
	else:
		push_warning("No TileSet configured! Level will be invisible")
	
	# Fill tilemap from layout
	for y in range(layout.height):
		for x in range(layout.width):
			var cell = layout.get_cell(x, y)
			if cell and cell.tile_id >= 0:
				# TileMapLayer usa set_cell(coords, source_id, atlas_coords)
				tilemap.set_cell(Vector2i(x, y), 0, Vector2i(cell.tile_id, 0))
	
	# ✨ Configurar collision layers del TileSet
	if config.auto_setup_collisions and tilemap.tile_set:
		_setup_tileset_collisions(tilemap.tile_set)
	
	# Add to scene
	if navigation_region:
		navigation_region.add_child(tilemap)
	else:
		add_child(tilemap)
	
	print("    └─ TileMapLayer created with ", layout.width * layout.height, " cells")
	return tilemap

func _setup_tileset_collisions(tileset: TileSet) -> void:
	"""Configurar collision layers del TileSet según Constants.gd"""
	
	# Asegurar que hay al menos una physics layer
	if tileset.get_physics_layers_count() == 0:
		tileset.add_physics_layer()
	
	var physics_layer_id = 0
	
	# Configurar para que las tiles de "WORLD" colisionen correctamente
	tileset.set_physics_layer_collision_layer(physics_layer_id, constants.LAYERS.WORLD)
	tileset.set_physics_layer_collision_mask(physics_layer_id, 
		constants.LAYERS.PLAYERS | constants.LAYERS.ENEMIES | constants.LAYERS.PROJECTILES
	)
	
	print("    └─ TileSet collisions configured")
	print("      ├─ Layer: ", constants.LAYERS.WORLD)
	print("      └─ Mask: ", constants.LAYERS.PLAYERS | constants.LAYERS.ENEMIES | constants.LAYERS.PROJECTILES)

# ==================== ✨ FURNITURE SPAWNING ====================

func _spawn_office_furniture(layout: OfficeLayoutGenerator.GeneratedLayout) -> void:
	print("  ├─ Spawning office furniture...")
	
	var furniture_list = layout.furniture_objects
	var spawned_count = 0
	
	for furniture_data in furniture_list:
		var pos = furniture_data["position"]
		var scene_path = furniture_data["scene"]
		var rotation_rad = furniture_data.get("rotation", 0.0)
		
		# Convertir de tile coords a world coords
		var world_pos = Vector2(pos.x * config.tile_size, pos.y * config.tile_size)
		
		var obj = _create_furniture_object(scene_path, world_pos, rotation_rad)
		if obj:
			spawned_count += 1
	
	print("    └─ Spawned ", spawned_count, " furniture objects")

func _create_furniture_object(scene_path: String, pos: Vector2, rotation_rad: float) -> DestructibleObject:
	"""Crear objeto destructible desde escena o factory"""
	
	var obj: DestructibleObject = null
	
	# Intentar cargar escena
	if ResourceLoader.exists(scene_path):
		var scene = load(scene_path)
		if scene:
			obj = scene.instantiate()
	
	# Fallback: crear objeto genérico
	if not obj:
		# Determinar tipo según el path
		if "mesa" in scene_path or "desk" in scene_path:
			obj = DestructibleObject.create_desk(pos, rad_to_deg(rotation_rad))
		elif "silla" in scene_path or "chair" in scene_path:
			obj = DestructibleObject.create_chair(pos, rad_to_deg(rotation_rad))
		elif "puerta" in scene_path or "door" in scene_path:
			obj = DestructibleObject.create_door(pos, abs(rotation_rad) < PI/4)
		else:
			# Genérico
			obj = DestructibleObject.new()
	
	if obj:
		obj.global_position = pos
		obj.rotation = rotation_rad
		add_child(obj)
		destructible_objects.append(obj)
		
		if obj.has_signal("destroyed"):
			obj.destroyed.connect(func(): destructible_destroyed.emit(obj))
	
	return obj

# ==================== ✨ NAVIGATION REGION ====================

func _update_navigation_region() -> void:
	if not navigation_region:
		print("  ⚠️ No NavigationRegion2D found, skipping navigation update")
		return
	
	print("  ├─ Updating NavigationRegion2D...")
	
	if config.update_existing_navigation:
		# Opción 1: Actualizar NavigationPolygon existente
		await get_tree().process_frame
		navigation_region.bake_navigation_polygon()
		print("    └─ Navigation polygon baked")
	else:
		# Opción 2: Generar nuevo NavigationPolygon desde cero
		_generate_navigation_polygon()

func _generate_navigation_polygon() -> void:
	"""Generar NavigationPolygon automáticamente desde el layout"""
	
	if not current_office_layout:
		return
	
	var nav_poly = NavigationPolygon.new()
	
	# Crear un polígono grande que cubra toda el área navegable
	var outline = PackedVector2Array()
	
	var margin = config.navigation_margin
	var width = current_office_layout.width * config.tile_size - margin * 2
	var height = current_office_layout.height * config.tile_size - margin * 2
	
	outline.append(Vector2(margin, margin))
	outline.append(Vector2(width, margin))
	outline.append(Vector2(width, height))
	outline.append(Vector2(margin, height))
	
	nav_poly.add_outline(outline)
	
	# TODO: Agregar polígonos de obstáculos (paredes, muebles) como "holes"
	# Esto requiere detectar áreas no navegables del layout
	
	navigation_region.navigation_polygon = nav_poly
	navigation_region.bake_navigation_polygon()
	
	print("    └─ Navigation polygon generated")

# ==================== TILEMAP CREATION (LEGACY) ====================

func _create_tilemap_legacy(terrain_data: Array, dimensions: Vector2i) -> TileMapLayer:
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
				tilemap.set_cell(Vector2i(x, y), 0, Vector2i(tile_id, 0))
	
	# Add to scene
	if navigation_region:
		navigation_region.add_child(tilemap)
	else:
		add_child(tilemap)
	
	return tilemap

func _get_tile_id(tile_type: int) -> int:
	match tile_type:
		0:  # Floor
			return config.floor_tile_id
		1:  # Wall
			return config.wall_tile_id
		2:  # Obstacle
			return config.obstacle_tile_id
		_:
			return -1

# ==================== PLACEMENT (LEGACY) ====================

func _place_safe_zones(terrain_data: Array, dimensions: Vector2i) -> void:
	if not config.enable_safe_zones:
		return
	
	var count = config.safe_zone_count
	
	for i in range(count):
		var pos = Vector2(randf_range(50, dimensions.x - 50), randf_range(50, dimensions.y - 50))
		
		for dx in range(-config.safe_zone_radius, config.safe_zone_radius):
			for dy in range(-config.safe_zone_radius, config.safe_zone_radius):
				var x = int(pos.x + dx)
				var y = int(pos.y + dy)
				
				if x >= 0 and x < dimensions.x and y >= 0 and y < dimensions.y:
					if randf() < 0.1:
						terrain_data[x + y * dimensions.x] = 3

func _place_obstacles(terrain_data: Array, dimensions: Vector2i) -> void:
	if not config.enable_obstacles:
		return
	
	var obstacle_count = int(dimensions.x * dimensions.y * config.obstacle_density * config.obstacle_multiplier)
	
	for _i in range(obstacle_count):
		var x = randi() % dimensions.x
		var y = randi() % dimensions.y
		
		if terrain_data[x + y * dimensions.x] == 0:
			terrain_data[x + y * dimensions.x] = 2

func _place_destructibles(_terrain_data: Array, dimensions: Vector2i) -> void:
	if not config.enable_destructibles:
		return
	
	var cluster_count = randi_range(config.destructible_min_clusters, config.destructible_max_clusters)
	
	for _i in range(cluster_count):
		var cluster_center = Vector2(
			randf_range(50, dimensions.x - 50) * config.tile_size,
			randf_range(50, dimensions.y - 50) * config.tile_size
		)
		
		for _j in range(config.destructibles_per_cluster):
			var offset = Vector2(
				randf_range(-config.destructible_cluster_radius, config.destructible_cluster_radius),
				randf_range(-config.destructible_cluster_radius, config.destructible_cluster_radius)
			)
			
			var pos = cluster_center + offset
			_create_destructible_at(pos)

func _create_destructible_at(pos: Vector2) -> void:
	"""
	✨ FIXED: Usar factory methods en lugar de cargar escenas
	Esto elimina la dependencia de archivos .tscn externos
	"""
	
	# Determinar tipo aleatorio de objeto
	var object_type = randi() % 3
	var obj: DestructibleObject = null
	
	match object_type:
		0:  # Mesa/Desk
			obj = DestructibleObject.create_desk(pos, randf_range(0, 360))
		1:  # Silla/Chair
			obj = DestructibleObject.create_chair(pos, randf_range(0, 360))
		2:  # Puerta/Door
			obj = DestructibleObject.create_door(pos, randf() > 0.5)
	
	if obj:
		add_child(obj)
		destructible_objects.append(obj)
		
		if obj.has_signal("destroyed"):
			obj.destroyed.connect(func(): destructible_destroyed.emit(obj))
		
		print("  ├─ Created ", obj.object_type, " at ", pos)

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
	_cleanup_level()
	
	await get_tree().create_timer(config.transition_duration).timeout
	
	generate_level(player_count, next_difficulty)
	level_loaded.emit()

func transition_to_boss_arena(player_count: int = 1) -> void:
	print("👹 Transitioning to boss arena...")
	
	level_transitioning.emit()
	_cleanup_level()
	
	await get_tree().create_timer(config.transition_duration).timeout
	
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
	var tilemap = get_node_or_null("GeneratedTileMapLayer")
	if not tilemap and navigation_region:
		tilemap = navigation_region.get_node_or_null("GeneratedTileMapLayer")
	
	if tilemap:
		tilemap.queue_free()
	
	current_level.clear()
	current_office_layout = null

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

## ✨ NUEVO: Obtener spawn points del layout actual
func get_spawn_points() -> Array[Vector2i]:
	if current_office_layout:
		return current_office_layout.spawn_points
	return []

## ✨ NUEVO: Obtener light points del layout actual
func get_light_points() -> Array[Vector2i]:
	if current_office_layout:
		return current_office_layout.light_points
	return []

# ==================== DEBUG ====================

func print_level_info() -> void:
	print("╔════════════════════════════════════════════╗")
	print("║  📊 Level Information                     ║")
	print("╚════════════════════════════════════════════╝")
	print("  Theme: ", config.theme_name)
	print("  Seed: ", level_seed)
	print("  Dimensions: ", get_level_dimensions())
	print("  Size (px): ", config.get_level_size_pixels(current_player_count))
	print("  Destructibles: ", destructible_objects.size())
	print("  Is Boss: ", is_boss_level)
	print("  Office Layout: ", current_office_layout != null)
	if current_office_layout:
		print("    └─ Spawn points: ", current_office_layout.spawn_points.size())
		print("    └─ Light points: ", current_office_layout.light_points.size())
		print("    └─ Rooms: ", current_office_layout.rooms.size())
	print("════════════════════════════════════════════")
