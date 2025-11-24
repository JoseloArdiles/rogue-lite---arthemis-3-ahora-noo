extends Node
class_name LevelPresets

## Collection of preset level configurations for quick setup

# ==================== PRESETS ====================

## Create Easy difficulty preset
static func create_easy_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.difficulty_level = 1
	config.generation_method = LevelGeneratorConfig.GenerationMethod.NOISE
	config.noise_threshold = 0.5
	
	config.enable_safe_zones = true
	config.safe_zone_count = 2
	config.safe_zone_radius = 200.0
	
	config.enable_obstacles = true
	config.obstacle_density = 0.08
	
	config.enable_destructibles = true
	config.destructible_density = 0.05
	
	config.enemy_spawn_multiplier = 0.7
	config.theme_name = "office"
	
	return config

## Create Medium difficulty preset
static func create_medium_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.difficulty_level = 2
	config.generation_method = LevelGeneratorConfig.GenerationMethod.NOISE
	config.noise_threshold = 0.45
	
	config.enable_safe_zones = true
	config.safe_zone_count = 1
	config.safe_zone_radius = 150.0
	
	config.enable_obstacles = true
	config.obstacle_density = 0.15
	
	config.enable_destructibles = true
	config.destructible_density = 0.08
	
	config.enemy_spawn_multiplier = 1.0
	config.theme_name = "office"
	
	return config

## Create Hard difficulty preset
static func create_hard_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.difficulty_level = 3
	config.generation_method = LevelGeneratorConfig.GenerationMethod.CELLULAR_AUTOMATA
	config.cellular_automata_iterations = 5
	
	config.enable_safe_zones = false
	config.enable_obstacles = true
	config.obstacle_density = 0.25
	
	config.enable_destructibles = true
	config.destructible_density = 0.12
	
	config.enemy_spawn_multiplier = 1.3
	config.theme_name = "office"
	
	return config

## Create Boss Arena preset
static func create_boss_arena_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.is_boss_arena = true
	config.boss_arena_width = 400
	config.boss_arena_height = 300
	config.boss_arena_radius = 300.0
	config.boss_arena_cover_density = 0.12
	
	config.enable_level_transitions = false
	config.enable_obstacles = false
	config.enable_destructibles = true
	
	config.theme_name = "office"
	
	return config

## Create Cellular Automata preset (maze-like)
static func create_cellular_automata_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.generation_method = LevelGeneratorConfig.GenerationMethod.CELLULAR_AUTOMATA
	config.cellular_automata_iterations = 4
	config.cellular_automata_death_limit = 3
	config.cellular_automata_birth_limit = 4
	
	config.enable_safe_zones = true
	config.enable_obstacles = true
	config.obstacle_density = 0.1
	
	return config

## Create Grid-based preset (organized)
static func create_grid_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.generation_method = LevelGeneratorConfig.GenerationMethod.GRID_BASED
	config.enable_safe_zones = true
	config.safe_zone_count = 2
	
	config.enable_obstacles = true
	config.obstacle_density = 0.12
	
	return config

## Create Warehouse theme preset
static func create_warehouse_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.theme_name = "warehouse"
	config.primary_color = Color(0.4, 0.4, 0.4)
	config.secondary_color = Color(0.3, 0.3, 0.3)
	config.accent_color = Color(0.6, 0.6, 0.6)
	
	config.obstacle_density = 0.2
	config.destructible_density = 0.1
	
	return config

## Create Neon theme preset
static func create_neon_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.theme_name = "neon"
	config.primary_color = Color(0.0, 1.0, 1.0)
	config.secondary_color = Color(1.0, 0.0, 1.0)
	config.accent_color = Color(0.0, 1.0, 1.0)
	config.enable_color_overlay = true
	config.color_overlay_strength = 0.5
	
	return config

