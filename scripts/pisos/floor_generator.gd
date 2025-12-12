class_name FloorGenerator
extends Node2D

## Configuración de generación
@export var floor_size: Vector2i = Vector2i(120, 120) 
@export var min_room_size: int = 8   
@export var max_room_size: int = 18  
@export var tile_size: int = 64
@export var center_area_size: Vector2i = Vector2i(30, 30)  
@export var debug_connectivity: bool = false

## Referencias a TileMapLayers
@onready var floor_tilemap: TileMapLayer = $FloorGenerator/FloorTileMap
@onready var wall_tilemap: TileMapLayer = $FloorGenerator/WallTileMap
@onready var furniture_container: Node2D = $FloorGenerator/FurnitureContainer

## NUEVO: Sistema de colisiones dinámicas
@onready var collision_container: Node2D = $FloorGenerator/CollisionContainer

## Submódulos
var room_builder: RoomBuilder
var wall_renderer: WallRenderer
var furniture_placer: FurniturePlacer
var hallway_generator: HallwayGenerator
var floor_renderer: FloorRenderer

## Datos generados
var rooms: Array[RoomData] = []
var hallways: Array[Rect2i] = []
var center_room: RoomData
var selected_floor_type: int = 1
var floor_grid: Dictionary = {}
var room_connections: Dictionary = {}

func _ready():
	# Crear contenedor de colisiones si no existe
	if not collision_container:
		collision_container = Node2D.new()
		collision_container.name = "CollisionContainer"
		$FloorGenerator.add_child(collision_container)
	
	_initialize_modules()
	generate_floor()

func _initialize_modules():
	room_builder = RoomBuilder.new()
	wall_renderer = WallRenderer.new(wall_tilemap, tile_size)
	hallway_generator = HallwayGenerator.new()
	floor_renderer = FloorRenderer.new(floor_tilemap, wall_tilemap, tile_size)
	furniture_placer = FurniturePlacer.new(furniture_container, tile_size, wall_tilemap)

func generate_floor():
	clear_floor()
	
	selected_floor_type = randi_range(1, 6)
	
	# 1. Crear área central
	var center = floor_size / 2
	var center_rect = Rect2i(center - center_area_size / 2, center_area_size)
	center_room = RoomData.new(center_rect, RoomData.RoomType.CUBICLE_AREA)
	center_room.floor_type = selected_floor_type
	center_room.is_central = true
	rooms.append(center_room)
	
	# 2. Generar habitaciones alrededor
	_generate_surrounding_rooms(center_rect)
	
	print("🏗️ Habitaciones generadas: ", rooms.size())
	
	# 3. Asignar tipos
	_assign_room_types()
	
	# 4. Generar pasillos
	hallways = hallway_generator.generate_hallways(rooms, center_room)
	print("🛤️ Pasillos generados: ", hallways.size())
	
	# 5. Renderizar pisos
	floor_grid = floor_renderer.render_floors(rooms, hallways, selected_floor_type, floor_size)
	print("🟫 Tiles de piso: ", floor_grid.size())
	
	# 6. Renderizar paredes (SIN COLISIONES EN TILESET)
	_render_walls()
	
	# 7. Renderizar paredes exteriores
	floor_renderer.render_outer_walls(floor_size)
	
	# 8. Añadir colisiones dinámicas (EXCLUYENDO ABERTURAS)
	_add_dynamic_collisions()
	
	# 9. Colocar muebles
	furniture_placer.populate_rooms(rooms)
	
	# 10. Debug opcional
	if debug_connectivity:
		_draw_debug_connectivity()
	
	print("✓ Piso generado: %d habitaciones, %d pasillos" % [rooms.size(), hallways.size()])
	
