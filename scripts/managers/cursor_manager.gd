extends Node

## 🖱️ CURSOR MANAGER - Sistema centralizado de gestión de cursores
## Autoload: Agregar como "CursorManager" en Project Settings > Autoload

# ==================== SEÑALES ====================

signal cursor_changed(cursor_type: String)
signal cursor_over_enemy(enemy: Enemy)
signal cursor_left_enemy()

# ==================== CONFIGURACIÓN ====================

## Configuración de cursores a usar
@export var cursor_config: CursorConfig

## Usar cursor personalizado (false = cursor del sistema)
@export var use_custom_cursors: bool = true

# ==================== ESTADO ====================

enum CursorType {
	DEFAULT,
	MENU,
	GAME,
	ATTACK,
	INTERACT,
	ABILITY,
	DISABLED,
	LOADING
}

var current_cursor: CursorType = CursorType.DEFAULT
var previous_cursor: CursorType = CursorType.DEFAULT
var is_initialized: bool = false

# Variables de detección
var is_over_enemy: bool = false
var is_attack_button_pressed: bool = false
var current_enemy: Enemy = null

# Estado del juego
var is_in_menu: bool = true
var is_in_game: bool = false
var is_loading: bool = false

# ==================== SETUP ====================

func _ready() -> void:
	# Cargar configuración
	_load_config()
	
	# Conectar señales del juego
	_connect_game_signals()
	
	# Aplicar cursor inicial
	if use_custom_cursors:
		set_cursor(CursorType.MENU)
	
	is_initialized = true
	
	print("🖱️ CursorManager initialized")
	print("  ├─ Custom cursors: ", use_custom_cursors)
	print("  ├─ Config valid: ", cursor_config != null and cursor_config.is_valid())
	print("  └─ Auto attack on hover: ", cursor_config.auto_attack_cursor_on_hover if cursor_config else false)

func _load_config() -> void:
	var config_path = "res://resources/cursor_config.tres"
	
	if ResourceLoader.exists(config_path):
		cursor_config = load(config_path)
		print("  ├─ Config loaded from file")
	else:
		cursor_config = CursorConfig.new()
		print("  ├─ Using default config")
		push_warning("CursorManager: No cursor config found at ", config_path)

func _connect_game_signals() -> void:
	# Conectar a SceneManager
	if has_node("/root/SceneManager"):
		var scene_manager = get_node("/root/SceneManager")
		scene_manager.scene_changing.connect(_on_scene_changing)
		scene_manager.scene_changed.connect(_on_scene_changed)
		scene_manager.transition_started.connect(_on_transition_started)
		scene_manager.transition_finished.connect(_on_transition_finished)
		print("  ├─ Connected to SceneManager")
	
	# Conectar a GameState
	if has_node("/root/GameState"):
		# GameState no tiene señales directas, pero podemos verificar el estado
		print("  ├─ GameState available")

# ==================== PROCESS ====================

func _process(_delta: float) -> void:
	if not use_custom_cursors or not is_initialized:
		return
	
	# Detectar si estamos en juego
	_update_game_state()
	
	# Detectar enemigos bajo el cursor (solo si está habilitado)
	if is_in_game and cursor_config:
		_check_enemy_hover()
		_check_attack_button()

func _update_game_state() -> void:
	var was_in_game = is_in_game
	var was_in_menu = is_in_menu
	
	# Detectar si estamos en juego o menú
	if has_node("/root/SceneManager"):
		var scene_manager = get_node("/root/SceneManager")
		var current_scene = scene_manager.get_current_scene()
		
		is_in_game = (current_scene == "game")
		is_in_menu = (current_scene in ["main_menu", "game_mode_menu", "character_selection", "party_composition", "multiplayer_lobby"])
	
	# Cambiar cursor automáticamente según el contexto
	if is_in_game and not was_in_game:
		set_cursor(CursorType.GAME)
	elif is_in_menu and not was_in_menu:
		set_cursor(CursorType.MENU)

