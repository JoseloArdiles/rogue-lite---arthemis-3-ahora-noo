class_name FurniturePlacer
extends RefCounted

var furniture_container: Node2D
var tile_size: int
var occupied_tiles: Dictionary = {}
var wall_tilemap: TileMapLayer
var furniture_density = 0.6
# Configuración de colisiones por tipo de mueble
var collision_settings = {
	FurnitureData.FurnitureType.DESK: {"has_collision": true, "size_mult": Vector2(0.9, 0.9)},
	FurnitureData.FurnitureType.CHAIR: {"has_collision": true, "size_mult": Vector2(0.6, 0.6)},
	FurnitureData.FurnitureType.PC: {"has_collision": true, "size_mult": Vector2(0.8, 0.8)},
	FurnitureData.FurnitureType.SHELF: {"has_collision": true, "size_mult": Vector2(0.9, 0.7)},
	FurnitureData.FurnitureType.LIBRARY: {"has_collision": true, "size_mult": Vector2(1.0, 0.9)},
	FurnitureData.FurnitureType.PRINTER: {"has_collision": true, "size_mult": Vector2(0.7, 0.7)},
	FurnitureData.FurnitureType.WATER_DISPENSER: {"has_collision": true, "size_mult": Vector2(0.6, 0.8)},
	FurnitureData.FurnitureType.WHITEBOARD: {"has_collision": true, "size_mult": Vector2(0.9, 0.6)},
	FurnitureData.FurnitureType.TRASH: {"has_collision": false},  # La basura no bloquea
	FurnitureData.FurnitureType.PLANT: {"has_collision": false}   # Plantas decorativas
}

func _init(p_container: Node2D, p_tile_size: int, p_wall_tilemap: TileMapLayer = null):
	furniture_container = p_container
	tile_size = p_tile_size
	wall_tilemap = p_wall_tilemap

func clear_occupied_tiles():
	occupied_tiles.clear()

func populate_rooms(rooms: Array[RoomData]):
	for room in rooms:
		match room.type:
			RoomData.RoomType.OFFICE_SMALL:
				_populate_small_office(room)
			RoomData.RoomType.OFFICE_LARGE:
				_populate_large_office(room)
			RoomData.RoomType.CUBICLE_AREA:
				_populate_cubicle_area(room)
			RoomData.RoomType.MEETING_ROOM:
				_populate_meeting_room(room)
			RoomData.RoomType.STORAGE:
				_populate_storage(room)
			RoomData.RoomType.BREAK_ROOM:
				_populate_break_room(room)

## MÉTODO PRINCIPAL PARA COLOCAR MUEBLES CON COLISIÓN
func _place_furniture(type: FurnitureData.FurnitureType, pos: Vector2i, dir: FurnitureData.Direction):
	var config = collision_settings.get(type, {"has_collision": false})
	var texture_path = FurnitureData.get_texture_path(type, dir, randi() % 2)
	
	if texture_path == "" or not FileAccess.file_exists(texture_path):
		return
	
	var world_pos = Vector2(pos) * tile_size
	var center_offset = Vector2(tile_size, tile_size) / 2
	
	if config.has_collision:
		# Crear StaticBody2D con colisión
		var static_body = _create_furniture_with_collision(type, world_pos, dir, texture_path, config)
		furniture_container.add_child(static_body)
	else:
		# Solo sprite sin colisión
		var sprite = Sprite2D.new()
		sprite.texture = load(texture_path)
		sprite.position = world_pos + center_offset
		sprite.z_index = 1
		furniture_container.add_child(sprite)
	
	_mark_tile_occupied(pos)