## Create Laboratory theme preset
static func create_lab_preset() -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.theme_name = "lab"
	config.primary_color = Color(0.85, 0.85, 0.88)
	config.secondary_color = Color(0.6, 0.6, 0.65)
	config.accent_color = Color(0.9, 0.9, 0.95)
	
	config.enable_obstacles = true
	config.obstacle_density = 0.08
	
	return config

## Create multiplayer scaling preset
static func create_multiplayer_preset(player_count: int) -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	config.scale_by_player_count = true
	config.scale_multiplier = 1.2
	
	# Adjust difficulty
	var difficulty = clampi(player_count, 1, 3)
	config.difficulty_level = difficulty
	config.enemy_spawn_multiplier = 0.8 + (0.3 * difficulty)
	
	return config

# ==================== PRESET LIBRARY ====================

static func get_all_difficulty_presets() -> Dictionary:
	return {
		"easy": create_easy_preset(),
		"medium": create_medium_preset(),
		"hard": create_hard_preset()
	}

static func get_all_generation_presets() -> Dictionary:
	return {
		"noise": LevelGeneratorConfig.new(),
		"cellular": create_cellular_automata_preset(),
		"grid": create_grid_preset()
	}

static func get_all_theme_presets() -> Dictionary:
	return {
		"office": LevelGeneratorConfig.new(),
		"warehouse": create_warehouse_preset(),
		"neon": create_neon_preset(),
		"lab": create_lab_preset()
	}

static func get_all_presets() -> Dictionary:
	return {
		"difficulty": get_all_difficulty_presets(),
		"generation": get_all_generation_presets(),
		"themes": get_all_theme_presets(),
		"boss_arena": create_boss_arena_preset()
	}

# ==================== PRESET APPLICATION ====================

## Apply preset to config
static func apply_preset(config: LevelGeneratorConfig, preset: LevelGeneratorConfig) -> void:
	for property in preset.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE:
			config.set(property.name, preset.get(property.name))

## Create modified preset
static func create_custom_preset(base_preset: String, modifications: Dictionary) -> LevelGeneratorConfig:
	var config = LevelGeneratorConfig.new()
	
	# Load base preset
	match base_preset:
		"easy":
			config = create_easy_preset()
		"medium":
			config = create_medium_preset()
		"hard":
			config = create_hard_preset()
		"boss":
			config = create_boss_arena_preset()
		_:
			config = create_medium_preset()
	
	# Apply modifications
	for key in modifications:
		if config.has_meta(key) or key in config:
			config.set(key, modifications[key])
	
	return config

# ==================== SAVE/LOAD ====================

## Save preset to file
static func save_preset(config: LevelGeneratorConfig, filename: String) -> bool:
	var path = "user://presets/" + filename + ".tres"
	
	# Create directory if needed
	if not DirAccess.dir_exists_absolute("user://presets"):
		DirAccess.make_dir_absolute("user://presets")
	
	var error = ResourceSaver.save(config, path)
	
	if error == OK:
		print("✓ Preset saved: ", path)
		return true
	else:
		print("✗ Failed to save preset: ", error)
		return false

## Load preset from file
static func load_preset(filename: String) -> LevelGeneratorConfig:
	var path = "user://presets/" + filename + ".tres"
	
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path)
	else:
		print("✗ Preset not found: ", path)
		return create_medium_preset()

## Get available saved presets
static func get_saved_presets() -> Array[String]:
	var presets: Array[String] = []
	var dir = DirAccess.open("user://presets")
	
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		
		while file_name != "":
			if file_name.ends_with(".tres"):
				presets.append(file_name.trim_suffix(".tres"))
			file_name = dir.get_next()
	
	return presets

# ==================== DEBUG ====================

static func print_preset_info(preset: LevelGeneratorConfig) -> void:
	print("═══════════════════════════════════════")
	print("📋 Preset Configuration")
	print("  Theme: ", preset.theme_name)
	print("  Generation: ", preset.generation_method)
	print("  Difficulty: ", preset.difficulty_level)
	print("  Dimensions: ", preset.get_level_dimensions())
	print("═══════════════════════════════════════")
