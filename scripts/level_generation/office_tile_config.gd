extends Resource
class_name OfficeTileConfig

## 🏢 CONFIGURACIÓN DE TILES DE OFICINA
## Define los IDs de cada tile en tu TileSet
## IMPORTANTE: Ajusta estos valores según tu TileSet real

# ==================== 📝 INSTRUCCIONES ====================
# 1. Abre tu TileSet en el editor de Godot
# 2. Encuentra el ID de cada tile (aparece en el inspector)
# 3. Reemplaza los valores aquí con los IDs correctos

# ==================== 🎨 TILES BÁSICOS ====================

@export_group("Pisos")
## Piso de oficina estándar (madera/vinilo)
@export var floor_basic: int = 0

## Piso de alfombra (para áreas de espera/reunión)
@export var floor_carpet: int = 1

## Piso de mármol/cerámico (para áreas especiales)
@export var floor_marble: int = 2

@export_group("Paredes - Horizontales")
## Pared horizontal superior
@export var wall_horizontal_top: int = 3

## Pared horizontal inferior
@export var wall_horizontal_bottom: int = 4

## Pared horizontal con sombra
@export var wall_horizontal_shadow: int = 5

@export_group("Paredes - Verticales")
## Pared vertical izquierda
@export var wall_vertical_left: int = 6

## Pared vertical derecha
@export var wall_vertical_right: int = 7

@export_group("Paredes - Esquinas")
## Esquina superior izquierda
@export var wall_corner_top_left: int = 8

## Esquina superior derecha
@export var wall_corner_top_right: int = 9

## Esquina inferior izquierda
@export var wall_corner_bottom_left: int = 10

## Esquina inferior derecha
@export var wall_corner_bottom_right: int = 11

@export_group("Puertas")
## Puerta cerrada horizontal
@export var door_horizontal_closed: int = 12

## Puerta abierta horizontal
@export var door_horizontal_open: int = 13

## Puerta cerrada vertical
@export var door_vertical_closed: int = 14

## Puerta abierta vertical
@export var door_vertical_open: int = 15

@export_group("Divisores de Cubículos")
## Divisor horizontal (como en la imagen)
@export var divider_horizontal: int = 16

## Divisor vertical
@export var divider_vertical: int = 17

## Esquina de divisor
@export var divider_corner: int = 18

# ==================== 🪑 MUEBLES (TILES ESTÁTICOS) ====================

@export_group("Muebles - Decorativos")
## Escritorio horizontal (decorativo, no destructible)
@export var desk_horizontal: int = 19

## Escritorio vertical
@export var desk_vertical: int = 20

## Silla (decorativa)
@export var chair_down: int = 21
@export var chair_up: int = 22
@export var chair_left: int = 23
@export var chair_right: int = 24

## Planta decorativa
@export var plant_small: int = 25
@export var plant_large: int = 26

# ==================== 🎯 MARCADORES ESPECIALES ====================

@export_group("Zonas Especiales")
## Marcador para spawn de jugador (invisible en juego)
@export var marker_player_spawn: int = 27

## Marcador para spawn de enemigos
@export var marker_enemy_spawn: int = 28

## Marcador para zona segura
@export var marker_safe_zone: int = 29

## Marcador para luz
@export var marker_light_point: int = 30

# ==================== 🔧 HELPERS ====================

## Verificar si un tile es piso
func is_floor_tile(tile_id: int) -> bool:
	return tile_id in [floor_basic, floor_carpet, floor_marble]

## Verificar si un tile es pared sólida
func is_wall_tile(tile_id: int) -> bool:
	return tile_id in [
		wall_horizontal_top, wall_horizontal_bottom, wall_horizontal_shadow,
		wall_vertical_left, wall_vertical_right,
		wall_corner_top_left, wall_corner_top_right,
		wall_corner_bottom_left, wall_corner_bottom_right
	]

## Verificar si un tile es divisor (bloquea vista pero no siempre movimiento)
func is_divider_tile(tile_id: int) -> bool:
	return tile_id in [divider_horizontal, divider_vertical, divider_corner]

## Verificar si un tile es puerta
func is_door_tile(tile_id: int) -> bool:
	return tile_id in [
		door_horizontal_closed, door_horizontal_open,
		door_vertical_closed, door_vertical_open
	]

## Verificar si un tile es mueble decorativo
func is_furniture_tile(tile_id: int) -> bool:
	return tile_id in [
		desk_horizontal, desk_vertical,
		chair_down, chair_up, chair_left, chair_right,
		plant_small, plant_large
	]