func _check_enemy_hover() -> void:
	if not cursor_config.auto_attack_cursor_on_hover:
		return
	
	# Obtener posición del mouse
	var mouse_pos = get_viewport().get_mouse_position()
	
	# Raycast desde la cámara
	var space_state = get_viewport().get_world_2d().direct_space_state
	var query = PhysicsPointQueryParameters2D.new()
	query.position = mouse_pos
	query.collision_mask = 4  # Layer 3: Enemy
	
	var results = space_state.intersect_point(query, 1)
	
	var found_enemy = false
	
	if not results.is_empty():
		var collider = results[0].collider
		
		if collider is Enemy:
			found_enemy = true
			
			if not is_over_enemy:
				is_over_enemy = true
				current_enemy = collider
				cursor_over_enemy.emit(collider)
				
				# Cambiar a cursor de ataque
				if current_cursor != CursorType.ATTACK:
					set_cursor(CursorType.ATTACK)
	
	# Si no hay enemigo bajo el cursor
	if not found_enemy and is_over_enemy:
		is_over_enemy = false
		current_enemy = null
		cursor_left_enemy.emit()
		
		# Volver al cursor de juego
		if current_cursor == CursorType.ATTACK:
			set_cursor(CursorType.GAME)

func _check_attack_button() -> void:
	if not cursor_config.auto_attack_cursor_on_press:
		return
	
	var is_pressing = Input.is_action_pressed("move_attack")
	
	# Detectar cuando se presiona el botón
	if is_pressing and not is_attack_button_pressed:
		is_attack_button_pressed = true
		
		# Cambiar a cursor de ataque si no está sobre un enemigo
		if not is_over_enemy and current_cursor == CursorType.GAME:
			set_cursor(CursorType.ATTACK)
	
	# Detectar cuando se suelta el botón
	elif not is_pressing and is_attack_button_pressed:
		is_attack_button_pressed = false
		
		# Volver al cursor de juego si no está sobre un enemigo
		if not is_over_enemy and current_cursor == CursorType.ATTACK:
			set_cursor(CursorType.GAME)

# ==================== CAMBIO DE CURSOR ====================

func set_cursor(type: CursorType) -> void:
	if not use_custom_cursors or not cursor_config:
		return
	
	if current_cursor == type:
		return
	
	previous_cursor = current_cursor
	current_cursor = type
	
	var cursor_name = _get_cursor_name(type)
	var texture = cursor_config.get_cursor_texture(cursor_name)
	var hotspot = cursor_config.get_cursor_hotspot(cursor_name)
	
	if texture:
		Input.set_custom_mouse_cursor(texture, Input.CURSOR_ARROW, hotspot)
		cursor_changed.emit(cursor_name)
		
		if cursor_config.debug_mode:
			print("🖱️ Cursor changed to: ", cursor_name)
	else:
		push_warning("CursorManager: No texture for cursor type: ", cursor_name)

## Cambiar cursor por nombre de tipo
func set_cursor_by_name(cursor_name: String) -> void:
	var type = _get_cursor_type_from_name(cursor_name)
	set_cursor(type)

## Restaurar cursor anterior
func restore_previous_cursor() -> void:
	set_cursor(previous_cursor)

## Restaurar cursor por defecto del contexto actual
func restore_default_cursor() -> void:
	if is_in_game:
		set_cursor(CursorType.GAME)
	elif is_in_menu:
		set_cursor(CursorType.MENU)
	else:
		set_cursor(CursorType.DEFAULT)

# ==================== HELPERS DE CONVERSIÓN ====================

func _get_cursor_name(type: CursorType) -> String:
	match type:
		CursorType.DEFAULT:
			return "default"
		CursorType.MENU:
			return "menu"
		CursorType.GAME:
			return "game"
		CursorType.ATTACK:
			return "attack"
		CursorType.INTERACT:
			return "interact"
		CursorType.ABILITY:
			return "ability"
		CursorType.DISABLED:
			return "disabled"
		CursorType.LOADING:
			return "loading"
		_:
			return "default"

