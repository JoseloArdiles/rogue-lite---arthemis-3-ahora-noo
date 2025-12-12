extends Node
class_name OfficeFloorAdapter

## 🏢 OFFICE FLOOR ADAPTER
## Conecta tu FloorGenerator (BSP de oficinas) con el LevelManager
## Convierte pisos generados en formato compatible con el sistema de niveles

# ==================== 📡 SEÑALES ====================

signal floor_generated(floor_index: int)
signal floor_ready(floor_index: int)

# ==================== 🎯 REFERENCIAS ====================

var floor_generator_scene: PackedScene = null
var current_floor_generator: Node2D = null
var parent_container: Node = null

# ==================== 📊 ESTADO ====================

var generated_floors: Array[Dictionary] = []
var floor_instances: Array[Node2D] = []

# ==================== 🔧 CONFIGURACIÓN ====================

@export var floor_size: Vector2i = Vector2i(80, 80)
@export var min_room_size: int = 5
@export var max_room_size: int = 14
@export var tile_size: int = 64
@export var center_area_size: Vector2i = Vector2i(20, 20)

# ==================== 🛠️ SETUP ====================

func _ready() -> void:
	# Cargar escena del FloorGenerator
	var scene_path = "res://scenes/levels/floor_level.tscn"
	
	if ResourceLoader.exists(scene_path):
		floor_generator_scene = load(scene_path)
		print("✅ OfficeFloorAdapter: FloorGenerator scene loaded")
	else:
		push_error("❌ FloorGenerator scene not found at: ", scene_path)
		push_error("   Make sure floor_level.tscn exists at that path")

func initialize(container: Node) -> void:
	parent_container = container
	print("🏢 OfficeFloorAdapter initialized")

# ==================== 🗏️ GENERACIÓN DE PISOS ====================

## Generar un piso de oficina completo
func generate_office_floor(floor_index: int, seed_value: int = -1) -> Dictionary:
	print("╔═══════════════════════════════════════════╗")
	print("║  🏢 GENERATING OFFICE FLOOR ", floor_index, "           ║")
	print("╚═══════════════════════════════════════════╝")
	
	if not floor_generator_scene:
		push_error("FloorGenerator scene not loaded!")
		return {}
	
	# 1. Instanciar FloorGenerator
	var floor_instance = floor_generator_scene.instantiate()
	floor_instance.name = "Floor_" + str(floor_index)
	
	# 2. Configurar parámetros
	if floor_instance.has_method("set_floor_size"):
		floor_instance.set_floor_size(floor_size)
	
	# Aplicar seed si se proporciona
	if seed_value >= 0:
		seed(seed_value)
	
	# 3. Agregar al árbol (necesario para que _ready() se ejecute)
	if parent_container:
		parent_container.add_child(floor_instance)
	else:
		push_error("No parent container set!")
		return {}
	
	# 4. Esperar a que genere el piso
	await get_tree().process_frame
	
	# 5. Ocultar por defecto (LevelManager lo mostrará cuando sea necesario)
	floor_instance.visible = false
	floor_instance.process_mode = Node.PROCESS_MODE_DISABLED
	
	# 6. Extraer datos del piso generado
	var floor_data = _extract_floor_data(floor_instance, floor_index)
	
	# 7. Almacenar
	generated_floors.append(floor_data)
	floor_instances.append(floor_instance)
	
	floor_generated.emit(floor_index)
	
	print("✅ Office floor ", floor_index, " generated")
	print("  ├─ Rooms: ", floor_data.get("room_count", 0))
	print("  ├─ Spawn points: ", floor_data.get("spawn_points", []).size())
	print("  └─ Dimensions: ", floor_data.get("dimensions", Vector2i.ZERO))
	
	return floor_data

## Extraer datos del FloorGenerator para formato compatible
func _extract_floor_data(floor_instance: Node2D, floor_index: int) -> Dictionary:
	var data: Dictionary = {}
	
	# Buscar el script FloorGenerator
	var generator = floor_instance
	if not generator.has_method("generate_floor"):
		# Buscar en hijos
		for child in floor_instance.get_children():
			if child.has_method("generate_floor"):
				generator = child
				break
	
	# Dimensiones
	data["dimensions"] = floor_size
	data["tile_size"] = tile_size
	data["floor_index"] = floor_index
	data["is_office_floor"] = true
	
	# TileMaps
	data["floor_tilemap"] = _find_tilemap(floor_instance, "FloorTileMap")
	data["wall_tilemap"] = _find_tilemap(floor_instance, "WallTileMap")
	
	# Spawn points (centro del área central)
	data["spawn_points"] = _calculate_spawn_points(generator)
	
	# Room data - ✅ CORREGIDO
	if "rooms" in generator:
		data["rooms"] = generator.rooms
		data["room_count"] = generator.rooms.size()
		data["center_room"] = generator.center_room if "center_room" in generator else null
	
	# Furniture (para destructibles)
	data["furniture_container"] = _find_node(floor_instance, "FurnitureContainer")
	
	return data

