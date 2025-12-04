extends Node
class_name OfficeLayoutGenerator

## 🏢 GENERADOR DE LAYOUTS REALISTAS DE OFICINA
## Crea distribuciones coherentes basadas en plantillas

# ==================== CONFIGURACIÓN ====================

## Configuración de tiles
var tile_config: OfficeTileConfig = null

## Ancho del layout en tiles
var layout_width: int = 120  # 1920px / 16px = 120 tiles

## Alto del layout en tiles
var layout_height: int = 67  # 1080px / 16px ≈ 67 tiles

## Ancho mínimo de pasillos
var hallway_width: int = 6

## Espaciado entre salas
var room_spacing: int = 2

# ==================== ESTRUCTURA DE DATOS ====================

class LayoutCell:
	var tile_id: int = -1
	var is_occupied: bool = false
	var room_id: int = -1
	var is_hallway: bool = false
	var furniture: Dictionary = {}  # {scene_path, rotation}

class GeneratedLayout:
	var width: int
	var height: int
	var cells: Array[Array]  # Array 2D de LayoutCell
	var rooms: Array[Dictionary]  # Lista de salas colocadas
	var spawn_points: Array[Vector2i]
	var light_points: Array[Vector2i]
	var furniture_objects: Array[Dictionary]
	
	func _init(w: int, h: int) -> void:
		width = w
		height = h
		cells = []
		rooms = []
		spawn_points = []
		light_points = []
		furniture_objects = []
		
		# Inicializar grid
		for y in range(height):
			var row: Array[LayoutCell] = []
			for x in range(width):
				row.append(LayoutCell.new())
			cells.append(row)
	
	func get_cell(x: int, y: int) -> LayoutCell:
		if x >= 0 and x < width and y >= 0 and y < height:
			return cells[y][x]
		return null
	
	func is_area_free(x: int, y: int, w: int, h: int) -> bool:
		for dy in range(h):
			for dx in range(w):
				var cell = get_cell(x + dx, y + dy)
				if not cell or cell.is_occupied:
					return false
		return true
	
	func mark_area_occupied(x: int, y: int, w: int, h: int, room_id: int) -> void:
		for dy in range(h):
			for dx in range(w):
				var cell = get_cell(x + dx, y + dy)
				if cell:
					cell.is_occupied = true
					cell.room_id = room_id

# ==================== GENERACIÓN ====================

func generate_office_layout(config: LevelGeneratorConfig) -> GeneratedLayout:
	print("╔════════════════════════════════════════════╗")
	print("║  🏢 GENERATING OFFICE LAYOUT              ║")
	print("╚════════════════════════════════════════════╝")
	
	# Cargar tile config
	if not tile_config:
		tile_config = _load_tile_config(config)
	
	# Calcular dimensiones
	layout_width = config.base_level_width
	layout_height = config.base_level_height
	
	var layout = GeneratedLayout.new(layout_width, layout_height)
	
	# FASE 1: Generar estructura base (paredes exteriores y pasillos principales)
	_generate_base_structure(layout)
	
	# FASE 2: Dividir en zonas y colocar salas
	_place_rooms(layout, config)
	
	# FASE 3: Conectar salas con pasillos secundarios
	_connect_rooms_with_hallways(layout)
	
	# FASE 4: Colocar muebles destructibles
	_place_furniture(layout, config)
	
	# FASE 5: Agregar detalles (plantas, marcadores)
	_add_decorative_details(layout)
	
	print("✅ Office layout generated successfully")
	print("  └─ Rooms: ", layout.rooms.size())
	print("  └─ Spawn points: ", layout.spawn_points.size())
	print("  └─ Furniture objects: ", layout.furniture_objects.size())
	
	return layout

# ==================== FASE 1: ESTRUCTURA BASE ====================

func _generate_base_structure(layout: GeneratedLayout) -> void:
	print("  ├─ Phase 1: Base structure...")
	
	# Llenar todo con piso básico
	for y in range(layout.height):
		for x in range(layout.width):
			var cell = layout.get_cell(x, y)
			cell.tile_id = tile_config.floor_basic
	
	# Paredes perimetrales
	_create_perimeter_walls(layout)
	
	# Pasillo principal horizontal (centro)
	var main_hallway_y = layout.height / 2.0
	_create_horizontal_hallway(layout, 0, main_hallway_y, layout.width)
	
	# Pasillo principal vertical (centro)
	var main_hallway_x = layout.width / 2.0
	_create_vertical_hallway(layout, main_hallway_x, 0, layout.height)
	
	print("    └─ Main hallways created")