func _create_furniture_with_collision(type: FurnitureData.FurnitureType, position: Vector2, 
									 _dir: FurnitureData.Direction, texture_path: String, 
									 config: Dictionary) -> StaticBody2D:
	"""Crea un mueble con StaticBody2D y colisión"""
	var static_body = StaticBody2D.new()
	static_body.position = position
	
	# Nombre descriptivo para debugging
	var type_name = FurnitureData.FurnitureType.keys()[type]
	static_body.name = "Static_" + type_name
	
	# Configurar capas de colisión (layer 1 = mundo)
	static_body.collision_layer = 1  # Colisiona con jugadores
	static_body.collision_mask = 1   # Recibe colisiones de jugadores
	
	# Crear CollisionShape2D
	var collision_shape = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	
	# Tamaño de la colisión (por defecto 80% del tile)
	var size_mult = config.get("size_mult", Vector2(0.8, 0.8))
	shape.size = Vector2(tile_size, tile_size) * size_mult
	
	collision_shape.shape = shape
	collision_shape.position = Vector2(tile_size, tile_size) / 2
	static_body.add_child(collision_shape)
	
	# Crear Sprite
	var sprite = Sprite2D.new()
	sprite.texture = load(texture_path)
	sprite.position = Vector2(tile_size, tile_size) / 2
	sprite.z_index = 1
	static_body.add_child(sprite)
	
	return static_body

## MÉTODOS PARA MUEBLES ESPECIALES (sin colisión)
func _place_plant(pos: Vector2i, plant_type: int):
	var sprite = Sprite2D.new()
	var texture_path = ""
	
	match plant_type:
		1: texture_path = "res://assets/OFFICE2/varios/PLANT.png"
		2: texture_path = "res://assets/OFFICE2/varios/PANT2.png"
		3: texture_path = "res://assets/OFFICE2/varios/PLANT3.png"
	
	if FileAccess.file_exists(texture_path):
		sprite.texture = load(texture_path)
		sprite.position = Vector2(pos) * tile_size + Vector2(tile_size, tile_size) / 2
		sprite.z_index = 1
		furniture_container.add_child(sprite)
		_mark_tile_occupied(pos)

func _place_paper_stack(pos: Vector2i):
	var paper_num = randi() % 3 + 1
	var sprite = Sprite2D.new()
	var paper_path = "res://assets/OFFICE2/varios/PAPER%d.png" % paper_num
	
	if FileAccess.file_exists(paper_path):
		sprite.texture = load(paper_path)
		sprite.position = Vector2(pos) * tile_size + Vector2(tile_size, tile_size) / 2
		sprite.z_index = 1
		furniture_container.add_child(sprite)
		_mark_tile_occupied(pos)

func _place_whiteboard(pos: Vector2i, variant: int):
	var sprite = Sprite2D.new()
	var texture_path = ""
	
	if variant == 0:
		texture_path = "res://assets/OFFICE2/varios/WHITE_BOARD_FRONT_CLEAN.png"
	else:
		texture_path = "res://assets/OFFICE2/varios/WHITE_BOARD_FRONT_WRITENG.png"
	
	if FileAccess.file_exists(texture_path):
		sprite.texture = load(texture_path)
		sprite.position = Vector2(pos) * tile_size + Vector2(tile_size, tile_size) / 2
		sprite.z_index = 1
		furniture_container.add_child(sprite)
		_mark_tile_occupied(pos)

## NUEVO: Verifica si hay una pared en la posiciÃ³n
func _is_wall_at(pos: Vector2i) -> bool:
	if not wall_tilemap:
		return false
	var cell_data = wall_tilemap.get_cell_source_id(pos)
	return cell_data != -1  # -1 significa celda vacÃ­a

## NUEVO: Verifica si la posiciÃ³n es segura para muebles (no hay pared ni ocupado)
func _is_safe_position(pos: Vector2i, room: RoomData) -> bool:
	return _is_in_room_bounds(pos, room) and not _is_tile_occupied(pos) and not _is_wall_at(pos)

