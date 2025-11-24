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
	"game_over": "res://scenes/ui/menus/game_over_screen.tscn"
}

# ==================== ESTADO ====================

var current_scene: String = ""
var is_transitioning: bool = false
var transition_layer: CanvasLayer = null
var fade_rect: ColorRect = null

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
	
	# Detectar escena actual
	_detect_current_scene()
	
	print("SceneManager initialized")

func _create_transition_layer() -> void:
	transition_layer = CanvasLayer.new()
	transition_layer.layer = 100  # Siempre encima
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

func _change_scene(scene_path: String, scene_name: String, _force_reload: bool) -> void:
	is_transitioning = true
	
	var from_scene = current_scene
	current_scene = scene_name
	
	# Emitir señales
	scene_changing.emit(from_scene, scene_name)
	transition_started.emit()
	
	print("═══════════════════════════════════════")
	print("Scene Transition")
	print("  From: ", from_scene)
	print("  To: ", scene_name)
	print("  Path: ", scene_path)
	print("═══════════════════════════════════════")
	
	# Fade out
	await _fade_out()
	
	# Cambiar escena
	var error = get_tree().change_scene_to_file(scene_path)
	
	if error != OK:
		push_error("Failed to load scene: ", scene_path, " Error: ", error)
		is_transitioning = false
		return
	
	# Esperar un frame para que la escena cargue
	await get_tree().process_frame
	
	# Fade in
	await _fade_in()
	
	# Finalizar
	is_transitioning = false
	scene_changed.emit(scene_name)
	transition_finished.emit()
	
	print("Scene transition complete: ", scene_name)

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
