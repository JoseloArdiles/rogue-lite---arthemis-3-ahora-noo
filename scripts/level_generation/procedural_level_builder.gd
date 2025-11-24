extends Node
class_name ProceduralLevelBuilder

## Procedural terrain generation using multiple algorithms
## Supports Perlin Noise, Cellular Automata, and Grid-based generation

# ==================== GENERATION ====================

## Main generation function
func generate_terrain(width: int, height: int, config: LevelGeneratorConfig) -> Array:
	match config.generation_method:
		LevelGeneratorConfig.GenerationMethod.NOISE:
			return _generate_noise_terrain(width, height, config)
		
		LevelGeneratorConfig.GenerationMethod.CELLULAR_AUTOMATA:
			return _generate_cellular_automata_terrain(width, height, config)
		
		LevelGeneratorConfig.GenerationMethod.GRID_BASED:
			return _generate_grid_based_terrain(width, height, config)
		
		_:
			return _generate_grid_based_terrain(width, height, config)

# ==================== PERLIN NOISE GENERATION ====================

func _generate_noise_terrain(width: int, height: int, config: LevelGeneratorConfig) -> Array:
	var terrain: Array = []
	var noise = FastNoiseLite.new()
	noise.seed = randi()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 1.0 / config.noise_scale
	
	# Generate terrain
	for y in range(height):
		for x in range(width):
			var noise_value = noise.get_noise_2d(x, y)
			noise_value = (noise_value + 1.0) / 2.0  # Normalize to 0-1
			
			var tile_type = 0
			
			# Border walls
			if x == 0 or x == width - 1 or y == 0 or y == height - 1:
				tile_type = 1
			# Noise-based terrain
			elif noise_value > config.noise_threshold:
				tile_type = 1  # Wall
			else:
				tile_type = 0  # Floor
			
			terrain.append(tile_type)
	
	# Post-process: smooth
	terrain = _smooth_terrain(terrain, width, height)
	
	return terrain

# ==================== CELLULAR AUTOMATA ====================

func _generate_cellular_automata_terrain(width: int, height: int, config: LevelGeneratorConfig) -> Array:
	# Initialize random
	var terrain: Array = []
	for _i in range(width * height):
		terrain.append(1 if randf() > 0.45 else 0)
	
	# Iterations
	for _iteration in range(config.cellular_automata_iterations):
		terrain = _cellular_automata_step(terrain, width, height, config)
	
	# Ensure borders are walls
	for y in range(height):
		for x in range(width):
			if x == 0 or x == width - 1 or y == 0 or y == height - 1:
				terrain[x + y * width] = 1
	
	return terrain

func _cellular_automata_step(terrain: Array, width: int, height: int, config: LevelGeneratorConfig) -> Array:
	var new_terrain: Array = []
	new_terrain.resize(terrain.size())
	
	for y in range(height):
		for x in range(width):
			var neighbors = _count_neighbors(terrain, x, y, width, height)
			var current = terrain[x + y * width]
			
			if current == 1:  # Wall
				if neighbors < config.cellular_automata_death_limit:
					new_terrain[x + y * width] = 0  # Dies
				else:
					new_terrain[x + y * width] = 1
			else:  # Floor
				if neighbors > config.cellular_automata_birth_limit:
					new_terrain[x + y * width] = 1  # Birth
				else:
					new_terrain[x + y * width] = 0
	
	return new_terrain

func _count_neighbors(terrain: Array, x: int, y: int, width: int, height: int) -> int:
	var count = 0
	
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			
			var nx = x + dx
			var ny = y + dy
			
			if nx >= 0 and nx < width and ny >= 0 and ny < height:
				if terrain[nx + ny * width] == 1:
					count += 1
			else:
				count += 1  # Treat out of bounds as walls
	
	return count

# ==================== GRID-BASED ====================