func _add_dynamic_collisions():
	"""Añade colisiones solo donde hay paredes (excluyendo aberturas y habitación central)"""
	if not wall_tilemap or not collision_container:
		return
	
	print("\n🔨 Añadiendo colisiones dinámicas...")
	
	# Limpiar colisiones anteriores
	for child in collision_container.get_children():
		child.queue_free()
	
	var wall_tiles_with_collision: Dictionary = {}
	var collision_count = 0
	
	# 1. Recolectar todos los tiles de pared REALES
	for room in rooms:
		if room.is_central:
			print("  ⏭️ Saltando habitación central (sin paredes)")
			continue
		
		var rect = room.rect
		
		# Verificar si esta habitación es muy pequeña (podría causar problemas)
		if rect.size.x < 3 or rect.size.y < 3:
			print("  ⚠️ Habitación muy pequeña, saltando: ", rect)
			continue
		
		# Esquinas - SIEMPRE con colisión (excepto si son aberturas)
		var corners = [
			Vector2i(rect.position.x, rect.position.y),
			Vector2i(rect.end.x - 1, rect.position.y),
			Vector2i(rect.position.x, rect.end.y - 1),
			Vector2i(rect.end.x - 1, rect.end.y - 1)
		]
		
		for corner in corners:
			if not _is_opening_position(corner, room):
				wall_tiles_with_collision[corner] = true
		
		# Pared superior (excluir aberturas)
		for x in range(rect.position.x + 1, rect.end.x - 1):
			var pos = Vector2i(x, rect.position.y)
			if not _is_opening_position(pos, room):
				wall_tiles_with_collision[pos] = true
		
		# Pared inferior (excluir aberturas)
		for x in range(rect.position.x + 1, rect.end.x - 1):
			var pos = Vector2i(x, rect.end.y - 1)
			if not _is_opening_position(pos, room):
				wall_tiles_with_collision[pos] = true
		
		# Pared izquierda (excluir aberturas)
		for y in range(rect.position.y + 1, rect.end.y - 1):
			var pos = Vector2i(rect.position.x, y)
			if not _is_opening_position(pos, room):
				wall_tiles_with_collision[pos] = true
		
		# Pared derecha (excluir aberturas)
		for y in range(rect.position.y + 1, rect.end.y - 1):
			var pos = Vector2i(rect.end.x - 1, y)
			if not _is_opening_position(pos, room):
				wall_tiles_with_collision[pos] = true
	
	# 2. También añadir colisiones para las PAREDES EXTERIORES
	# (renderizadas por floor_renderer.render_outer_walls())
	print("  📐 Añadiendo paredes exteriores...")
	_add_outer_wall_collisions(wall_tiles_with_collision)
	
	# 3. Crear StaticBody2D con colisiones para CADA tile de pared
	for tile_pos in wall_tiles_with_collision.keys():
		_create_collision_at(tile_pos)
		collision_count += 1
	
	print("✅ %d colisiones dinámicas creadas (0 en aberturas, 0 en área central)" % collision_count)
	if debug_connectivity:
		_debug_draw_collisions()
func _add_outer_wall_collisions(wall_tiles_dict: Dictionary):
	"""Añade colisiones para las paredes exteriores del nivel"""
	if not wall_tilemap:
		return
	
	var margin = 0  # Mismo que en floor_renderer.render_outer_walls()
	
	# Esquinas exteriores
	wall_tiles_dict[Vector2i(margin, margin)] = true
	wall_tiles_dict[Vector2i(floor_size.x - 1 - margin, margin)] = true
	wall_tiles_dict[Vector2i(margin, floor_size.y - 1 - margin)] = true
	wall_tiles_dict[Vector2i(floor_size.x - 1 - margin, floor_size.y - 1 - margin)] = true
	
	# Paredes horizontales superiores (excepto en aberturas)
	for x in range(1, floor_size.x - 1):
		var pos = Vector2i(x, margin)
		# Verificar que no sea una abertura conectando con otra habitación
		if not _is_any_opening(pos):
			wall_tiles_dict[pos] = true
	
	# Paredes horizontales inferiores (excepto en aberturas)
	for x in range(1, floor_size.x - 1):
		var pos = Vector2i(x, floor_size.y - 1 - margin)
		if not _is_any_opening(pos):
			wall_tiles_dict[pos] = true
	
	# Paredes verticales izquierdas (excepto en aberturas)
	for y in range(1, floor_size.y - 1):
		var pos = Vector2i(margin, y)
		if not _is_any_opening(pos):
			wall_tiles_dict[pos] = true
	
	# Paredes verticales derechas (excepto en aberturas)
	for y in range(1, floor_size.y - 1):
		var pos = Vector2i(floor_size.x - 1 - margin, y)
		if not _is_any_opening(pos):
			wall_tiles_dict[pos] = true

func _is_any_opening(pos: Vector2i) -> bool:
	for room in rooms:
		if _is_opening_position(pos, room):
			return true
	return false
		
func _is_opening_position(pos: Vector2i, room: RoomData) -> bool:
	if room.openings.is_empty():
		return false
	
	for opening in room.openings:
		# Coincidencia exacta
		if pos == opening:
			return true
		
		# Para aberturas de 2 tiles de ancho
		var is_horizontal = (opening.y == room.rect.position.y or opening.y == room.rect.end.y - 1)
		if is_horizontal:
			if pos == opening + Vector2i(1, 0) or pos == opening + Vector2i(-1, 0):
				return true
		else:
			if pos == opening + Vector2i(0, 1) or pos == opening + Vector2i(0, -1):
				return true
	return false