## Oficina pequeÃ±a con orientaciones variadas
func _populate_small_office(room: RoomData):
	var _center = room.rect.get_center()
	var desk_direction = _get_desk_direction(room)
	var desk_pos = _get_desk_position(room, desk_direction)
	
	if _is_safe_position(desk_pos, room):
		_place_furniture(FurnitureData.FurnitureType.PC, desk_pos, desk_direction)
		
		# 🎯 MÁS ESPACIO PARA LA SILLA
		var chair_pos = _get_chair_position(desk_pos, desk_direction)
		
		# Mover la silla un tile más lejos si la posición inicial está ocupada o no es segura
		if not _is_safe_position(chair_pos, room):
			# Intentar posición alternativa (2 tiles de distancia)
			if desk_direction == FurnitureData.Direction.FRONT:
				chair_pos = desk_pos + Vector2i(0, 2)
			elif desk_direction == FurnitureData.Direction.BACK:
				chair_pos = desk_pos + Vector2i(0, -2)
			elif desk_direction == FurnitureData.Direction.LEFT:
				chair_pos = desk_pos + Vector2i(2, 0)
			elif desk_direction == FurnitureData.Direction.RIGHT:
				chair_pos = desk_pos + Vector2i(-2, 0)
			
		
		if _is_safe_position(chair_pos, room):
			var chair_dir = _get_opposite_direction(desk_direction)
			_place_furniture(FurnitureData.FurnitureType.CHAIR, chair_pos, chair_dir)
	
	# Colocar Estante (usando un margen de +3 en lugar de +2)
	if room.rect.size.x > 6:
		var shelf_pos = Vector2i(room.rect.position.x + 3, room.rect.position.y + 3) # +3 en lugar de +2
		if _is_safe_position(shelf_pos, room):
			_place_furniture(FurnitureData.FurnitureType.SHELF, shelf_pos, FurnitureData.Direction.FRONT)
	
	# Colocar Planta (usando un margen de end.x - 3 y position.y + 3)
	if room.rect.size.x > 5 and room.rect.size.y > 5:
		var plant_pos = Vector2i(room.rect.end.x - 3, room.rect.position.y + 3)
		if _is_safe_position(plant_pos, room):
			_place_plant(plant_pos, randi() % 3 + 1)
	
	# Colocar Basura (usando un margen de -3)
	var trash_pos = Vector2i(room.rect.end.x - 3, room.rect.end.y - 3)
	if _is_safe_position(trash_pos, room):
		_place_furniture(FurnitureData.FurnitureType.TRASH, trash_pos, FurnitureData.Direction.FRONT)

## Determina la direcciÃ³n del escritorio basÃ¡ndose en la abertura
func _get_desk_direction(room: RoomData) -> FurnitureData.Direction:
	if not room.has_door:
		return FurnitureData.Direction.FRONT
	
	var opening = room.door_position
	var _center = room.rect.get_center()
	
	# La dirección del escritorio se basa en la pared donde está la puerta
	if opening.y <= room.rect.position.y + 1:
		return FurnitureData.Direction.FRONT # Puerta en pared superior
	elif opening.y >= room.rect.end.y - 2:
		return FurnitureData.Direction.BACK # Puerta en pared inferior
	elif opening.x <= room.rect.position.x + 1:
		return FurnitureData.Direction.LEFT # Puerta en pared izquierda
	elif opening.x >= room.rect.end.x - 2:
		return FurnitureData.Direction.RIGHT # Puerta en pared derecha
	
	return FurnitureData.Direction.FRONT

## Obtiene la posiciÃ³n del escritorio segÃºn su direcciÃ³n
func _get_desk_position(room: RoomData, direction: FurnitureData.Direction) -> Vector2i:
	var center = room.rect.get_center()
	
	# Colocar el escritorio en una posición central, pero alejada de la pared donde mira
	match direction:
		FurnitureData.Direction.FRONT:
			return Vector2i(center.x, room.rect.position.y + 2)
		FurnitureData.Direction.BACK:
			return Vector2i(center.x, room.rect.end.y - 3)
		FurnitureData.Direction.LEFT:
			return Vector2i(room.rect.position.x + 2, center.y)
		FurnitureData.Direction.RIGHT:
			return Vector2i(room.rect.end.x - 3, center.y)
	
	return center

