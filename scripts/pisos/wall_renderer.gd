class_name WallRenderer
extends RefCounted

var wall_tilemap: TileMapLayer
var tile_size: int

func _init(p_wall_tilemap: TileMapLayer, p_tile_size: int):
	wall_tilemap = p_wall_tilemap
	tile_size = p_tile_size

## Dibuja las paredes de una habitación con MÚLTIPLES aberturas
func draw_room_walls(room: RoomData):
	if not wall_tilemap:
		return
	
	var rect = room.rect
	
	# Esquinas
	_place_wall_tile(Vector2i(rect.position.x, rect.position.y), "corner_top_left")
	_place_wall_tile(Vector2i(rect.end.x - 1, rect.position.y), "corner_top_right")
	_place_wall_tile(Vector2i(rect.position.x, rect.end.y - 1), "corner_down_left")
	_place_wall_tile(Vector2i(rect.end.x - 1, rect.end.y - 1), "corner_down_right")
	
	# Paredes superiores (con aberturas si corresponde)
	for x in range(1, rect.size.x - 1):
		var pos = Vector2i(rect.position.x + x, rect.position.y)
		if not _is_opening(pos, room):
			_place_wall_tile(pos, "top")
	
	# Paredes inferiores (con aberturas si corresponde)
	for x in range(1, rect.size.x - 1):
		var pos = Vector2i(rect.position.x + x, rect.end.y - 1)
		if not _is_opening(pos, room):
			_place_wall_tile(pos, "down")
	
	# Paredes izquierdas (con aberturas si corresponde)
	for y in range(1, rect.size.y - 1):
		var pos = Vector2i(rect.position.x, rect.position.y + y)
		if not _is_opening(pos, room):
			_place_wall_tile(pos, "left")
	
	# Paredes derechas (con aberturas si corresponde)
	for y in range(1, rect.size.y - 1):
		var pos = Vector2i(rect.end.x - 1, rect.position.y + y)
		if not _is_opening(pos, room):
			_place_wall_tile(pos, "right")

func _is_opening(pos: Vector2i, room: RoomData) -> bool:
	"""Verifica si una posición es una abertura (NO dibujar pared aquí)"""
	if room.openings.is_empty():
		return false
	
	# Verificar coincidencia exacta
	for opening in room.openings:
		if pos == opening:
			return true
		
		var is_horizontal = (opening.y == room.rect.position.y or opening.y == room.rect.end.y - 1)
		if is_horizontal:
			if pos == opening + Vector2i(1, 0):
				return true
		else:
			# Abertura vertical: también no dibujar tile abajo
			if pos == opening + Vector2i(0, 1):
				return true
	
	return false

func clear_opening_collisions(room: RoomData):
	"""Elimina los tiles (y sus colisiones) donde hay aberturas"""
	if not wall_tilemap or room.openings.is_empty():
		return
	
	for opening in room.openings:
		# Determinar si la abertura es horizontal o vertical
		var is_horizontal = (opening.y == room.rect.position.y or opening.y == room.rect.end.y - 1)
		
		# Borrar tiles en el área de la abertura (3 tiles de ancho para mayor seguridad)
		if is_horizontal:
			# Abertura horizontal
			for i in range(-1, 2):  # -1, 0, 1
				var clear_pos = opening + Vector2i(i, 0)
				wall_tilemap.erase_cell(clear_pos)
		else:
			# Abertura vertical
			for i in range(-1, 2):  # -1, 0, 1
				var clear_pos = opening + Vector2i(0, i)
				wall_tilemap.erase_cell(clear_pos)

func _place_wall_tile(pos: Vector2i, wall_type: String):
	if not wall_tilemap:
		return
	
	var wall_map = {
		"top": {"source": 0, "atlas": Vector2i(0, 0)},
		"down": {"source": 1, "atlas": Vector2i(0, 0)},
		"left": {"source": 2, "atlas": Vector2i(0, 0)},
		"right": {"source": 3, "atlas": Vector2i(0, 0)},
		"corner_top_left": {"source": 4, "atlas": Vector2i(0, 0)},
		"corner_top_right": {"source": 5, "atlas": Vector2i(0, 0)},
		"corner_down_left": {"source": 6, "atlas": Vector2i(0, 0)},
		"corner_down_right": {"source": 7, "atlas": Vector2i(0, 0)}
	}
	
	if wall_map.has(wall_type):
		var data = wall_map[wall_type]
		wall_tilemap.set_cell(pos, data["source"], data["atlas"])
