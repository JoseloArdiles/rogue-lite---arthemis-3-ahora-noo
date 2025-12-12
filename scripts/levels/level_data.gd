extends Resource
class_name LevelData

## 🗺️ LEVEL DATA - Configuración de un nivel/mapa
## Este resource define qué escena de nivel cargar y sus propiedades

# ==================== INFORMACIÓN BÁSICA ====================

@export_group("Level Info")
## Nombre descriptivo del nivel
@export var level_name: String = "Unnamed Level"

## Descripción breve
@export_multiline var description: String = ""

## Número del nivel (para ordenar)
@export var level_number: int = 1

# ==================== ESCENA DEL NIVEL ====================

@export_group("Level Scene")
## Ruta a la escena del nivel (ej: "res://levels/level_1.tscn")
@export_file("*.tscn") var level_scene_path: String = ""

# ==================== CONFIGURACIÓN DE SPAWNING ====================

@export_group("Spawn Settings")
## Posición de spawn del jugador (si no hay marcador en la escena)
@export var default_player_spawn: Vector2 = Vector2(500, 300)

## Offset entre personajes al spawnear
@export var spawn_spacing: float = 100.0

# ==================== CONFIGURACIÓN DE RONDAS ====================

@export_group("Round Configuration (Optional)")
## Sobrescribir duración base de rondas para este nivel
@export var override_round_duration: bool = false

## Duración personalizada si override está activo
@export var custom_round_duration: float = 60.0

## Sobrescribir número de rondas
@export var override_round_count: bool = false

## Número de rondas personalizadas
@export var custom_round_count: int = 10

# ==================== VALIDACIÓN ====================

func is_valid() -> bool:
	return level_scene_path != "" and ResourceLoader.exists(level_scene_path)

func get_level_scene() -> PackedScene:
	if is_valid():
		return load(level_scene_path)
	return null