## Obtiene la posiciÃ³n de la silla segÃºn la direcciÃ³n del escritorio
func _get_chair_position(desk_pos: Vector2i, desk_direction: FurnitureData.Direction) -> Vector2i:
	# La silla siempre se coloca en el tile opuesto a donde mira el escritorio
	match desk_direction:
		FurnitureData.Direction.FRONT:
			return desk_pos + Vector2i(0, 1)
		FurnitureData.Direction.BACK:
			return desk_pos + Vector2i(0, -1)
		FurnitureData.Direction.LEFT:
			return desk_pos + Vector2i(1, 0)
		FurnitureData.Direction.RIGHT:
			return desk_pos + Vector2i(-1, 0)
	
	return desk_pos

## DirecciÃ³n opuesta
func _get_opposite_direction(direction: FurnitureData.Direction) -> FurnitureData.Direction:
	# Útil para saber la orientación de la silla
	match direction:
		FurnitureData.Direction.FRONT:
			return FurnitureData.Direction.BACK
		FurnitureData.Direction.BACK:
			return FurnitureData.Direction.FRONT
		FurnitureData.Direction.LEFT:
			return FurnitureData.Direction.RIGHT
		FurnitureData.Direction.RIGHT:
			return FurnitureData.Direction.LEFT
	
	return FurnitureData.Direction.FRONT

## Oficina grande con mÃºltiples orientaciones
func _populate_large_office(room: RoomData):
	var center = room.rect.get_center()
	
	# Escritorio principal con orientaciÃ³n variada
	var desk_dir = _get_desk_direction(room)
	var desk_pos = _get_desk_position(room, desk_dir)
	
	if _is_safe_position(desk_pos, room):  # CAMBIADO
		_place_furniture(FurnitureData.FurnitureType.PC, desk_pos, desk_dir)
		
		var chair_pos = _get_chair_position(desk_pos, desk_dir)
		if _is_safe_position(chair_pos, room):  # CAMBIADO
			_place_furniture(FurnitureData.FurnitureType.CHAIR, chair_pos, _get_opposite_direction(desk_dir))
	
	# Biblioteca lateral
	if room.rect.size.x > 8:
		var lib_pos = Vector2i(room.rect.end.x - 3, center.y)
		if _is_safe_position(lib_pos, room):  # CAMBIADO
			_place_furniture(FurnitureData.FurnitureType.LIBRARY, lib_pos, FurnitureData.Direction.LEFT)
	
	# Plantas
	var plant_positions = [
		Vector2i(room.rect.position.x + 1, room.rect.position.y + 1),
		Vector2i(room.rect.end.x - 2, room.rect.position.y + 1)
	]
	
	for i in range(plant_positions.size()):
		var pos = plant_positions[i]
		if _is_safe_position(pos, room):  # CAMBIADO
			_place_plant(pos, 1 if i == 0 else randi() % 2 + 2)
	
	# Estante con orientaciÃ³n variada
	var shelf_pos = Vector2i(room.rect.position.x + 2, center.y)
	if _is_safe_position(shelf_pos, room):  # CAMBIADO
		_place_furniture(FurnitureData.FurnitureType.SHELF, shelf_pos, FurnitureData.Direction.RIGHT)
	
	# Basurero
	var trash_pos = Vector2i(room.rect.end.x - 2, room.rect.end.y - 2)
	if _is_safe_position(trash_pos, room):  # CAMBIADO
		_place_furniture(FurnitureData.FurnitureType.TRASH, trash_pos, FurnitureData.Direction.FRONT)

