class_name FloorRenderer
extends RefCounted

var floor_tilemap: TileMapLayer
var wall_tilemap: TileMapLayer
var tile_size: int

func _init(p_floor_tilemap: TileMapLayer, p_wall_tilemap: TileMapLayer, p_tile_size: int):
	floor_tilemap = p_floor_tilemap
	wall_tilemap = p_wall_tilemap
	tile_size = p_tile_size

## Renderiza los pisos de habitaciones y pasillos
func render_floors(rooms: Array[RoomData], hallways: Array[Rect2i], floor_type: int, floor_size: Vector2i) -> Dictionary:
	if not floor_tilemap:
		return {}
	
	var floor_grid: Dictionary = {}
	
	# Renderizar habitaciones
	for room in rooms:
		for x in range(room.rect.size.x):
			for y in range(room.rect.size.y):
				var pos = room.rect.position + Vector2i(x, y)
				floor_tilemap.set_cell(pos, floor_type, Vector2i(0, 0))
				floor_grid[pos] = true
	
	# Renderizar pasillos
	for hallway in hallways:
		for x in range(hallway.size.x):
			for y in range(hallway.size.y):
				var pos = hallway.position + Vector2i(x, y)
				floor_tilemap.set_cell(pos, floor_type, Vector2i(0, 0))
				floor_grid[pos] = true
	
	# Rellenar espacios vacíos
	for x in range(1, floor_size.x - 1):
		for y in range(1, floor_size.y - 1):
			var pos = Vector2i(x, y)
			if not floor_grid.has(pos):
				floor_tilemap.set_cell(pos, floor_type, Vector2i(0, 0))
				floor_grid[pos] = true
	
	return floor_grid

## Renderiza las paredes exteriores del nivel
func render_outer_walls(floor_size: Vector2i):
	if not wall_tilemap:
		return
	
	var margin = 0
	
	# Esquinas
	wall_tilemap.set_cell(Vector2i(margin, margin), 4, Vector2i(0, 0))
	wall_tilemap.set_cell(Vector2i(floor_size.x - 1 - margin, margin), 5, Vector2i(0, 0))
	wall_tilemap.set_cell(Vector2i(margin, floor_size.y - 1 - margin), 6, Vector2i(0, 0))
	wall_tilemap.set_cell(Vector2i(floor_size.x - 1 - margin, floor_size.y - 1 - margin), 7, Vector2i(0, 0))
	
	# Paredes horizontales (arriba y abajo)
	for x in range(1, floor_size.x - 1):
		wall_tilemap.set_cell(Vector2i(x, margin), 0, Vector2i(0, 0))
		wall_tilemap.set_cell(Vector2i(x, floor_size.y - 1 - margin), 1, Vector2i(0, 0))
	
	# Paredes verticales (izquierda y derecha)
	for y in range(1, floor_size.y - 1):
		wall_tilemap.set_cell(Vector2i(margin, y), 2, Vector2i(0, 0))
		wall_tilemap.set_cell(Vector2i(floor_size.x - 1 - margin, y), 3, Vector2i(0, 0))
