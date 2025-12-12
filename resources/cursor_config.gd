extends Resource
class_name CursorConfig

## 🎨 Configuración de cursores del juego
## Guarda las texturas y configuraciones de cada tipo de cursor

# ==================== TEXTURAS DE CURSORES ====================

@export_group("Cursor Textures")
## Cursor por defecto del sistema (fallback)
@export var default_cursor: Texture2D

## Cursor para navegación en menús
@export var menu_cursor: Texture2D

## Cursor durante el gameplay normal
@export var game_cursor: Texture2D

## Cursor cuando apunta a un enemigo
@export var attack_cursor: Texture2D

## Cursor para objetos interactuables
@export var interact_cursor: Texture2D

## Cursor cuando usa habilidades
@export var ability_cursor: Texture2D

## Cursor cuando algo no está disponible
@export var disabled_cursor: Texture2D

## Cursor durante carga/transiciones
@export var loading_cursor: Texture2D

# ==================== HOTSPOTS ====================

@export_group("Hotspots", "hotspot_")
## Punto activo del cursor de menú
@export var hotspot_menu: Vector2 = Vector2(16, 16)

## Punto activo del cursor de juego
@export var hotspot_game: Vector2 = Vector2(16, 16)

## Punto activo del cursor de ataque
@export var hotspot_attack: Vector2 = Vector2(16, 16)

## Punto activo del cursor de interacción
@export var hotspot_interact: Vector2 = Vector2(16, 16)

## Punto activo del cursor de habilidad
@export var hotspot_ability: Vector2 = Vector2(16, 16)

## Punto activo del cursor deshabilitado
@export var hotspot_disabled: Vector2 = Vector2(16, 16)

## Punto activo del cursor de carga
@export var hotspot_loading: Vector2 = Vector2(16, 16)

# ==================== COMPORTAMIENTO ====================

@export_group("Behavior")
## Cambiar a cursor de ataque cuando el mouse está sobre un enemigo
@export var auto_attack_cursor_on_hover: bool = true

## Cambiar a cursor de ataque cuando se mantiene presionado el botón de ataque
@export var auto_attack_cursor_on_press: bool = true

## Cambiar a cursor de habilidad automáticamente
@export var auto_ability_cursor: bool = true

## Habilitar animación de cursor (si los sprites lo soportan)
@export var enable_cursor_animation: bool = false

## Velocidad de animación del cursor (FPS)
@export var cursor_animation_speed: float = 10.0

# ==================== TAMAÑOS ====================

@export_group("Sizes")
## Tamaño por defecto de los cursores
@export var default_cursor_size: Vector2i = Vector2i(16, 16)

## Escala del cursor en menús
@export var menu_cursor_scale: float = 0.5

## Escala del cursor en juego
@export var game_cursor_scale: float = 0.5

# ==================== DEBUG ====================

@export_group("Debug")
## Mostrar información de debug del cursor
@export var debug_mode: bool = false

## Color del punto hotspot en debug
@export var debug_hotspot_color: Color = Color.RED

# ==================== VALIDACIÓN ====================

func is_valid() -> bool:
	"""Verifica que al menos tengamos un cursor configurado"""
	return default_cursor != null or menu_cursor != null or game_cursor != null

func get_cursor_texture(cursor_type: String) -> Texture2D:
	"""Obtiene la textura de un tipo de cursor específico"""
	match cursor_type:
		"menu":
			return menu_cursor if menu_cursor else default_cursor
		"game":
			return game_cursor if game_cursor else default_cursor
		"attack":
			return attack_cursor if attack_cursor else default_cursor
		"interact":
			return interact_cursor if interact_cursor else default_cursor
		"ability":
			return ability_cursor if ability_cursor else default_cursor
		"disabled":
			return disabled_cursor if disabled_cursor else default_cursor
		"loading":
			return loading_cursor if loading_cursor else default_cursor
		_:
			return default_cursor

func get_cursor_hotspot(cursor_type: String) -> Vector2:
	"""Obtiene el hotspot de un tipo de cursor específico"""
	match cursor_type:
		"menu":
			return hotspot_menu
		"game":
			return hotspot_game
		"attack":
			return hotspot_attack
		"interact":
			return hotspot_interact
		"ability":
			return hotspot_ability
		"disabled":
			return hotspot_disabled
		"loading":
			return hotspot_loading
		_:
			return Vector2(16, 16)
