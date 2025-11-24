extends Node

## 🎮 LEVEL MANAGER - Sistema de gestión de niveles procedurales
## Pre-genera todos los niveles al inicio y los activa según la ronda

# ==================== SEÑALES ====================

signal level_generated(level_index: int)
signal level_activated(level_index: int)
signal all_levels_ready()

# ==================== CONFIGURACIÓN ====================

## Generador de niveles
var generator: LevelGenerator = null

## Configuración base para niveles
var base_config: LevelGeneratorConfig = null

## Preset para boss arena
var boss_config: LevelGeneratorConfig = null

# ==================== ESTADO ====================

## Array de niveles pre-generados (Dictionary con terrain, tilemap, etc)
var generated_levels: Array[Dictionary] = []

## Índice del nivel actualmente activo
var active_level_index: int = -1

## Referencia al NavigationRegion2D del main
var navigation_region: NavigationRegion2D = null

## TileMaps generados (ocultos hasta que se activen)
var level_tilemaps: Array[TileMapLayer] = []

## Posiciones de spawn válidas por nivel
var spawn_positions_per_level: Array[Array] = []

# ==================== SETUP ====================

func _ready() -> void:
	print("═══════════════════════════════════════")
	print("🎮 LevelManager initialized")
	print("═══════════════════════════════════════")

## Inicializar con la escena main
func initialize(main_scene: Node2D) -> void:
	# Buscar NavigationRegion2D
	navigation_region = main_scene.get_node_or_null("NavigationRegion2D")
	
	if not navigation_region:
		push_error("LevelManager: NavigationRegion2D not found in main scene!")
		return
	
	#  1. CARGAR CONFIGS PRIMERO (antes de crear generator)
	_load_configs()
	
	#  2. CREAR GENERADOR
	generator = LevelGenerator.new()
	generator.name = "LevelGenerator"
	
	#  3. ASIGNAR CONFIG ANTES DE ADD_CHILD
	generator.config = base_config
	
	#  4. AHORA SÍ AÑADIR AL ÁRBOL (ya tiene config)
	main_scene.add_child(generator)
	
	# Mover generador dentro del NavigationRegion
	generator.reparent(navigation_region)
	
	print(" LevelManager: Initialized with NavigationRegion2D")

func _load_configs() -> void:
	# Cargar config base desde archivo .tres si existe
	var config_path = "res://level_generator_config.tres"
	
	if ResourceLoader.exists(config_path):
		base_config = ResourceLoader.load(config_path)
		print("  → Loaded base config from: ", config_path)
	else:
		# Crear config por defecto
		base_config = LevelGeneratorConfig.new()
		print("  → Using default config (file not found: ", config_path, ")")
	
	# Configurar para tu juego
	base_config.tile_size = 16  # Tu tile size actual
	base_config.use_tileset = false  # Usar placeholders por ahora
	base_config.enable_procedural = true
	
	# Boss config
	boss_config = base_config.duplicate_config()
	boss_config.is_boss_arena = true
	boss_config.boss_arena_width = 640  # ~40 tiles
	boss_config.boss_arena_height = 480  # ~30 tiles
	
	print("  → Configs loaded successfully")

# ==================== PRE-GENERACIÓN ====================

## Pre-generar todos los niveles (10 normales + 1 boss)
func pregenerate_all_levels(player_count: int = 1) -> void:
	if not generator:
		push_error("LevelManager: Generator not initialized!")
		return
	
	print("═══════════════════════════════════════")
	print("🔨 PRE-GENERATING ALL LEVELS")
	print("  Player count: ", player_count)
	print("═══════════════════════════════════════")
	
	var start_time = Time.get_ticks_msec()
	
	# Generar 10 niveles normales
	for i in range(10):
		_generate_level(i, player_count, false)
		level_generated.emit(i)
	
	# Generar boss arena (índice 10)
	_generate_level(10, player_count, true)
	level_generated.emit(10)
	
	var elapsed = Time.get_ticks_msec() - start_time
	
	print("═══════════════════════════════════════")
	print(" ALL LEVELS GENERATED")
	print("  Total levels: ", generated_levels.size())
	print("  Time taken: ", elapsed, " ms")
	print("═══════════════════════════════════════")
	
	all_levels_ready.emit()

