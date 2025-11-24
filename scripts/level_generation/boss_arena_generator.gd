extends Node
class_name BossArenaGenerator

## Specialized arena generation for boss fights
## Creates compact circular arenas with strategic cover

# ==================== GENERATION ====================

## Generate boss arena
func generate_arena(config: LevelGeneratorConfig, player_count: int = 1) -> Dictionary:
	print("👹 Generating boss arena...")
	
	# Arena dimensions
	var arena_width = config.boss_arena_width
	var arena_height = config.boss_arena_height
	
	# Create basic arena terrain
	var terrain = _create_arena_terrain(arena_width, arena_height, config)
	
	# Calculate cover positions
	var cover_positions = _calculate_cover_positions(
		Vector2(arena_width, arena_height),
		config
	)
	
	return {
		"terrain": terrain,
		# Se utiliza 'div' (división entera) en lugar de '/' para calcular el número de baldosas
		# para Vector2i. Esto resuelve el warning de 'INTEGER_DIVISION' al especificar que
		# la parte decimal de la división debe ser descartada explícitamente.
		"dimensions": Vector2i(arena_width / config.tile_size, arena_height / config.tile_size),
		"cover_positions": cover_positions,
		"center": Vector2(arena_width / 2.0, arena_height / 2.0),
		"player_spawn_positions": _calculate_spawn_positions(Vector2(arena_width, arena_height), player_count)
	}

# ==================== TERRAIN CREATION ====================

func _create_arena_terrain(width: int, height: int, config: LevelGeneratorConfig) -> Array:
	var terrain: Array = []
	var tile_size = config.tile_size
	
	# Usar 'int()' para hacer la división entera explícita y suprimir el warning/error.
	var cols: int = int(width / tile_size)
	var rows: int = int(height / tile_size)
	
	# Mantenemos 2.0 para obtener un centro de Vector2 preciso (flotante)
	var center = Vector2(cols / 2.0, rows / 2.0)
	
	var radius = config.boss_arena_radius / tile_size
	
	print("  Arena size: ", cols, "x", rows, " tiles")
	print("  Center: ", center)
	print("  Radius: ", radius)
	

	
	# Generate circular arena
	for y in range(rows):
		for x in range(cols):
			var distance = center.distance_to(Vector2(x, y))
			var tile_type = 0
			
			if distance > radius:
				# Outside arena - walls
				tile_type = 1
			elif distance > radius - 2:
				# Arena border
				tile_type = 1 if randf() > 0.3 else 0
			else:
				# Open arena floor
				tile_type = 0
			
			terrain.append(tile_type)
	
	return terrain

# ==================== COVER PLACEMENT ====================

func _calculate_cover_positions(arena_size: Vector2, config: LevelGeneratorConfig) -> Array:
	var cover_positions: Array = []
	var _center = arena_size / 2.0
	var radius = config.boss_arena_radius * 0.6
	
	# Place cover (mesas) in a circle around boss
	var cover_count = randi_range(4, 8)
	
	print("  Placing ", cover_count, " cover pieces")
	
	for i in range(cover_count):
		var angle = (TAU / cover_count) * i + randf_range(-0.2, 0.2)
		var distance = radius + randf_range(-50, 50)
		
		var pos = Vector2(
			cos(angle) * distance,
			sin(angle) * distance
		)
		
		cover_positions.append(pos)
	
	# Add central cover
	if randf() > 0.5:
		cover_positions.append(Vector2(50, 0))
		cover_positions.append(Vector2(-50, 0))
	
	return cover_positions

# ==================== SPAWN POSITIONS ====================

func _calculate_spawn_positions(arena_size: Vector2, player_count: int) -> Array:
	var spawn_positions: Array = []
	var center = arena_size / 2.0
	
	match player_count:
		1:
			spawn_positions.append(center - Vector2(0, 100))
		
		2:
			spawn_positions.append(center - Vector2(100, 100))
			spawn_positions.append(center + Vector2(100, -100))
		
		3:
			spawn_positions.append(center - Vector2(0, 120))
			spawn_positions.append(center - Vector2(100, 60))
			spawn_positions.append(center + Vector2(100, -60))
		
		4:
			spawn_positions.append(center - Vector2(100, 100))
			spawn_positions.append(center + Vector2(100, -100))
			spawn_positions.append(center - Vector2(100, 100))
			spawn_positions.append(center + Vector2(100, -100))
	
	return spawn_positions