func _create_perimeter_walls(layout: GeneratedLayout) -> void:
	# Superior e inferior
	for x in range(layout.width):
		var top_cell = layout.get_cell(x, 0)
		var bottom_cell = layout.get_cell(x, layout.height - 1)
		
		if x == 0:
			top_cell.tile_id = tile_config.wall_corner_top_left
			bottom_cell.tile_id = tile_config.wall_corner_bottom_left
		elif x == layout.width - 1:
			top_cell.tile_id = tile_config.wall_corner_top_right
			bottom_cell.tile_id = tile_config.wall_corner_bottom_right
		else:
			top_cell.tile_id = tile_config.wall_horizontal_top
			bottom_cell.tile_id = tile_config.wall_horizontal_bottom
		
		top_cell.is_occupied = true
		bottom_cell.is_occupied = true
	
	# Laterales
	for y in range(1, layout.height - 1):
		var left_cell = layout.get_cell(0, y)
		var right_cell = layout.get_cell(layout.width - 1, y)
		
		left_cell.tile_id = tile_config.wall_vertical_left
		right_cell.tile_id = tile_config.wall_vertical_right
		
		left_cell.is_occupied = true
		right_cell.is_occupied = true

func _create_horizontal_hallway(layout: GeneratedLayout, start_x: int, y: int, length: int) -> void:
	for x in range(start_x, start_x + length):
		for dy in range(-hallway_width / 2.0, hallway_width / 2.0):
			var cell = layout.get_cell(x, y + dy)
			if cell and not cell.is_occupied:
				cell.tile_id = tile_config.floor_basic
				cell.is_hallway = true
				cell.is_occupied = true  # Los pasillos están "ocupados"

func _create_vertical_hallway(layout: GeneratedLayout, x: int, start_y: int, length: int) -> void:
	for y in range(start_y, start_y + length):
		for dx in range(-hallway_width / 2.0, hallway_width / 2.0):
			var cell = layout.get_cell(x + dx, y)
			if cell and not cell.is_occupied:
				cell.tile_id = tile_config.floor_basic
				cell.is_hallway = true
				cell.is_occupied = true

# ==================== FASE 2: COLOCACIÓN DE SALAS ====================

func _place_rooms(layout: GeneratedLayout, _config: LevelGeneratorConfig) -> void:
	print("  ├─ Phase 2: Placing rooms...")
	
	# Definir zonas para diferentes tipos de salas
	var zones: Array[Dictionary] = [
		# Zona superior izquierda: cubículos
		{"x": 5, "y": 5, "width": 40, "height": 25, "types": [OfficeRoomTemplates.RoomType.CUBICLE_2X2, OfficeRoomTemplates.RoomType.OPEN_OFFICE]},
		# Zona superior derecha: oficinas privadas
		{"x": 65, "y": 5, "width": 40, "height": 25, "types": [OfficeRoomTemplates.RoomType.PRIVATE_OFFICE, OfficeRoomTemplates.RoomType.MEETING_ROOM]},
		# Zona inferior izquierda: área abierta grande
		{"x": 5, "y": 40, "width": 40, "height": 20, "types": [OfficeRoomTemplates.RoomType.OPEN_OFFICE]},
		# Zona inferior derecha: mix
		{"x": 65, "y": 40, "width": 40, "height": 20, "types": [OfficeRoomTemplates.RoomType.CUBICLE_2X2, OfficeRoomTemplates.RoomType.PRIVATE_OFFICE]}
	]
	
	var room_id = 0
	
	for zone in zones:
		var attempts = 0
		var max_attempts = 20
		var rooms_in_zone = 0
		var max_rooms_per_zone = 3 + randi() % 3  # 3-5 salas por zona
		
		while attempts < max_attempts and rooms_in_zone < max_rooms_per_zone:
			attempts += 1
			
			# Obtener plantilla aleatoria del tipo de zona
			var template = OfficeRoomTemplates.get_random_template(tile_config, zone["types"])
			
			# Intentar colocar en posición aleatoria dentro de la zona
			var try_x = zone["x"] + randi() % (zone["width"] - template.width)
			var try_y = zone["y"] + randi() % (zone["height"] - template.height)
			
			if layout.is_area_free(try_x, try_y, template.width + room_spacing, template.height + room_spacing):
				_place_room_template(layout, template, try_x, try_y, room_id)
				room_id += 1
				rooms_in_zone += 1
				attempts = 0  # Reset intentos tras éxito
	
	print("    └─ Placed ", layout.rooms.size(), " rooms")