## Verificar si un tile es marcador especial
func is_marker_tile(tile_id: int) -> bool:
	return tile_id in [
		marker_player_spawn, marker_enemy_spawn,
		marker_safe_zone, marker_light_point
	]

## Obtener tile de pared según dirección
func get_wall_tile(direction: String) -> int:
	match direction:
		"top": return wall_horizontal_top
		"bottom": return wall_horizontal_bottom
		"left": return wall_vertical_left
		"right": return wall_vertical_right
		"corner_tl": return wall_corner_top_left
		"corner_tr": return wall_corner_top_right
		"corner_bl": return wall_corner_bottom_left
		"corner_br": return wall_corner_bottom_right
		_: return wall_horizontal_top

## Obtener tile de puerta según orientación
func get_door_tile(orientation: String, is_open: bool = false) -> int:
	if orientation == "horizontal":
		return door_horizontal_open if is_open else door_horizontal_closed
	else:
		return door_vertical_open if is_open else door_vertical_closed

## Obtener tile de divisor según orientación
func get_divider_tile(orientation: String) -> int:
	match orientation:
		"horizontal": return divider_horizontal
		"vertical": return divider_vertical
		"corner": return divider_corner
		_: return divider_horizontal

## Obtener tile de silla según dirección
func get_chair_tile(direction: String) -> int:
	match direction:
		"up": return chair_up
		"down": return chair_down
		"left": return chair_left
		"right": return chair_right
		_: return chair_down

# ==================== 📊 VALIDACIÓN ====================

## Validar que todos los IDs estén configurados
func validate() -> bool:
	var all_ids: Array[int] = [
		floor_basic, floor_carpet, floor_marble,
		wall_horizontal_top, wall_horizontal_bottom, wall_horizontal_shadow,
		wall_vertical_left, wall_vertical_right,
		wall_corner_top_left, wall_corner_top_right,
		wall_corner_bottom_left, wall_corner_bottom_right,
		door_horizontal_closed, door_horizontal_open,
		door_vertical_closed, door_vertical_open,
		divider_horizontal, divider_vertical, divider_corner,
		desk_horizontal, desk_vertical,
		chair_down, chair_up, chair_left, chair_right,
		plant_small, plant_large
	]
	
	# Verificar que no haya IDs duplicados (excepto -1)
	var unique_ids: Array[int] = []
	for id in all_ids:
		if id == -1:
			continue
		if id in unique_ids:
			push_error("OfficeTileConfig: ID duplicado encontrado: ", id)
			return false
		unique_ids.append(id)
	
	print("✅ OfficeTileConfig validado correctamente")
	return true

## Imprimir configuración actual (debug)
func print_config() -> void:
	print("╔════════════════════════════════════╗")
	print("║  🏢 OFFICE TILE CONFIGURATION     ║")
	print("╚════════════════════════════════════╝")
	print("Pisos: ", floor_basic, ", ", floor_carpet, ", ", floor_marble)
	print("Paredes H: ", wall_horizontal_top, ", ", wall_horizontal_bottom)
	print("Paredes V: ", wall_vertical_left, ", ", wall_vertical_right)
	print("Puertas: ", door_horizontal_closed, ", ", door_vertical_closed)
	print("Divisores: ", divider_horizontal, ", ", divider_vertical)
	print("Muebles: ", desk_horizontal, ", ", chair_down, ", ", plant_small)
	print("════════════════════════════════════")

# ==================== 🎨 PRESETS ====================

## Crear configuración por defecto (para testing sin TileSet)
static func create_default() -> OfficeTileConfig:
	var config = OfficeTileConfig.new()
	
	# Pisos
	config.floor_basic = 0
	config.floor_carpet = 1
	config.floor_marble = 2
	
	# Paredes
	config.wall_horizontal_top = 3
	config.wall_horizontal_bottom = 4
	config.wall_horizontal_shadow = 5
	config.wall_vertical_left = 6
	config.wall_vertical_right = 7
	
	# Esquinas
	config.wall_corner_top_left = 8
	config.wall_corner_top_right = 9
	config.wall_corner_bottom_left = 10
	config.wall_corner_bottom_right = 11
	
	# Puertas
	config.door_horizontal_closed = 12
	config.door_horizontal_open = 13
	config.door_vertical_closed = 14
	config.door_vertical_open = 15
	
	# Divisores
	config.divider_horizontal = 16
	config.divider_vertical = 17
	config.divider_corner = 18
	
	# Muebles
	config.desk_horizontal = 19
	config.desk_vertical = 20
	config.chair_down = 21
	config.chair_up = 22
	config.chair_left = 23
	config.chair_right = 24
	config.plant_small = 25
	config.plant_large = 26
	
	return config