## Ãrea de cubÃ­culos con orientaciones variadas
func _populate_cubicle_area(room: RoomData):
	var spacing = 4
	var desk_count = 0
	var max_desks = (room.rect.size.x / spacing) * (room.rect.size.y / spacing) * furniture_density
	
	# Alternar orientaciones
	var directions = [
		FurnitureData.Direction.FRONT,
		FurnitureData.Direction.BACK,
		FurnitureData.Direction.LEFT,
		FurnitureData.Direction.RIGHT
	]
	
	for x in range(room.rect.position.x + 2, room.rect.end.x - 2, spacing):
			for y in range(room.rect.position.y + 2, room.rect.end.y - 2, spacing):
				
				# 🎯 USAR DENSIDAD PARA COLOCAR MENOS MUEBLES
				# La probabilidad de colocar un mueble es inversamente proporcional a la densidad
				# Si density es 0.6, el umbral es 0.15 / 0.6 = 0.25. 
				# Si randf() (0.0 a 1.0) es mayor que 0.25 (75% de probabilidad), se coloca el mueble.
				# Aseguramos que la probabilidad de colocación se ajuste a la densidad deseada.
				if randf() < furniture_density and desk_count < max_desks:
					var desk_pos = Vector2i(x, y)
					if _is_safe_position(desk_pos, room):
						
						# 1. Colocar el PC/Escritorio (se asume lógica de _place_furniture aquí)
						# Por simplicidad, tomaremos una dirección aleatoria para el escritorio.
						var desk_dir = directions[randi() % directions.size()]
						_place_furniture(FurnitureData.FurnitureType.PC, desk_pos, desk_dir)
						
						# 2. Colocar la Silla
						var chair_pos = _get_chair_position(desk_pos, desk_dir)
						if _is_safe_position(chair_pos, room):
							var chair_dir = _get_opposite_direction(desk_dir)
							_place_furniture(FurnitureData.FurnitureType.CHAIR, chair_pos, chair_dir)
							
						desk_count += 1
					
					# Plantas pequeÃ±as ocasionales
					if desk_count % 5 == 0:
						var plant_pos = desk_pos + Vector2i(2, 0)
						if _is_safe_position(plant_pos, room):  # CAMBIADO
							_place_plant(plant_pos, randi() % 2 + 2)
	
	# Impresora
	var printer_pos = room.rect.get_center() + Vector2i(3, 0)
	if _is_safe_position(printer_pos, room):  # CAMBIADO
		_place_furniture(FurnitureData.FurnitureType.PRINTER, printer_pos, FurnitureData.Direction.FRONT)
	
	# Pilas de papel
	for i in range(3):
		var paper_pos = Vector2i(
			randi_range(room.rect.position.x + 2, room.rect.end.x - 3),
			randi_range(room.rect.position.y + 2, room.rect.end.y - 3)
		)
		if _is_safe_position(paper_pos, room):  # CAMBIADO
			_place_paper_stack(paper_pos)

func _populate_meeting_room(room: RoomData):
	var center = room.rect.get_center()
	
	# Pizarra en pared frontal
	var board_pos = Vector2i(center.x, room.rect.position.y + 1)
	if _is_safe_position(board_pos, room):  # CAMBIADO
		var board_variant = randi() % 2
		_place_whiteboard(board_pos, board_variant)
	
	# Sillas en filas
	var rows = 3
	var seats_per_row = min(6, room.rect.size.x - 4)
	for row in range(rows):
		for i in range(seats_per_row):
			var chair_pos = Vector2i(
				room.rect.position.x + 2 + i,
				center.y + row
			)
			if _is_safe_position(chair_pos, room):  # CAMBIADO
				_place_furniture(FurnitureData.FurnitureType.CHAIR, chair_pos, FurnitureData.Direction.FRONT)
	
	# Plantas en esquinas
	var corners = [
		Vector2i(room.rect.position.x + 1, room.rect.end.y - 2),
		Vector2i(room.rect.end.x - 2, room.rect.end.y - 2)
	]
	for corner in corners:
		if _is_safe_position(corner, room):  # CAMBIADO
			_place_plant(corner, 1)

