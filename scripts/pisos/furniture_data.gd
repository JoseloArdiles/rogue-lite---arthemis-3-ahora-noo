class_name FurnitureData
extends Resource

## Tipos de muebles
enum FurnitureType {
	DESK,
	CHAIR,
	PC,
	SHELF,
	LIBRARY,
	PRINTER,
	PLANT,
	WATER_DISPENSER,
	WHITEBOARD,
	TRASH
}

## Direcciones disponibles
enum Direction {
	FRONT,
	BACK,
	LEFT,
	RIGHT
}

## Configuración del mueble
@export var type: FurnitureType
@export var direction: Direction
@export var size: Vector2i  # Tamaño en tiles (normalmente 1x1, 2x1, etc)
@export var blocks_movement: bool = true
@export var texture_path: String

## Mapa de texturas según tipo y dirección
static func get_texture_path(furniture_type: FurnitureType, dir: Direction, variation: int = 0) -> String:
	var base = "res://assets/OFFICE2/"
	
	match furniture_type:
		FurnitureType.PC:
			match dir:
				Direction.FRONT: return base + "computadoras/PC1_FRONT" + ("_VARIATION" if variation else "") + ".png"
				Direction.BACK: return base + "computadoras/PC1_BACK" + ("_VARIATION" if variation else "") + ".png"
				Direction.LEFT: return base + "computadoras/PC1_LEFT.png"
				Direction.RIGHT: return base + "computadoras/PC1_RIGHT.png"
		
		FurnitureType.CHAIR:
			match dir:
				Direction.FRONT: return base + "sillas/CHAIR_FRONT.png"
				Direction.BACK: return base + "sillas/CHAIR_BACK.png"
				Direction.LEFT: return base + "sillas/CHAIR_LEFT.png"
				Direction.RIGHT: return base + "sillas/CHAIR_RIGHT.png"
		
		FurnitureType.SHELF:
			match dir:
				Direction.FRONT: return base + "estantes/STAND_FRONT.png"
				Direction.BACK: return base + "estantes/STAND_BACK.png"
				Direction.LEFT: return base + "estantes/STAND_LEFT.png"
				Direction.RIGHT: return base + "estantes/STAND_RIGHT.png"
		
		FurnitureType.LIBRARY:
			return base + "estantes/LIBRARY_FRONT.png" if dir == Direction.FRONT else base + "estantes/LIBRARY_BACK.png"
		
		FurnitureType.PRINTER:
			match dir:
				Direction.FRONT: return base + "varios/PRINTER_FRONT" + ("_VARIATION" if variation else "") + ".png"
				Direction.LEFT: return base + "varios/PRINTER_LEFT.png"
				_: return base + "varios/PRINTER_FRONT.png"
		
		FurnitureType.PLANT:
			return base + "varios/PLANT.png"
		
		FurnitureType.WATER_DISPENSER:
			match dir:
				Direction.FRONT: return base + "varios/WATER_DISPENSER_FRONT.png"
				Direction.BACK: return base + "varios/WATER_DISPENSER_BACK" + ("_VARIATION" if variation else "") + ".png"
				Direction.LEFT: return base + "varios/WATER_DISPENSER_LEFT.png"
				_: return base + "varios/WATER_DISPENSER_FRONT.png"
		
		FurnitureType.WHITEBOARD:
			match dir:
				Direction.FRONT: return base + "varios/WHITE_BOARD_FRONT_CLEAN.png"
				Direction.LEFT: return base + "varios/WHITE_BOARD_LEFT.png"
				Direction.RIGHT: return base + "varios/WHITE_BOARD_RIGHT.png"
				_: return base + "varios/WHITE_BOARD_FRONT_CLEAN.png"
		
		FurnitureType.TRASH:
			return base + "varios/TRASH_FRONT.png"
	
	return ""
