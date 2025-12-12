extends Node

## Singleton para gestionar transiciones de escenas
## Centraliza el cambio de escenas y proporciona transiciones suaves

# ==================== RUTAS DE ESCENAS ====================

const SCENES = {
	"main_menu": "res://scenes/ui/menus/main_menu.tscn",
	"game_mode_menu": "res://scenes/ui/menus/game_mode_menu.tscn",
	"character_selection": "res://scenes/character_selection.tscn",
	"party_composition": "res://scenes/party_composition.tscn",
	"multiplayer_lobby": "res://scenes/multiplayer_lobby.tscn",
	"game": "res://scenes/main.tscn",
	"game_over": "res://scenes/ui/menus/game_over_screen.tscn",
	"credits": "res://scenes/ui/menus/credits_screen.tscn"
}

# ==================== ESTADO ====================

var current_scene: String = ""
var is_transitioning: bool = false
var transition_layer: CanvasLayer = null
var fade_rect: ColorRect = null
var loading_screen: LoadingScreen = null

# ==================== CONFIGURACIÓN ====================

## Duración del efecto de fade in/out en segundos
@export var fade_duration: float = 0.3

## Color usado para el fade (negro por defecto)
@export var fade_color: Color = Color.BLACK

# ==================== SEÑALES ====================

signal scene_changing(from_scene: String, to_scene: String)
signal scene_changed(scene_name: String)
signal transition_started()
signal transition_finished()

# ==================== SETUP ====================

func _ready() -> void:
	# Crear capa de transición
	_create_transition_layer()
	_create_loading_screen()
	
	# Detectar escena actual
	_detect_current_scene()
	
	print("SceneManager initialized")

func _create_loading_screen() -> void:
	var loading_scene = load("res://scenes/ui/loading_screen.tscn")
	if loading_scene:
		# ✅ Crear un CanvasLayer específico para la loading screen
		var loading_layer = CanvasLayer.new()
		loading_layer.layer = 100  # Siempre visible encima de todo
		add_child(loading_layer)
		
		loading_screen = loading_scene.instantiate()
		loading_layer.add_child(loading_screen)
		loading_screen.loading_completed.connect(_on_loading_screen_completed)
		print("Loading Screen system ready")
	else:
		push_warning("Loading screen scene not found!")

func _create_transition_layer() -> void:
	transition_layer = CanvasLayer.new()
	transition_layer.layer = 99  # ✅ CAMBIO: Un nivel DEBAJO de loading screen
	add_child(transition_layer)
	
	fade_rect = ColorRect.new()
	fade_rect.color = fade_color
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_layer.add_child(fade_rect)
	
	# Actualizar tamaño
	_update_fade_rect_size()
	get_tree().root.size_changed.connect(_update_fade_rect_size)
	
	# Empezar invisible
	fade_rect.modulate.a = 0.0

func _update_fade_rect_size() -> void:
	if fade_rect:
		fade_rect.size = get_viewport().get_visible_rect().size

func _detect_current_scene() -> void:
	var scene = get_tree().current_scene
	if scene:
		current_scene = scene.name.to_lower()

# ==================== CAMBIO DE ESCENAS ====================

## Cambiar a una escena por nombre
func change_to(scene_name: String, force_reload: bool = false) -> void:
	if is_transitioning:
		push_warning("Scene transition already in progress")
		return
	
	if not SCENES.has(scene_name):
		push_error("Scene not found: ", scene_name)
		return
	
	var scene_path = SCENES[scene_name]
	_change_scene(scene_path, scene_name, force_reload)

## Cambiar a una escena por path
func change_to_path(scene_path: String, scene_name: String = "") -> void:
	if is_transitioning:
		push_warning("Scene transition already in progress")
		return
	
	if scene_name == "":
		scene_name = scene_path.get_file().get_basename()
	
	_change_scene(scene_path, scene_name, false)

## Recargar escena actual
func reload_current_scene() -> void:
	if is_transitioning:
		return
	
	var current_scene_path = get_tree().current_scene.scene_file_path
	_change_scene(current_scene_path, current_scene, true)

## Volver al menú principal
func return_to_main_menu() -> void:
	# Limpiar estado del juego
	_cleanup_game_state()
	
	change_to("main_menu")