# ==================== ARENA MODIFIERS ====================

## Create smaller, harder boss arena
func create_hard_variant(config: LevelGeneratorConfig) -> LevelGeneratorConfig:
	var variant = config.duplicate_config()
	
	variant.boss_arena_radius *= 0.8# Smaller
	variant.boss_arena_cover_density *= 1.5# More cover
	variant.boss_arena_width = int(config.boss_arena_width * 0.8)
	variant.boss_arena_height = int(config.boss_arena_height * 0.8)
	
	return variant

## Create larger arena with less cover (easier movement)
func create_easy_variant(config: LevelGeneratorConfig) -> LevelGeneratorConfig:
	var variant = config.duplicate_config()
	
	variant.boss_arena_radius *= 1.2# Larger
	variant.boss_arena_cover_density *= 0.7# Less cover
	variant.boss_arena_width = int(config.boss_arena_width * 1.2)
	variant.boss_arena_height = int(config.boss_arena_height * 1.2)
	
	return variant

# ==================== SIEGE ARENA ====================

## Create fortified arena for difficult boss fight
func create_siege_arena(config: LevelGeneratorConfig, player_count: int = 1) -> Dictionary:
	var arena = generate_arena(config, player_count)
	
	# Add walls for strategy
	var siege_terrain = arena["terrain"]
	var cols = arena["dimensions"].x
	var rows = arena["dimensions"].y
	
	# Add internal structures
	_add_siege_structures(siege_terrain, cols, rows)
	
	arena["terrain"] = siege_terrain
	
	return arena

func _add_siege_structures(terrain: Array, cols: int, rows: int) -> void:
	var center_x = cols / 2
	var center_y = rows / 2
	
	# Create cross-shaped walls
	for i in range(-5, 6):
		# Horizontal
		if 0 <= center_x + i < cols:
			terrain[(center_x + i) + center_y * cols] = 2# Obstacle
		
		# Vertical
		if 0 <= center_y + i < rows:
			terrain[center_x + (center_y + i) * cols] = 2# Obstacle

# ==================== UTILITIES ====================

## Get recommended player count for arena
func get_recommended_player_count() -> int:
	return 1

## Check if arena is playable
func validate_arena(arena: Dictionary) -> bool:
	if not arena.has("terrain"):
		return false
	
	if not arena.has("dimensions"):
		return false
	
	if arena["terrain"].size() == 0:
		return false
	
	return true

## Generate arena preview image
func generate_arena_preview(config: LevelGeneratorConfig) -> Image:
	var arena = generate_arena(config, 1)
	var terrain = arena["terrain"]
	var dims = arena["dimensions"]
	
	var image = Image.create(dims.x, dims.y, false, Image.FORMAT_RGB8)
	
	for y in range(dims.y):
		for x in range(dims.x):
			var tile_type = terrain[x + y * dims.x]
			var color = Color.BLACK
			
			match tile_type:
				0:# Floor
					color = Color(0.7, 0.7, 0.7)
				1:# Wall
					color = Color(0.3, 0.3, 0.3)
				2:# Obstacle
					color = Color(0.5, 0.5, 0.5)
			
			image.set_pixel(x, y, color)
	
	return image

# ==================== DEBUG ====================

func print_arena_info(arena: Dictionary) -> void:
	print("═══════════════════════════════════════")
	print("👹 Boss Arena Info")
	print("  Dimensions: ", arena["dimensions"], " tiles")
	print("  Cover positions: ", arena["cover_positions"].size())
	print("  Spawn points: ", arena["player_spawn_positions"].size())
	print("═══════════════════════════════════════")
