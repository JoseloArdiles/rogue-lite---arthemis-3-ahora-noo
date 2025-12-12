extends Node
class_name OfficeRoomTemplates

## 🏢 PLANTILLAS DE SALAS DE OFICINA
## Define patrones reutilizables para generar layouts realistas

# ==================== 📐 TIPOS DE SALA ====================

enum RoomType {
	CUBICLE_2X2,          # Cubículo pequeño (2 escritorios)
	CUBICLE_2X4,          # Cubículo mediano (4 escritorios)
	CUBICLE_3X3,          # Cubículo grande (6-9 escritorios)
	OPEN_OFFICE,          # Área abierta con clusters
	PRIVATE_OFFICE,       # Oficina privada cerrada
	MEETING_ROOM,         # Sala de reuniones
	HALLWAY_HORIZONTAL,   # Pasillo horizontal
	HALLWAY_VERTICAL,     # Pasillo vertical
	HALLWAY_INTERSECTION, # Cruce de pasillos
	RECEPTION_AREA        # Área de recepción
}

# ==================== 🎨 CLASE DE PLANTILLA ====================

class RoomTemplate:
	var type: RoomType
	var width: int  # En tiles
	var height: int  # En tiles
	var tile_map: Array[Array]  # Matriz de IDs de tiles
	var furniture_positions: Array[Dictionary]  # Posiciones de objetos destructibles
	var spawn_points: Array[Vector2i]  # Puntos de spawn válidos
	var light_points: Array[Vector2i]  # Puntos de luz
	var entry_points: Array[Dictionary]  # Puertas/entradas
	
	func _init(p_type: RoomType, p_width: int, p_height: int) -> void:
		type = p_type
		width = p_width
		height = p_height
		tile_map = []
		furniture_positions = []
		spawn_points = []
		light_points = []
		entry_points = []
		
		# Inicializar matriz vacía
		for y in range(height):
			var row: Array = []
			row.resize(width)
			row.fill(-1)  # -1 = vacío
			tile_map.append(row)
	
	func set_tile(x: int, y: int, tile_id: int) -> void:
		if x >= 0 and x < width and y >= 0 and y < height:
			tile_map[y][x] = tile_id
	
	func get_tile(x: int, y: int) -> int:
		if x >= 0 and x < width and y >= 0 and y < height:
			return tile_map[y][x]
		return -1
	
	func add_furniture(pos: Vector2i, scene_path: String, rotation: float = 0.0) -> void:
		furniture_positions.append({
			"position": pos,
			"scene": scene_path,
			"rotation": rotation
		})
	
	func add_spawn_point(pos: Vector2i) -> void:
		spawn_points.append(pos)
	
	func add_light_point(pos: Vector2i) -> void:
		light_points.append(pos)
	
	func add_entry(pos: Vector2i, direction: String) -> void:
		entry_points.append({
			"position": pos,
			"direction": direction  # "north", "south", "east", "west"
		})

# ==================== 🏗️ GENERADORES DE PLANTILLAS ====================

