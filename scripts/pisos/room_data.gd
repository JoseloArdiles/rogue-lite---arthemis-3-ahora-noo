class_name RoomData
extends Resource

## Tipos de habitaciones disponibles
enum RoomType {
	OFFICE_SMALL,      # Oficina individual
	OFFICE_LARGE,      # Oficina grande
	CUBICLE_AREA,      # Área de cubículos
	MEETING_ROOM,      # Sala de reuniones
	HALLWAY,           # Pasillo
	STORAGE,           # Almacén
	BREAK_ROOM         # Sala de descanso
}

## Datos de la habitación
@export var rect: Rect2i  # Posición y tamaño en tiles (64px)
@export var type: RoomType
@export var has_door: bool = false
@export var door_position: Vector2i
@export var openings: Array[Vector2i] = []  # Múltiples aberturas posibles
@export var floor_type: int = 0  # Índice del tipo de piso (1-6)
@export var is_central: bool = false  # Marca si es el área central

func _init(p_rect: Rect2i = Rect2i(), p_type: RoomType = RoomType.OFFICE_SMALL):
	rect = p_rect
	type = p_type
	floor_type = randi() % 6 + 1  # Aleatorio entre FLOOR1-6

## ✅ NUEVO: Crear las 4 aberturas estándar (2 tiles de ancho)
func create_standard_openings() -> void:
	"""Crea 4 aberturas desde el nacimiento de la habitación"""
	
	if is_central:
		return  # El área central no tiene aberturas
	
	openings.clear()
	
	var center = rect.get_center()
	
	# ✅ VERIFICACIÓN: Asegurar que la habitación sea suficientemente grande
	if rect.size.x < 5 or rect.size.y < 5:
		print("⚠️ Habitación muy pequeña para 4 aberturas: ", rect)
		# Crear solo 2 aberturas en habitaciones muy pequeñas
		openings.append(Vector2i(center.x, rect.position.y))
		openings.append(Vector2i(center.x, rect.end.y - 1))
		has_door = true
		door_position = openings[0]
		return
	
	# Abertura ARRIBA (top) - 2 tiles de ancho
	openings.append(Vector2i(center.x, rect.position.y))
	if center.x + 1 < rect.end.x - 1:
		openings.append(Vector2i(center.x + 1, rect.position.y))
	
	# Abertura ABAJO (bottom) - 2 tiles de ancho
	openings.append(Vector2i(center.x, rect.end.y - 1))
	if center.x + 1 < rect.end.x - 1:
		openings.append(Vector2i(center.x + 1, rect.end.y - 1))
	
	# Abertura IZQUIERDA (left) - 2 tiles de ancho
	openings.append(Vector2i(rect.position.x, center.y))
	if center.y + 1 < rect.end.y - 1:
		openings.append(Vector2i(rect.position.x, center.y + 1))
	
	# Abertura DERECHA (right) - 2 tiles de ancho
	openings.append(Vector2i(rect.end.x - 1, center.y))
	if center.y + 1 < rect.end.y - 1:
		openings.append(Vector2i(rect.end.x - 1, center.y + 1))
	
	# Establecer puerta principal (primera abertura)
	if not openings.is_empty():
		has_door = true
		door_position = openings[0]