func _generate_level(index: int, player_count: int, is_boss: bool) -> void:
	print("  → Generating level ", index, " (", "BOSS" if is_boss else "NORMAL", ")")
	
	# Seleccionar config
	var config = boss_config if is_boss else base_config.duplicate_config()
	
	# Variar seed por nivel
	config.seed_value = hash("level_" + str(index))
	config.use_seeding = true
	
	# Escalar dificultad (más obstáculos en niveles avanzados)
	if not is_boss:
		config.difficulty_level = 1 + int(index / 3.0)  # Incrementa cada 3 niveles
		config.obstacle_density = 0.10 + (index * 0.01)  # +1% por nivel
		config.destructible_density = 0.05 + (index * 0.005)
	
	# Asignar config al generador
	generator.config = config
	
	# Generar nivel
	var level_data: Dictionary
	
	if is_boss:
		level_data = generator.generate_boss_arena(player_count)
	else:
		level_data = generator.generate_level(player_count, config.difficulty_level, config.seed_value)
	
	# Obtener TileMap generado
	var tilemap = level_data.get("tilemap")
	
	if tilemap:
		# Configurar collision layers según tu sistema
		_setup_tilemap_collision(tilemap)
		
		# Ocultar por defecto
		tilemap.visible = false
		tilemap.process_mode = Node.PROCESS_MODE_DISABLED
		
		# Guardar referencia
		level_tilemaps.append(tilemap)
	
	# Calcular posiciones de spawn válidas
	var spawn_positions = _calculate_spawn_positions(level_data)
	spawn_positions_per_level.append(spawn_positions)
	
	# Guardar nivel
	generated_levels.append(level_data)
	
	print("     Level ", index, " ready (", spawn_positions.size(), " spawn points)")

func _setup_tilemap_collision(tilemap: TileMapLayer) -> void:
	#  TileMapLayer tiene collision configurada en el TileSet
	if not tilemap.tile_set:
		return
	
	# Asegurar que el TileSet tiene la capa de física
	if tilemap.tile_set.get_physics_layers_count() == 0:
		tilemap.tile_set.add_physics_layer()
	
	# Configurar collision layer y mask
	var physics_layer_id = 0
	tilemap.tile_set.set_physics_layer_collision_layer(physics_layer_id, Constants.LAYERS.WORLD)
	tilemap.tile_set.set_physics_layer_collision_mask(physics_layer_id, Constants.LAYERS.WORLD)
	
	print("   TileMapLayer collision configured")

func _calculate_spawn_positions(level_data: Dictionary) -> Array:
	var positions: Array = []
	var terrain = level_data.get("terrain", [])
	var dims = level_data.get("dimensions", Vector2i(60, 45))
	var tile_size = generator.config.tile_size
	
	if terrain.is_empty():
		# Fallback: posiciones por defecto
		return [Vector2(300, 300), Vector2(500, 300), Vector2(700, 300)]
	
	# Buscar tiles de suelo (tipo 0) con espacio alrededor
	for y in range(5, dims.y - 5):  # Evitar bordes
		for x in range(5, dims.x - 5):
			var index = x + y * dims.x
			
			if index >= terrain.size():
				continue
			
			# Verificar que sea suelo
			if terrain[index] != 0:
				continue
			
			# Verificar área 3x3 alrededor
			var is_valid = true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var check_x = x + dx
					var check_y = y + dy
					var check_index = check_x + check_y * dims.x
					
					if check_index >= 0 and check_index < terrain.size():
						if terrain[check_index] != 0:
							is_valid = false
							break
				if not is_valid:
					break
			
			if is_valid:
				# Convertir a posición mundial
				var world_pos = Vector2(x * tile_size, y * tile_size)
				positions.append(world_pos)
	
	# Si no encontramos suficientes, añadir algunas por defecto
	if positions.size() < 3:
		var center = Vector2(dims.x * tile_size / 2, dims.y * tile_size / 2)
		positions.append(center)
		positions.append(center + Vector2(100, 0))
		positions.append(center + Vector2(-100, 0))
	
	return positions