## Crear cubículo 2x2 (4 escritorios con divisores)
static func create_cubicle_2x2(tile_config: OfficeTileConfig) -> RoomTemplate:
	var template = RoomTemplate.new(RoomType.CUBICLE_2X2, 10, 10)
	
	# Piso base
	for y in range(template.height):
		for x in range(template.width):
			template.set_tile(x, y, tile_config.floor_basic)
	
	# Divisores centrales en cruz
	var center_x = template.width / 2
	var center_y = template.height / 2
	
	# Divisor horizontal
	for x in range(2, template.width - 2):
		template.set_tile(x, center_y, tile_config.divider_horizontal)
	
	# Divisor vertical
	for y in range(2, template.height - 2):
		template.set_tile(center_x, y, tile_config.divider_vertical)
	
	# Esquina central
	template.set_tile(center_x, center_y, tile_config.divider_corner)
	
	# Muebles destructibles (escritorios y sillas)
	var desk_scene = "res://scenes/level_objects/mesa.tscn"
	var chair_scene = "res://scenes/level_objects/silla.tscn"
	
	# Cuadrante superior izquierdo
	template.add_furniture(Vector2i(3, 3), desk_scene, 0.0)
	template.add_furniture(Vector2i(3, 4), chair_scene, PI)  # Silla mirando abajo
	
	# Cuadrante superior derecho
	template.add_furniture(Vector2i(7, 3), desk_scene, 0.0)
	template.add_furniture(Vector2i(7, 4), chair_scene, PI)
	
	# Cuadrante inferior izquierdo
	template.add_furniture(Vector2i(3, 7), desk_scene, 0.0)
	template.add_furniture(Vector2i(3, 6), chair_scene, 0.0)  # Silla mirando arriba
	
	# Cuadrante inferior derecho
	template.add_furniture(Vector2i(7, 7), desk_scene, 0.0)
	template.add_furniture(Vector2i(7, 6), chair_scene, 0.0)
	
	# Plantas decorativas
	template.set_tile(1, 1, tile_config.plant_small)
	template.set_tile(8, 1, tile_config.plant_small)
	template.set_tile(1, 8, tile_config.plant_small)
	template.set_tile(8, 8, tile_config.plant_small)
	
	# Puntos de spawn (esquinas)
	template.add_spawn_point(Vector2i(2, 2))
	template.add_spawn_point(Vector2i(7, 2))
	template.add_spawn_point(Vector2i(2, 7))
	template.add_spawn_point(Vector2i(7, 7))
	
	# Luces (una por cuadrante)
	template.add_light_point(Vector2i(3, 3))
	template.add_light_point(Vector2i(7, 3))
	template.add_light_point(Vector2i(3, 7))
	template.add_light_point(Vector2i(7, 7))
	
	return template

## Crear oficina privada cerrada
static func create_private_office(tile_config: OfficeTileConfig) -> RoomTemplate:
	var template = RoomTemplate.new(RoomType.PRIVATE_OFFICE, 12, 10)
	
	# Piso alfombrado (más elegante)
	for y in range(template.height):
		for x in range(template.width):
			template.set_tile(x, y, tile_config.floor_carpet)
	
	# Paredes exteriores
	# Superior
	for x in range(template.width):
		if x == 0:
			template.set_tile(x, 0, tile_config.wall_corner_top_left)
		elif x == template.width - 1:
			template.set_tile(x, 0, tile_config.wall_corner_top_right)
		else:
			template.set_tile(x, 0, tile_config.wall_horizontal_top)
	
	# Inferior
	for x in range(template.width):
		if x == 0:
			template.set_tile(x, template.height - 1, tile_config.wall_corner_bottom_left)
		elif x == template.width - 1:
			template.set_tile(x, template.height - 1, tile_config.wall_corner_bottom_right)
		else:
			template.set_tile(x, template.height - 1, tile_config.wall_horizontal_bottom)
	
	# Laterales
	for y in range(1, template.height - 1):
		template.set_tile(0, y, tile_config.wall_vertical_left)
		template.set_tile(template.width - 1, y, tile_config.wall_vertical_right)
	
	# Puerta en la pared inferior (centro)
	var door_x = template.width / 2
	template.set_tile(door_x, template.height - 1, tile_config.door_horizontal_closed)
	template.add_entry(Vector2i(door_x, template.height - 1), "south")
	
	# Escritorio ejecutivo (grande, en el fondo)
	var desk_scene = "res://scenes/level_objects/mesa.tscn"
	var chair_scene = "res://scenes/level_objects/silla.tscn"
	
	template.add_furniture(Vector2i(6, 2), desk_scene, 0.0)
	template.add_furniture(Vector2i(6, 3), chair_scene, PI)
	
	# Sillas de visita
	template.add_furniture(Vector2i(4, 6), chair_scene, 0.0)
	template.add_furniture(Vector2i(8, 6), chair_scene, 0.0)
	
	# Plantas decorativas
	template.set_tile(2, 2, tile_config.plant_large)
	template.set_tile(10, 2, tile_config.plant_large)
	
	# Puntos de spawn
	template.add_spawn_point(Vector2i(6, 7))
	
	# Luz central
	template.add_light_point(Vector2i(6, 5))
	
	return template

