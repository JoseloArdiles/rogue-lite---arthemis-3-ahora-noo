extends Node

## 🎮 LEVEL MANAGER - Sistema de gestión de niveles procedurales
## ✅ FIXED: Orden correcto de inicialización de navigation_baker

# ==================== SEÑALES ====================

signal level_generated(level_index: int)
signal level_activated(level_index: int)
signal all_levels_ready()
signal round_completed_transition()

# ==================== CONFIGURACIÓN ====================

var base_config: LevelGeneratorConfig = null
var boss_config: LevelGeneratorConfig = null

# ==================== COMPONENTES ====================

var office_adapter: OfficeFloorAdapter = null
var navigation_baker: OfficeNavigationBaker = null

# ==================== ESTADO ====================

var generated_levels: Array[Dictionary] = []
var active_level_index: int = -1
var navigation_region: NavigationRegion2D = null
var spawn_positions_per_level: Array[Array] = []

var boss_arena_index: int = -1
var boss_arena_data: Dictionary = {}

# ==================== SETUP ====================

func _ready() -> void:
	print("╔═══════════════════════════════════════════╗")
	print("║  🎮 LevelManager initialized (OFFICE)     ║")
	print("╚═══════════════════════════════════════════╝")

func initialize(main_scene: Node2D) -> void:
	navigation_region = main_scene.get_node_or_null("NavigationRegion2D")
	
	if not navigation_region:
		push_error("LevelManager: NavigationRegion2D not found in main scene!")
		return
	
	_load_configs()
	
	# ✅ FIXED: Crear navigation_baker PRIMERO
	navigation_baker = OfficeNavigationBaker.new()
	navigation_baker.name = "NavigationBaker"
	add_child(navigation_baker)
	print("  ├─ NavigationBaker initialized")
	
	# Crear adaptador de oficinas
	office_adapter = OfficeFloorAdapter.new()
	office_adapter.name = "OfficeFloorAdapter"
	add_child(office_adapter)
	office_adapter.initialize(navigation_region)
	print("  └─ OfficeFloorAdapter initialized")

func _load_configs() -> void:
	var config_path = "res://level_generator_config.tres"
	
	if ResourceLoader.exists(config_path):
		base_config = ResourceLoader.load(config_path)
		print("  ├─ Loaded base config from: ", config_path)
	else:
		base_config = LevelGeneratorConfig.new()
		print("  ├─ Using default config")
	
	base_config.tile_size = 64
	base_config.use_tileset = true
	
	boss_config = base_config.duplicate_config()
	boss_config.is_boss_arena = true
	boss_config.boss_arena_width = 640
	boss_config.boss_arena_height = 480
	
	print("  └─ Configs loaded successfully")

# ==================== 🗺️ PRE-GENERACIÓN ====================

func pregenerate_all_levels(player_count: int = 1) -> void:
	if not office_adapter:
		push_error("LevelManager: OfficeAdapter not initialized!")
		return
	
	if not navigation_baker:
		push_error("LevelManager: NavigationBaker not initialized!")
		return
	
	print("╔═══════════════════════════════════════════╗")
	print("║  🔨 PRE-GENERATING ALL LEVELS             ║")
	print("╚═══════════════════════════════════════════╝")
	print("  Player count: ", player_count)
	
	var start_time = Time.get_ticks_msec()
	
	# Generar 10 pisos de oficina
	for i in range(10):
		await _generate_office_floor(i)
		level_generated.emit(i)
	
	var elapsed = Time.get_ticks_msec() - start_time
	print("✅ All levels generated in ", elapsed, "ms")
	
	all_levels_ready.emit()

func _generate_office_floor(level_index: int) -> void:
	print("  ├─ Generating office floor ", level_index)
	
	var level_seed = hash("office_floor_" + str(level_index))
	var floor_data = await office_adapter.generate_office_floor(level_index, level_seed)
	
	var floor_tilemap = office_adapter.get_floor_tilemap(level_index)
	var wall_tilemap = office_adapter.get_wall_tilemap(level_index)
	
	# ✅ Generar NavigationPolygon y guardarlo en la data
	if navigation_baker and floor_tilemap and wall_tilemap:
		var nav_poly = navigation_baker.create_nav_polygon(
			floor_tilemap, 
			wall_tilemap, 
			floor_data.get("dimensions", Vector2i(80, 80))
		)
		floor_data["nav_poly"] = nav_poly
		print("    ├─ Navigation polygon baked")
	
	var spawn_positions = office_adapter.get_spawn_points(level_index)
	spawn_positions_per_level.append(spawn_positions)
	  
	generated_levels.append(floor_data)
	print("    └─ Office floor ", level_index, " ready")

# ==================== 🎮 ACTIVACIÓN DE NIVELES ====================