## Encontrar TileMapLayer en la jerarquía
func _find_tilemap(root: Node, tilemap_name: String) -> TileMapLayer:
	# Buscar recursivamente
	var queue: Array[Node] = [root]
	
	while not queue.is_empty():
		var node = queue.pop_front()
		
		if node.name == tilemap_name and node is TileMapLayer:
			return node
		
		for child in node.get_children():
			queue.append(child)
	
	return null

## Encontrar nodo por nombre
func _find_node(root: Node, node_name: String) -> Node:
	var queue: Array[Node] = [root]
	
	while not queue.is_empty():
		var node = queue.pop_front()
		
		if node.name == node_name:
			return node
		
		for child in node.get_children():
			queue.append(child)
	
	return null

## Calcular spawn points (centro del área central)
func _calculate_spawn_points(generator: Node) -> Array[Vector2]:
	var spawn_points: Array[Vector2] = []
	
	if "center_room" in generator and generator.center_room != null:
		var center_room = generator.center_room
		
		if "rect" in center_room and center_room.rect != null:
			var center = center_room.rect.get_center()
			
			# ✅ CONVERTIR A WORLDSPACE (multiplicar por tile_size)
			var world_pos = Vector2(center.x * tile_size, center.y * tile_size)
			
			print("    └─ Center spawn at worldspace: ", world_pos)
			
			# Agregar 5 puntos alrededor del centro
			spawn_points.append(world_pos)
			spawn_points.append(world_pos + Vector2(-128, 0))
			spawn_points.append(world_pos + Vector2(128, 0))
			spawn_points.append(world_pos + Vector2(0, -128))
			spawn_points.append(world_pos + Vector2(0, 128))
	
	# Fallback: centro del mapa en worldspace
	if spawn_points.is_empty():
		var center = Vector2(
			floor_size.x * tile_size / 2.0,
			floor_size.y * tile_size / 2.0
		)
		spawn_points.append(center)
		print("    └─ Using fallback center: ", center)
	
	return spawn_points

# ==================== 🎮 ACTIVACIÓN DE PISOS ====================

## Activar un piso específico (hacer visible y procesable)
func activate_floor(floor_index: int) -> bool:
	if floor_index < 0 or floor_index >= floor_instances.size():
		push_error("Invalid floor index: ", floor_index)
		return false
	
	print("🔄 Activating office floor ", floor_index)
	
	var floor_instance = floor_instances[floor_index]
	
	if not is_instance_valid(floor_instance):
		push_error("Floor instance is invalid!")
		return false
	
	# Activar
	floor_instance.visible = true
	floor_instance.process_mode = Node.PROCESS_MODE_INHERIT
	
	floor_ready.emit(floor_index)
	
	return true

## Desactivar un piso
func deactivate_floor(floor_index: int) -> bool:
	if floor_index < 0 or floor_index >= floor_instances.size():
		return false
	
	var floor_instance = floor_instances[floor_index]
	
	if is_instance_valid(floor_instance):
		floor_instance.visible = false
		floor_instance.process_mode = Node.PROCESS_MODE_DISABLED
	
	return true

# ==================== 🔍 GETTERS ====================

func get_floor_data(floor_index: int) -> Dictionary:
	if floor_index >= 0 and floor_index < generated_floors.size():
		return generated_floors[floor_index]
	return {}

func get_floor_instance(floor_index: int) -> Node2D:
	if floor_index >= 0 and floor_index < floor_instances.size():
		return floor_instances[floor_index]
	return null

func get_floor_count() -> int:
	return generated_floors.size()

func get_spawn_points(floor_index: int) -> Array[Vector2]:
	var data = get_floor_data(floor_index)
	return data.get("spawn_points", [])

## Obtener TileMapLayer de piso
func get_floor_tilemap(floor_index: int) -> TileMapLayer:
	var data = get_floor_data(floor_index)
	return data.get("floor_tilemap", null)

## Obtener TileMapLayer de paredes
func get_wall_tilemap(floor_index: int) -> TileMapLayer:
	var data = get_floor_data(floor_index)
	return data.get("wall_tilemap", null)

## Obtener contenedor de muebles
func get_furniture_container(floor_index: int) -> Node:
	var data = get_floor_data(floor_index)
	return data.get("furniture_container", null)