## Crear área abierta con clusters de escritorios
static func create_open_office(tile_config: OfficeTileConfig) -> RoomTemplate:
	var template = RoomTemplate.new(RoomType.OPEN_OFFICE, 20, 15)
	
	# Piso base
	for y in range(template.height):
		for x in range(template.width):
			template.set_tile(x, y, tile_config.floor_basic)
	
	var desk_scene = "res://scenes/level_objects/mesa.tscn"
	var chair_scene = "res://scenes/level_objects/silla.tscn"
	
	# Cluster 1: Superior izquierdo (6 escritorios en 2 filas)
	for i in range(3):
		# Fila superior
		template.add_furniture(Vector2i(3 + i * 3, 3), desk_scene, 0.0)
		template.add_furniture(Vector2i(3 + i * 3, 4), chair_scene, PI)
		
		# Fila inferior (mirando hacia arriba)
		template.add_furniture(Vector2i(3 + i * 3, 7), desk_scene, 0.0)
		template.add_furniture(Vector2i(3 + i * 3, 6), chair_scene, 0.0)
	
	# Cluster 2: Superior derecho (similar)
	for i in range(3):
		template.add_furniture(Vector2i(13 + i * 2, 3), desk_scene, 0.0)
		template.add_furniture(Vector2i(13 + i * 2, 4), chair_scene, PI)
	
	# Cluster 3: Inferior (escritorios en círculo)
	template.add_furniture(Vector2i(10, 11), desk_scene, 0.0)
	template.add_furniture(Vector2i(10, 10), chair_scene, 0.0)
	template.add_furniture(Vector2i(8, 11), desk_scene, 0.0)
	template.add_furniture(Vector2i(8, 10), chair_scene, 0.0)
	template.add_furniture(Vector2i(12, 11), desk_scene, 0.0)
	template.add_furniture(Vector2i(12, 10), chair_scene, 0.0)
	
	# Plantas entre clusters
	template.set_tile(10, 5, tile_config.plant_large)
	template.set_tile(5, 10, tile_config.plant_small)
	template.set_tile(15, 10, tile_config.plant_small)
	
	# Puntos de spawn (muchos, área grande)
	for i in range(5):
		template.add_spawn_point(Vector2i(2 + i * 4, 2))
		template.add_spawn_point(Vector2i(2 + i * 4, 12))
	
	# Luces distribuidas
	template.add_light_point(Vector2i(6, 5))
	template.add_light_point(Vector2i(15, 5))
	template.add_light_point(Vector2i(10, 11))
	
	return template

## Crear pasillo horizontal amplio
static func create_hallway_horizontal(tile_config: OfficeTileConfig, length: int = 20) -> RoomTemplate:
	var template = RoomTemplate.new(RoomType.HALLWAY_HORIZONTAL, length, 6)
	
	# Piso completo
	for y in range(template.height):
		for x in range(template.width):
			template.set_tile(x, y, tile_config.floor_basic)
	
	# Paredes superior e inferior
	for x in range(template.width):
		template.set_tile(x, 0, tile_config.wall_horizontal_top)
		template.set_tile(x, template.height - 1, tile_config.wall_horizontal_bottom)
	
	# Plantas decorativas cada cierta distancia
	for x in range(3, template.width - 3, 6):
		template.set_tile(x, 1, tile_config.plant_small)
		template.set_tile(x, template.height - 2, tile_config.plant_small)
	
	# Puntos de spawn a lo largo del pasillo
	for x in range(5, template.width - 5, 5):
		template.add_spawn_point(Vector2i(x, 3))
	
	# Luces cada cierta distancia
	for x in range(5, template.width - 5, 8):
		template.add_light_point(Vector2i(x, 3))
	
	# Entradas en los extremos
	template.add_entry(Vector2i(0, 3), "west")
	template.add_entry(Vector2i(template.width - 1, 3), "east")
	
	return template