func activate_level(level_index: int) -> void:
	if level_index < 0 or level_index >= generated_levels.size():
		push_error("LevelManager: Invalid level index: ", level_index)
		return
	
	print("╔═══════════════════════════════════════════╗")
	print("║  🎮 ACTIVATING LEVEL ", level_index, "                   ║")
	print("╚═══════════════════════════════════════════╝")
	
	if active_level_index >= 0:
		_deactivate_level(active_level_index)
	
	active_level_index = level_index
	
	if level_index == boss_arena_index:
		_activate_boss_arena()
	else:
		_activate_office_floor(level_index)
	
	await _update_navigation(level_index)
	
	level_activated.emit(level_index)
	print("✅ Level ", level_index, " activated")

func _activate_office_floor(floor_index: int) -> void:
	if not office_adapter:
		return
	
	office_adapter.activate_floor(floor_index)

func _activate_boss_arena() -> void:
	if office_adapter:
		for i in range(office_adapter.get_floor_count()):
			office_adapter.deactivate_floor(i)
	
	var boss_tilemap = boss_arena_data.get("tilemap")
	if boss_tilemap and is_instance_valid(boss_tilemap):
		boss_tilemap.visible = true
		boss_tilemap.process_mode = Node.PROCESS_MODE_INHERIT

func _deactivate_level(level_index: int) -> void:
	if level_index == boss_arena_index:
		var boss_tilemap = boss_arena_data.get("tilemap")
		if boss_tilemap and is_instance_valid(boss_tilemap):
			boss_tilemap.visible = false
			boss_tilemap.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		if office_adapter:
			office_adapter.deactivate_floor(level_index)

func _update_navigation(level_index: int) -> void:
	if not navigation_region:
		push_error("NavigationRegion2D not found!")
		return
	
	var level_data = get_level_data(level_index)
	
	if level_data.has("nav_poly"):
		var nav_poly = level_data["nav_poly"]
		
		if nav_poly and nav_poly is NavigationPolygon:
			print("  ├─ Applying NavigationPolygon for level ", level_index)
			
			navigation_region.navigation_polygon = nav_poly
			
			await get_tree().process_frame
			
			navigation_region.enabled = false
			await get_tree().process_frame
			navigation_region.enabled = true
			
			print("  └─ Navigation updated and ready")
		else:
			push_error("  ❌ Invalid NavigationPolygon for level ", level_index)
	
	elif level_index == boss_arena_index:
		if not navigation_region.is_baking():
			navigation_region.bake_navigation_polygon()
			await navigation_region.baking_finished
			print("  └─ Boss arena navigation baked")
	
	else:
		push_warning("  ⚠️ No navigation polygon found for level ", level_index)

# ==================== 📍 SPAWN POSITIONS ====================

func get_spawn_positions() -> Array:
	if active_level_index < 0 or active_level_index >= spawn_positions_per_level.size():
		return [Vector2(500, 300)]
	
	return spawn_positions_per_level[active_level_index]

func get_random_spawn_position() -> Vector2:
	var positions = get_spawn_positions()
	
	if positions.is_empty():
		return Vector2(2560, 2560)
	
	var pos = positions[randi() % positions.size()]
	
	if pos.x < 100 and pos.y < 100:
		pos = pos * 64
		print("  ⚠️ Converted tile coords to world: ", pos)
	
	return pos

func get_separated_spawn_position(existing_positions: Array, min_distance: float = 100.0) -> Vector2:
	var positions = get_spawn_positions()
	var attempts = 0
	var max_attempts = 50
	
	while attempts < max_attempts:
		var pos = positions[randi() % positions.size()]
		var is_valid = true
		
		for existing_pos in existing_positions:
			if pos.distance_to(existing_pos) < min_distance:
				is_valid = false
				break
		
		if is_valid:
			return pos
		
		attempts += 1
	
	return positions[randi() % positions.size()] if not positions.is_empty() else Vector2(500, 300)

# ==================== 📍 GETTERS ====================

func get_active_level_index() -> int:
	return active_level_index

func get_level_count() -> int:
	return generated_levels.size()

func is_level_ready(index: int) -> bool:
	return index >= 0 and index < generated_levels.size()

func get_level_data(index: int) -> Dictionary:
	if index >= 0 and index < generated_levels.size():
		return generated_levels[index]
	return {}

func is_boss_level(index: int) -> bool:
	return index == boss_arena_index

# ==================== 📊 DEBUG ====================

func print_levels_info() -> void:
	print("╔═══════════════════════════════════════════╗")
	print("║  📊 LEVELS INFO                           ║")
	print("╚═══════════════════════════════════════════╝")
	print("  Total levels: ", generated_levels.size())
	print("  Active level: ", active_level_index)
	print("  Boss arena index: ", boss_arena_index)
	
	for i in range(generated_levels.size()):
		var spawn_count = spawn_positions_per_level[i].size() if i < spawn_positions_per_level.size() else 0
		var type_str = "BOSS ARENA" if i == boss_arena_index else "OFFICE FLOOR"
		print("  Level ", i, ": ", spawn_count, " spawns | ", type_str)
	
	print("═══════════════════════════════════════════")