func _populate_storage(room: RoomData):
	# Estantes con diferentes orientaciones
	var directions = [FurnitureData.Direction.FRONT, FurnitureData.Direction.BACK, 
					  FurnitureData.Direction.LEFT, FurnitureData.Direction.RIGHT]
	
	for x in range(room.rect.position.x + 1, room.rect.end.x - 1, 2):
		if randf() > 0.2:
			var shelf_pos = Vector2i(x, room.rect.position.y + 1)
			if _is_safe_position(shelf_pos, room):  # CAMBIADO
				var dir = directions.pick_random()
				_place_furniture(FurnitureData.FurnitureType.SHELF, shelf_pos, dir)
	
	for x in range(room.rect.position.x + 1, room.rect.end.x - 1, 2):
		if randf() > 0.3:
			var shelf_pos = Vector2i(x, room.rect.end.y - 2)
			if _is_safe_position(shelf_pos, room):  # CAMBIADO
				_place_furniture(FurnitureData.FurnitureType.SHELF, shelf_pos, FurnitureData.Direction.FRONT)
	
	# Muchas pilas de papel
	for i in range(6):
		var paper_pos = Vector2i(
			randi_range(room.rect.position.x + 1, room.rect.end.x - 2),
			randi_range(room.rect.position.y + 2, room.rect.end.y - 2)
		)
		if _is_safe_position(paper_pos, room):  # CAMBIADO
			_place_paper_stack(paper_pos)
	
	# Biblioteca
	if room.rect.size.x > 8:
		var lib_pos = Vector2i(room.rect.end.x - 2, room.rect.position.y + 2)
		if _is_safe_position(lib_pos, room):  # CAMBIADO
			_place_furniture(FurnitureData.FurnitureType.LIBRARY, lib_pos, FurnitureData.Direction.LEFT)

func _populate_break_room(room: RoomData):
	var center = room.rect.get_center()
	
	# Dispensador de agua
	var dispenser_pos = Vector2i(room.rect.position.x + 2, room.rect.position.y + 2)
	if _is_safe_position(dispenser_pos, room):  # CAMBIADO
		_place_furniture(FurnitureData.FurnitureType.WATER_DISPENSER, dispenser_pos, FurnitureData.Direction.FRONT)
	
	# Sillas alrededor
	for i in range(4):
		var chair_pos = center + Vector2i(i - 2, 0)
		if _is_safe_position(chair_pos, room):  # CAMBIADO
			_place_furniture(FurnitureData.FurnitureType.CHAIR, chair_pos, FurnitureData.Direction.BACK)
	
	for i in range(4):
		var chair_pos = center + Vector2i(i - 2, 2)
		if _is_safe_position(chair_pos, room):  # CAMBIADO
			_place_furniture(FurnitureData.FurnitureType.CHAIR, chair_pos, FurnitureData.Direction.FRONT)
	
	# Plantas grandes
	var plant_positions = [
		Vector2i(room.rect.position.x + 1, room.rect.position.y + 1),
		Vector2i(room.rect.end.x - 2, room.rect.end.y - 2)
	]
	for pos in plant_positions:
		if _is_safe_position(pos, room):  # CAMBIADO
			_place_plant(pos, 1)
	
	# Basurero
	var trash_pos = Vector2i(room.rect.end.x - 2, room.rect.position.y + 1)
	if _is_safe_position(trash_pos, room):  # CAMBIADO
		_place_furniture(FurnitureData.FurnitureType.TRASH, trash_pos, FurnitureData.Direction.FRONT)


func _is_tile_occupied(pos: Vector2i) -> bool:
	return occupied_tiles.get(pos, false)

func _mark_tile_occupied(pos: Vector2i):
	occupied_tiles[pos] = true

func _is_in_room_bounds(pos: Vector2i, room: RoomData, margin: int = 1) -> bool:
	return pos.x >= room.rect.position.x + margin and \
		   pos.x < room.rect.end.x - margin and \
		   pos.y >= room.rect.position.y + margin and \
		   pos.y < room.rect.end.y - margin