## Crear sala de reuniones
static func create_meeting_room(tile_config: OfficeTileConfig) -> RoomTemplate:
	var template = RoomTemplate.new(RoomType.MEETING_ROOM, 14, 10)
	
	# Piso alfombrado
	for y in range(template.height):
		for x in range(template.width):
			template.set_tile(x, y, tile_config.floor_carpet)
	
	# Paredes exteriores (similar a oficina privada)
	for x in range(template.width):
		if x == 0:
			template.set_tile(x, 0, tile_config.wall_corner_top_left)
			template.set_tile(x, template.height - 1, tile_config.wall_corner_bottom_left)
		elif x == template.width - 1:
			template.set_tile(x, 0, tile_config.wall_corner_top_right)
			template.set_tile(x, template.height - 1, tile_config.wall_corner_bottom_right)
		else:
			template.set_tile(x, 0, tile_config.wall_horizontal_top)
			template.set_tile(x, template.height - 1, tile_config.wall_horizontal_bottom)
	
	for y in range(1, template.height - 1):
		template.set_tile(0, y, tile_config.wall_vertical_left)
		template.set_tile(template.width - 1, y, tile_config.wall_vertical_right)
	
	# Puerta
	var door_x = template.width / 2
	template.set_tile(door_x, 0, tile_config.door_horizontal_closed)
	template.add_entry(Vector2i(door_x, 0), "north")
	
	var desk_scene = "res://scenes/level_objects/mesa.tscn"
	var chair_scene = "res://scenes/level_objects/silla.tscn"
	
	# Mesa de reuniones central (múltiples mesas juntas)
	template.add_furniture(Vector2i(6, 4), desk_scene, 0.0)
	template.add_furniture(Vector2i(7, 4), desk_scene, 0.0)
	template.add_furniture(Vector2i(6, 5), desk_scene, 0.0)
	template.add_furniture(Vector2i(7, 5), desk_scene, 0.0)
	
	# Sillas alrededor
	template.add_furniture(Vector2i(6, 3), chair_scene, 0.0)
	template.add_furniture(Vector2i(7, 3), chair_scene, 0.0)
	template.add_furniture(Vector2i(6, 6), chair_scene, PI)
	template.add_furniture(Vector2i(7, 6), chair_scene, PI)
	template.add_furniture(Vector2i(5, 4), chair_scene, PI/2)
	template.add_furniture(Vector2i(5, 5), chair_scene, PI/2)
	template.add_furniture(Vector2i(8, 4), chair_scene, -PI/2)
	template.add_furniture(Vector2i(8, 5), chair_scene, -PI/2)
	
	# Plantas decorativas en esquinas
	template.set_tile(2, 2, tile_config.plant_large)
	template.set_tile(11, 2, tile_config.plant_large)
	
	# Spawn points
	template.add_spawn_point(Vector2i(7, 8))
	
	# Luz central
	template.add_light_point(Vector2i(7, 5))
	
	return template

# ==================== 📦 BIBLIOTECA DE PLANTILLAS ====================

static func get_all_templates(tile_config: OfficeTileConfig) -> Dictionary:
	return {
		RoomType.CUBICLE_2X2: create_cubicle_2x2(tile_config),
		RoomType.PRIVATE_OFFICE: create_private_office(tile_config),
		RoomType.OPEN_OFFICE: create_open_office(tile_config),
		RoomType.HALLWAY_HORIZONTAL: create_hallway_horizontal(tile_config),
		RoomType.MEETING_ROOM: create_meeting_room(tile_config)
	}

static func get_random_template(tile_config: OfficeTileConfig, room_types: Array[RoomType] = []) -> RoomTemplate:
	if room_types.is_empty():
		room_types = [
			RoomType.CUBICLE_2X2,
			RoomType.PRIVATE_OFFICE,
			RoomType.OPEN_OFFICE,
			RoomType.MEETING_ROOM
		]
	
	var random_type = room_types[randi() % room_types.size()]
	var templates = get_all_templates(tile_config)
	return templates[random_type]