func _place_room_template(layout: GeneratedLayout, template: OfficeRoomTemplates.RoomTemplate, offset_x: int, offset_y: int, room_id: int) -> void:
	# Marcar área como ocupada
	layout.mark_area_occupied(offset_x, offset_y, template.width, template.height, room_id)
	
	# Copiar tiles del template al layout
	for y in range(template.height):
		for x in range(template.width):
			var tile_id = template.get_tile(x, y)
			if tile_id != -1:
				var cell = layout.get_cell(offset_x + x, offset_y + y)
				if cell:
					cell.tile_id = tile_id
	
	# Copiar muebles
	for furniture in template.furniture_positions:
		var world_pos = Vector2i(
			offset_x + furniture["position"].x,
			offset_y + furniture["position"].y
		)
		layout.furniture_objects.append({
			"position": world_pos,
			"scene": furniture["scene"],
			"rotation": furniture.get("rotation", 0.0)
		})
	
	# Copiar spawn points
	for spawn in template.spawn_points:
		layout.spawn_points.append(Vector2i(offset_x + spawn.x, offset_y + spawn.y))
	
	# Copiar light points
	for light in template.light_points:
		layout.light_points.append(Vector2i(offset_x + light.x, offset_y + light.y))
	
	# Guardar info de la sala
	layout.rooms.append({
		"id": room_id,
		"type": template.type,
		"position": Vector2i(offset_x, offset_y),
		"size": Vector2i(template.width, template.height),
		"entry_points": template.entry_points
	})

# ==================== FASE 3: CONEXIÓN DE SALAS ====================

func _connect_rooms_with_hallways(layout: GeneratedLayout) -> void:
	print("  ├─ Phase 3: Connecting rooms...")
	
	# Conectar salas cercanas con pasillos cortos
	for i in range(layout.rooms.size()):
		for j in range(i + 1, layout.rooms.size()):
			var room_a = layout.rooms[i]
			var room_b = layout.rooms[j]
			
			var dist = room_a["position"].distance_to(room_b["position"])
			
			# Conectar si están cerca (menos de 30 tiles)
			if dist < 30:
				_create_connection(layout, room_a["position"], room_b["position"])
	
	print("    └─ Rooms connected")

func _create_connection(layout: GeneratedLayout, from: Vector2i, to: Vector2i) -> void:
	var current = from
	var target = to
	
	# Crear camino en L (horizontal primero, luego vertical)
	while current.x != target.x:
		current.x += 1 if current.x < target.x else -1
		var cell = layout.get_cell(current.x, current.y)
		if cell and not cell.is_occupied:
			cell.tile_id = tile_config.floor_basic
			cell.is_hallway = true
			cell.is_occupied = true
	
	while current.y != target.y:
		current.y += 1 if current.y < target.y else -1
		var cell = layout.get_cell(current.x, current.y)
		if cell and not cell.is_occupied:
			cell.tile_id = tile_config.floor_basic
			cell.is_hallway = true
			cell.is_occupied = true

# ==================== FASE 4: MUEBLES ====================

func _place_furniture(layout: GeneratedLayout, _config: LevelGeneratorConfig) -> void:
	print("  ├─ Phase 4: Placing furniture...")
	print("    └─ Furniture count: ", layout.furniture_objects.size())

# ==================== FASE 5: DETALLES DECORATIVOS ====================

func _add_decorative_details(layout: GeneratedLayout) -> void:
	print("  ├─ Phase 5: Adding details...")
	
	# Agregar plantas en pasillos cada cierta distancia
	for y in range(10, layout.height - 10, 15):
		for x in range(10, layout.width - 10, 15):
			var cell = layout.get_cell(x, y)
			if cell and cell.is_hallway and not cell.is_occupied:
				if randf() < 0.3:  # 30% probabilidad
					cell.tile_id = tile_config.plant_small
	
	print("    └─ Decorative details added")

# ==================== HELPERS ====================

func _load_tile_config(_config: LevelGeneratorConfig) -> OfficeTileConfig:
	# Intentar cargar desde recurso
	var config_path = "res://office_tile_config.tres"
	
	if ResourceLoader.exists(config_path):
		var loaded = ResourceLoader.load(config_path)
		print("  ├─ Loaded OfficeTileConfig from: ", config_path)
		return loaded
	else:
		print("  ├─ Using default OfficeTileConfig")
		return OfficeTileConfig.create_default()

## Convertir layout a array simple (para TileMap)
func layout_to_tile_array(layout: GeneratedLayout) -> Array:
	var result: Array = []
	
	for y in range(layout.height):
		for x in range(layout.width):
			var cell = layout.get_cell(x, y)
			result.append(cell.tile_id if cell else -1)
	
	return result

## Obtener todas las posiciones de spawn
func get_spawn_positions(layout: GeneratedLayout) -> Array[Vector2i]:
	return layout.spawn_points

## Obtener todas las posiciones de luz
func get_light_positions(layout: GeneratedLayout) -> Array[Vector2i]:
	return layout.light_points

## Obtener todos los objetos de muebles para instanciar
func get_furniture_objects(layout: GeneratedLayout) -> Array[Dictionary]:
	return layout.furniture_objects