func _generate_grid_based_terrain(width: int, height: int, _config: LevelGeneratorConfig) -> Array:
	var terrain: Array = []
	
	# Simple grid: borders are walls, rest is floor
	for y in range(height):
		for x in range(width):
			var tile_type = 0
			
			# Thick border
			if x < 3 or x >= width - 3 or y < 3 or y >= height - 3:
				tile_type = 1  # Wall
			
			terrain.append(tile_type)
	
	return terrain

# ==================== POST-PROCESSING ====================

func _smooth_terrain(terrain: Array, width: int, height: int) -> Array:
	var smoothed = terrain.duplicate()
	
	# Simple smoothing: replace isolated tiles
	for y in range(1, height - 1):
		for x in range(1, width - 1):
			var _current = terrain[x + y * width]
			var neighbors = _count_different_neighbors(terrain, x, y, width, height)
			
			# If different from most neighbors, change to majority
			if neighbors >= 7:
				var majority = _get_majority_neighbor(terrain, x, y, width, height)
				smoothed[x + y * width] = majority
	
	return smoothed

func _count_different_neighbors(terrain: Array, x: int, y: int, width: int, height: int) -> int:
	var current = terrain[x + y * width]
	var count = 0
	
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			
			var nx = x + dx
			var ny = y + dy
			
			if nx >= 0 and nx < width and ny >= 0 and ny < height:
				if terrain[nx + ny * width] != current:
					count += 1
	
	return count

func _get_majority_neighbor(terrain: Array, x: int, y: int, width: int, height: int) -> int:
	var wall_count = 0
	var floor_count = 0
	
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			
			var nx = x + dx
			var ny = y + dy
			
			if nx >= 0 and nx < width and ny >= 0 and ny < height:
				if terrain[nx + ny * width] == 1:
					wall_count += 1
				else:
					floor_count += 1
	
	return 1 if wall_count > floor_count else 0

# ==================== UTILITIES ====================

## Create open path between two points
func create_path(terrain: Array, start: Vector2i, end: Vector2i, width: int, height: int) -> void:
	# Simple line carving
	var current = start
	
	while current != end:
		if current.x < end.x:
			current.x += 1
		elif current.x > end.x:
			current.x -= 1
		elif current.y < end.y:
			current.y += 1
		elif current.y > end.y:
			current.y -= 1
		
		if current.x > 0 and current.x < width - 1 and current.y > 0 and current.y < height - 1:
			# Carve path (3x3 area)
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var x = current.x + dx
					var y = current.y + dy
					if x >= 0 and x < width and y >= 0 and y < height:
						terrain[x + y * width] = 0

## Find large open area (for spawn/safe zone)
func find_open_area(terrain: Array, width: int, height: int, min_size: int = 50) -> Vector2i:
	var best_pos = Vector2i(width / 2, height / 2)
	var best_score = 0
	
	for y in range(min_size, height - min_size, 10):
		for x in range(min_size, width - min_size, 10):
			var score = _count_open_tiles_around(terrain, x, y, width, height, 30)
			
			if score > best_score:
				best_score = score
				best_pos = Vector2i(x, y)
	
	return best_pos

func _count_open_tiles_around(terrain: Array, x: int, y: int, width: int, height: int, radius: int) -> int:
	var count = 0
	
	for dx in range(-radius, radius):
		for dy in range(-radius, radius):
			var nx = x + dx
			var ny = y + dy
			
			if nx >= 0 and nx < width and ny >= 0 and ny < height:
				if terrain[nx + ny * width] == 0:
					count += 1
	
	return count

## Convert terrain array to visual (for debugging)
func terrain_to_image(terrain: Array, width: int, height: int, config: LevelGeneratorConfig) -> Image:
	var image = Image.create(width, height, false, Image.FORMAT_RGB8)
	
	for y in range(height):
		for x in range(width):
			var tile_type = terrain[x + y * width]
			var color = Color.BLACK
			
			match tile_type:
				0:  # Floor
					color = config.placeholder_floor_color
				1:  # Wall
					color = config.placeholder_wall_color
				2:  # Obstacle
					color = config.placeholder_obstacle_color
				3:  # Safe zone
					color = config.placeholder_safe_zone_color
			
			image.set_pixel(x, y, color)
	
	return image
