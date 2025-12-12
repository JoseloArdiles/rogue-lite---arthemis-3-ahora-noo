extends Node
class_name CustomLevelLoader

## 🎮 CUSTOM LEVEL LOADER
## Sistema para cargar niveles personalizados creados manualmente
## Se integra con main.gd sin afectar sistemas existentes

signal level_loaded(level_instance: Node2D)
signal level_ready()

var current_level_instance: Node2D = null
var spawn_markers: Array[Marker2D] = []
var enemy_spawn_markers: Array[Marker2D] = []

## Cargar un nivel desde un LevelData resource
func load_level(level_data: LevelData, parent: Node) -> Node2D:
	if not level_data or not level_data.is_valid():
		push_error("CustomLevelLoader: Invalid level data")
		return null
	
	# Limpiar nivel anterior si existe
	unload_current_level()
	
	print("╔══════════════════════════════════════╗")
	print("  🗺️  LOADING CUSTOM LEVEL")
	print("  Name: ", level_data.level_name)
	print("  Scene: ", level_data.level_scene_path)
	print("╚══════════════════════════════════════╝")
	
	# Cargar la escena
	var level_scene = level_data.get_level_scene()
	if not level_scene:
		push_error("CustomLevelLoader: Failed to load level scene")
		return null
	
	# Instanciar
	current_level_instance = level_scene.instantiate()
	parent.add_child(current_level_instance)
	
	# Esperar a que esté en el árbol
	if not current_level_instance.is_inside_tree():
		await current_level_instance.tree_entered
	
	# Escanear marcadores de spawn
	_scan_spawn_markers()
	
	print("  ✅ Level loaded successfully")
	print("  → Player spawns found: ", spawn_markers.size())
	print("  → Enemy spawns found: ", enemy_spawn_markers.size())
	
	level_loaded.emit(current_level_instance)
	level_ready.emit()
	
	return current_level_instance

## Descargar el nivel actual
func unload_current_level() -> void:
	if current_level_instance and is_instance_valid(current_level_instance):
		print("  🗑️ Unloading current level...")
		current_level_instance.queue_free()
		current_level_instance = null
	
	spawn_markers.clear()
	enemy_spawn_markers.clear()

## Escanear la escena en busca de marcadores
func _scan_spawn_markers() -> void:
	if not current_level_instance:
		return
	
	spawn_markers.clear()
	enemy_spawn_markers.clear()
	
	# Buscar en grupos
	var player_spawns = get_tree().get_nodes_in_group("player_spawn")
	var enemy_spawns = get_tree().get_nodes_in_group("enemy_spawn")
	
	for spawn in player_spawns:
		if spawn is Marker2D:
			spawn_markers.append(spawn)
	
	for spawn in enemy_spawns:
		if spawn is Marker2D:
			enemy_spawn_markers.append(spawn)
	
	# Si no hay marcadores en grupos, buscar por nombre
	if spawn_markers.is_empty():
		_find_markers_by_name("PlayerSpawn", spawn_markers)
	
	if enemy_spawn_markers.is_empty():
		_find_markers_by_name("EnemySpawn", enemy_spawn_markers)

func _find_markers_by_name(name_pattern: String, output_array: Array[Marker2D]) -> void:
	if not current_level_instance:
		return
	
	for child in current_level_instance.get_children():
		if child is Marker2D and name_pattern.to_lower() in child.name.to_lower():
			output_array.append(child)
		
		# Búsqueda recursiva
		_find_markers_recursive(child, name_pattern, output_array)

func _find_markers_recursive(node: Node, name_pattern: String, output_array: Array[Marker2D]) -> void:
	for child in node.get_children():
		if child is Marker2D and name_pattern.to_lower() in child.name.to_lower():
			output_array.append(child)
		
		if child.get_child_count() > 0:
			_find_markers_recursive(child, name_pattern, output_array)

## Obtener posición de spawn del jugador
func get_player_spawn_position(default_pos: Vector2 = Vector2(500, 300)) -> Vector2:
	if spawn_markers.is_empty():
		return default_pos
	
	# Retornar el primer marcador
	return spawn_markers[0].global_position

## Obtener múltiples posiciones de spawn separadas
func get_spawn_positions(count: int, spacing: float = 100.0, default_pos: Vector2 = Vector2(500, 300)) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	
	if spawn_markers.is_empty():
		# Generar posiciones en línea horizontal
		for i in range(count):
			positions.append(default_pos + Vector2(i * spacing, 0))
	else:
		# Usar marcadores disponibles
		for i in range(count):
			if i < spawn_markers.size():
				positions.append(spawn_markers[i].global_position)
			else:
				# Si no hay suficientes marcadores, offset desde el último
				var last_pos = spawn_markers[-1].global_position
				var offset = (i - spawn_markers.size() + 1) * spacing
				positions.append(last_pos + Vector2(offset, 0))
	
	return positions

## Obtener posición aleatoria de spawn de enemigos
func get_random_enemy_spawn_position(default_pos: Vector2 = Vector2(300, 300)) -> Vector2:
	if enemy_spawn_markers.is_empty():
		return default_pos
	
	return enemy_spawn_markers.pick_random().global_position

## Verificar si el nivel tiene NavigationRegion2D
func has_navigation() -> bool:
	if not current_level_instance:
		return false
	
	return current_level_instance.find_child("NavigationRegion2D", true, false) != null

## Obtener el NavigationRegion2D del nivel
func get_navigation_region() -> NavigationRegion2D:
	if not current_level_instance:
		return null
	
	return current_level_instance.find_child("NavigationRegion2D", true, false)

## Verificar si hay un nivel cargado
func has_level() -> bool:
	return current_level_instance != null and is_instance_valid(current_level_instance)