# ==================== ACTIVACIÓN DE NIVELES ====================

## Activar nivel por índice (0-9 = normales, 10 = boss)
func activate_level(level_index: int) -> void:
	if level_index < 0 or level_index >= generated_levels.size():
		push_error("LevelManager: Invalid level index: ", level_index)
		return
	
	print("═══════════════════════════════════════")
	print("🎮 ACTIVATING LEVEL ", level_index)
	print("═══════════════════════════════════════")
	
	# Desactivar nivel anterior
	if active_level_index >= 0 and active_level_index < level_tilemaps.size():
		var old_tilemap = level_tilemaps[active_level_index]
		old_tilemap.visible = false
		old_tilemap.process_mode = Node.PROCESS_MODE_DISABLED
		
		# Limpiar destructibles del nivel anterior
		_cleanup_destructibles()
	
	# Activar nuevo nivel
	active_level_index = level_index
	
	var tilemap = level_tilemaps[level_index]
	tilemap.visible = true
	tilemap.process_mode = Node.PROCESS_MODE_INHERIT
	
	# Actualizar NavigationRegion
	_update_navigation(level_index)
	
	# Spawnear destructibles
	_spawn_destructibles(level_index)
	
	level_activated.emit(level_index)
	
	print(" Level ", level_index, " activated")

func _update_navigation(_level_index: int) -> void:
	if not navigation_region:
		return
	
	# El NavigationRegion2D se actualiza automáticamente cuando
	# hay cambios en los TileMaps hijos
	
	# Forzar actualización
	await get_tree().process_frame
	navigation_region.bake_navigation_polygon()
	
	print("  → Navigation updated")

func _spawn_destructibles(level_index: int) -> void:
	var _level_data = generated_levels[level_index]
	
	# Los destructibles ya fueron creados durante la generación
	# Solo necesitamos activarlos
	
	# Obtener todos los DestructibleObject del nivel
	var destructibles = generator.get_destructibles_in_range(Vector2.ZERO, 999999)
	
	for obj in destructibles:
		if is_instance_valid(obj):
			obj.visible = true
			obj.process_mode = Node.PROCESS_MODE_INHERIT
	
	print("  → ", destructibles.size(), " destructibles activated")

func _cleanup_destructibles() -> void:
	# Limpiar destructibles del nivel anterior
	var destructibles = generator.destructible_objects.duplicate()
	
	for obj in destructibles:
		if is_instance_valid(obj):
			obj.queue_free()
	
	generator.destructible_objects.clear()

# ==================== SPAWN POSITIONS ====================

## Obtener posiciones de spawn válidas para el nivel activo
func get_spawn_positions() -> Array:
	if active_level_index < 0 or active_level_index >= spawn_positions_per_level.size():
		return [Vector2(500, 300)]  # Fallback
	
	return spawn_positions_per_level[active_level_index]

## Obtener posición de spawn aleatoria válida
func get_random_spawn_position() -> Vector2:
	var positions = get_spawn_positions()
	
	if positions.is_empty():
		return Vector2(500, 300)
	
	return positions[randi() % positions.size()]

## Obtener posición de spawn separada de otras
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
	
	# Fallback: retornar cualquier posición
	return positions[randi() % positions.size()] if not positions.is_empty() else Vector2(500, 300)

# ==================== GETTERS ====================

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

# ==================== DEBUG ====================

func print_levels_info() -> void:
	print("═══════════════════════════════════════")
	print("📊 LEVELS INFO")
	print("  Total levels: ", generated_levels.size())
	print("  Active level: ", active_level_index)
	
	for i in range(generated_levels.size()):
		var level = generated_levels[i]
		var dims = level.get("dimensions", Vector2i.ZERO)
		var spawn_count = spawn_positions_per_level[i].size() if i < spawn_positions_per_level.size() else 0
		
		print("  Level ", i, ": ", dims.x, "x", dims.y, " tiles | ", spawn_count, " spawns")
	
	print("═══════════════════════════════════════")