# ==================== TRANSICIÓN ====================

var _pending_scene_path: String = ""

func _change_scene(scene_path: String, scene_name: String, _force_reload: bool) -> void:
	is_transitioning = true
	
	var from_scene = current_scene
	current_scene = scene_name
	
	scene_changing.emit(from_scene, scene_name)
	transition_started.emit()
	
	print("╔══════════════════════════════════════╗")
	print("Scene Transition")
	print("  From: ", from_scene)
	print("  To: ", scene_name)
	print("  Use Loading Screen: ", should_use_loading_screen(scene_name))
	print("╚══════════════════════════════════════╝")
	
	_pending_scene_path = scene_path
	
	# ✅ CAMBIO CRÍTICO: Decidir flujo ANTES del fade
	if should_use_loading_screen(scene_name) and loading_screen:
		# CON loading screen: fade out → quitar fade → mostrar loading screen → cargar escena
		await _fade_out()
		
		# ✅ IMPORTANTE: Quitar el fade negro INMEDIATAMENTE
		if fade_rect:
			fade_rect.modulate.a = 0.0
		
		# Ahora mostrar loading screen (ya sin fade negro)
		loading_screen.start_loading(scene_name)
		# La loading screen emitirá loading_completed cuando termine
	else:
		# SIN loading screen: fade out → cargar escena → fade in
		await _fade_out()
		_load_scene_directly()

func _on_loading_screen_completed(scene: PackedScene) -> void:
	print("Loading screen completed, now loading actual scene...")
	
	if scene:
		# Instanciar la escena
		var instance = scene.instantiate()
		get_tree().root.add_child(instance)
		
		# Ocultar y liberar la escena anterior (normalmente la de carga)
		if get_tree().current_scene:
			get_tree().current_scene.queue_free()
		
		# Establecer la nueva escena como la escena principal del árbol
		get_tree().current_scene = instance
		
		# Iniciar el efecto de "Fade In" para revelar la nueva escena
		await _fade_in()
		
		is_transitioning = false
		scene_changed.emit(current_scene)
		transition_finished.emit()
	else:
		push_error("Failed to load scene from loading screen")
		is_transitioning = false	

func _load_scene_directly() -> void:
	if _pending_scene_path == "":
		push_error("No pending scene to load!")
		is_transitioning = false
		return
	
	var error = get_tree().change_scene_to_file(_pending_scene_path)
	if error != OK:
		push_error("Failed to load scene: ", _pending_scene_path)
		is_transitioning = false
		return
	
	_pending_scene_path = ""
	
	await get_tree().process_frame
	await _fade_in()
	
	is_transitioning = false
	scene_changed.emit(current_scene)
	transition_finished.emit()

func should_use_loading_screen(scene_name: String) -> bool:
	# Solo mostrar loading screen al entrar al juego
	return scene_name == "game"

func _fade_out() -> void:
	if not fade_rect:
		return
	
	var tween = create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, fade_duration)
	await tween.finished

func _fade_in() -> void:
	if not fade_rect:
		return
	
	var tween = create_tween()
	tween.tween_property(fade_rect, "modulate:a", 0.0, fade_duration)
	await tween.finished

# ==================== LIMPIEZA ====================

func _cleanup_game_state() -> void:
	# Limpiar conexión multiplayer
	if multiplayer.multiplayer_peer:
		print("  → Closing multiplayer connection")
		multiplayer.multiplayer_peer.close()
	
	# Resetear GameState
	if has_node("/root/GameState"):
		GameState.reset()
	
	# Resetear AIPartyManager
	if has_node("/root/AIPartyManager"):
		AIPartyManager.reset_composition()

# ==================== HELPERS ====================

## Verificar si una escena existe
func has_scene(scene_name: String) -> bool:
	return SCENES.has(scene_name)

## Obtener path de una escena
func get_scene_path(scene_name: String) -> String:
	return SCENES.get(scene_name, "")

## Obtener nombre de escena actual
func get_current_scene() -> String:
	return current_scene

## Verificar si estamos en transición
func is_changing_scene() -> bool:
	return is_transitioning