func _create_collision_at(tile_pos: Vector2i):
	"""Crea una StaticBody2D con CollisionShape2D en una posición específica"""
	var static_body = StaticBody2D.new()
	static_body.name = "WallCollision_%d_%d" % [tile_pos.x, tile_pos.y]
	
	var collision_shape = CollisionShape2D.new()
	var rectangle_shape = RectangleShape2D.new()
	rectangle_shape.size = Vector2(tile_size, tile_size)
	collision_shape.shape = rectangle_shape
	
	# Posición en world space
	static_body.position = Vector2(tile_pos) * tile_size + Vector2(tile_size / 2.0, tile_size / 2.0)
	
	# Configurar layers (layer 1 = mundo)
	static_body.collision_layer = 1
	static_body.collision_mask = 1  # Colisiona con jugadores y enemigos
	
	static_body.add_child(collision_shape)
	collision_container.add_child(static_body)

func _generate_surrounding_rooms(center_rect: Rect2i):
	var margin = 5
	
	var top_area = Rect2i(
		Vector2i(margin, margin),
		Vector2i(floor_size.x - margin * 2, center_rect.position.y - margin * 2)
	)
	
	var bottom_area = Rect2i(
		Vector2i(margin, center_rect.end.y + margin),
		Vector2i(floor_size.x - margin * 2, floor_size.y - center_rect.end.y - margin * 2)
	)
	
	var left_area = Rect2i(
		Vector2i(margin, center_rect.position.y),
		Vector2i(center_rect.position.x - margin * 2, center_rect.size.y)
	)
	
	var right_area = Rect2i(
		Vector2i(center_rect.end.x + margin, center_rect.position.y),
		Vector2i(floor_size.x - center_rect.end.x - margin * 2, center_rect.size.y)
	)
	
	var areas = [top_area, bottom_area, left_area, right_area]
	for area in areas:
		if area.size.x >= min_room_size and area.size.y >= min_room_size:
			var zone_rooms = room_builder.generate_rooms_bsp(area, min_room_size, max_room_size)
			for room in zone_rooms:
				room.floor_type = selected_floor_type
			rooms.append_array(zone_rooms)

func _assign_room_types():
	for room in rooms:
		if room.is_central:
			continue
			
		var area = room.rect.size.x * room.rect.size.y
		
		if area < 30:
			room.type = RoomData.RoomType.STORAGE
		elif area < 60:
			room.type = RoomData.RoomType.OFFICE_SMALL
		elif area < 120:
			var rand = randf()
			if rand < 0.25:
				room.type = RoomData.RoomType.OFFICE_LARGE
			elif rand < 0.5:
				room.type = RoomData.RoomType.MEETING_ROOM
			elif rand < 0.75:
				room.type = RoomData.RoomType.CUBICLE_AREA
			else:
				room.type = RoomData.RoomType.BREAK_ROOM
		else:
			room.type = RoomData.RoomType.CUBICLE_AREA

func _render_walls():
	if not wall_tilemap:
		return
	
	for room in rooms:
		if not room.is_central:
			wall_renderer.draw_room_walls(room)
		else:
			print("  🏢 Habitación central sin paredes (área abierta)")

func clear_floor():
	rooms.clear()
	hallways.clear()
	floor_grid.clear()
	room_connections.clear()
	
	if floor_tilemap:
		floor_tilemap.clear()
	if wall_tilemap:
		wall_tilemap.clear()
	if furniture_container:
		for child in furniture_container.get_children():
			child.queue_free()
	if collision_container:
		for child in collision_container.get_children():
			child.queue_free()

func _draw_debug_connectivity():
	var debug_container = Node2D.new()
	debug_container.name = "DebugConnectivity"
	debug_container.z_index = 100
	add_child(debug_container)
func _debug_draw_collisions():
	"""DEBUG: Dibuja marcadores donde se crearon colisiones"""
	var debug_layer = TileMapLayer.new()
	debug_layer.tile_set = wall_tilemap.tile_set if wall_tilemap else null
	debug_layer.name = "DebugCollisions"
	debug_layer.z_index = 1000
	add_child(debug_layer)
	
	var debug_count = 0
	for child in collision_container.get_children():
		if child is StaticBody2D:
			# Convertir posición world a tile
			var world_pos = child.position
			var tile_pos = Vector2i(
				floor(world_pos.x / tile_size),
				floor(world_pos.y / tile_size)
			)
			# Marcar con tile rojo (usa un tile ID que tengas)
			debug_layer.set_cell(tile_pos, 99, Vector2i.ZERO)  # Cambia 99 por un tile visible
			debug_count += 1
	
	print("  🔍 DEBUG: %d colisiones marcadas en rojo" % debug_count)