func _get_cursor_type_from_name(cursor_name: String) -> CursorType:
	match cursor_name:
		"default":
			return CursorType.DEFAULT
		"menu":
			return CursorType.MENU
		"game":
			return CursorType.GAME
		"attack":
			return CursorType.ATTACK
		"interact":
			return CursorType.INTERACT
		"ability":
			return CursorType.ABILITY
		"disabled":
			return CursorType.DISABLED
		"loading":
			return CursorType.LOADING
		_:
			return CursorType.DEFAULT

# ==================== CALLBACKS DE SEÑALES ====================

func _on_scene_changing(_from_scene: String, to_scene: String) -> void:
	# Determinar tipo de escena
	if to_scene in ["main_menu", "game_mode_menu", "character_selection", "party_composition", "multiplayer_lobby"]:
		set_cursor(CursorType.MENU)
	elif to_scene == "game":
		set_cursor(CursorType.LOADING)

func _on_scene_changed(scene_name: String) -> void:
	# Actualizar cursor cuando la escena cambia completamente
	if scene_name == "game":
		set_cursor(CursorType.GAME)
	elif scene_name in ["main_menu", "game_mode_menu", "character_selection", "party_composition", "multiplayer_lobby"]:
		set_cursor(CursorType.MENU)

func _on_transition_started() -> void:
	if not is_loading:
		is_loading = true
		set_cursor(CursorType.LOADING)

func _on_transition_finished() -> void:
	is_loading = false
	restore_default_cursor()

# ==================== API PÚBLICA ====================

## Forzar cursor de ataque manualmente
func force_attack_cursor() -> void:
	set_cursor(CursorType.ATTACK)

## Forzar cursor de habilidad manualmente
func force_ability_cursor() -> void:
	set_cursor(CursorType.ABILITY)

## Forzar cursor de interacción manualmente
func force_interact_cursor() -> void:
	set_cursor(CursorType.INTERACT)

## Forzar cursor deshabilitado manualmente
func force_disabled_cursor() -> void:
	set_cursor(CursorType.DISABLED)

## Habilitar/deshabilitar cursores personalizados
func set_custom_cursors_enabled(enabled: bool) -> void:
	use_custom_cursors = enabled
	
	if not enabled:
		# Restaurar cursor del sistema
		Input.set_custom_mouse_cursor(null)
		print("🖱️ Using system cursor")
	else:
		# Restaurar cursor personalizado
		restore_default_cursor()
		print("🖱️ Using custom cursors")

## Cambiar configuración de cursores en runtime
func set_cursor_config(new_config: CursorConfig) -> void:
	if not new_config or not new_config.is_valid():
		push_error("CursorManager: Invalid cursor config")
		return
	
	cursor_config = new_config
	restore_default_cursor()
	print("🖱️ Cursor config updated")

## Verificar si el cursor está sobre un enemigo
func is_cursor_over_enemy() -> bool:
	return is_over_enemy

## Obtener el enemigo actual bajo el cursor
func get_current_enemy() -> Enemy:
	return current_enemy

## Obtener tipo de cursor actual
func get_current_cursor_type() -> CursorType:
	return current_cursor

## Obtener nombre del cursor actual
func get_current_cursor_name() -> String:
	return _get_cursor_name(current_cursor)

# ==================== DEBUG ====================

func print_status() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  🖱️ CursorManager Status")
	print("  ├─ Current: ", get_current_cursor_name())
	print("  ├─ In Game: ", is_in_game)
	print("  ├─ In Menu: ", is_in_menu)
	print("  ├─ Loading: ", is_loading)
	print("  ├─ Over Enemy: ", is_over_enemy)
	print("  ├─ Attack Pressed: ", is_attack_button_pressed)
	print("  └─ Custom Enabled: ", use_custom_cursors)
	print("╚═══════════════════════════════════════╝")
