extends Control
class_name BaseMenu

## Clase base para todos los menús
## Proporciona funcionalidad común: animaciones, navegación, etc.

# ==================== CONFIGURACIÓN ====================

@export_group("Animation")
## Habilitar animación de fade-in al abrir el menú
@export var enable_entrance_animation: bool = true

## Habilitar animación de fade-out al cerrar el menú
@export var enable_exit_animation: bool = true

## Duración de las animaciones de entrada/salida en segundos
@export var animation_duration: float = 0.3

@export_group("Navigation")
## Enfocar automáticamente el primer botón al abrir el menú
@export var auto_focus_first_button: bool = true

# ==================== ESTADO ====================

var is_animating: bool = false
var buttons: Array[Button] = []

# ==================== SEÑALES ====================

signal menu_opened()
signal menu_closed()

# ==================== SETUP ====================

func _ready() -> void:
	# Buscar todos los botones
	_find_all_buttons()
	
	# Conectar señales de botones
	_connect_button_signals()
	
	# Animación de entrada
	if enable_entrance_animation:
		animate_entrance()
	
	# Enfocar primer botón
	if auto_focus_first_button and not buttons.is_empty():
		buttons[0].grab_focus()
	
	# Setup personalizado
	_on_menu_ready()
	
	menu_opened.emit()

## Método virtual para subclases
func _on_menu_ready() -> void:
	pass

# ==================== BÚSQUEDA DE BOTONES ====================

func _find_all_buttons() -> void:
	buttons.clear()
	_recursive_find_buttons(self)
	
	print("BaseMenu: Found ", buttons.size(), " buttons")

func _recursive_find_buttons(node: Node) -> void:
	if node is Button:
		buttons.append(node)
	
	for child in node.get_children():
		_recursive_find_buttons(child)

func _connect_button_signals() -> void:
	for button in buttons:
		# Sonido al hacer hover (opcional)
		button.mouse_entered.connect(func(): _on_button_hovered(button), )
		button.mouse_entered.connect(func(): 
			AudioManager.play_ui_hover()
		)
		button.pressed.connect(func(): 
			AudioManager.play_ui_click()
		)
		
func _on_button_hovered(_button: Button) -> void:
	# Override para agregar efectos de hover
	pass

# ==================== ANIMACIONES ====================

func animate_entrance() -> void:
	if is_animating:
		return
	
	is_animating = true
	modulate.a = 0.0
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, animation_duration)
	await tween.finished
	
	is_animating = false

func animate_exit() -> void:
	if is_animating:
		return
	
	is_animating = true
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, animation_duration)
	await tween.finished
	
	is_animating = false
	menu_closed.emit()

# ==================== NAVEGACIÓN ====================

## Ir a otra escena (usando SceneManager)
func go_to_scene(scene_name: String) -> void:
	if is_animating:
		return
	
	if enable_exit_animation:
		await animate_exit()
	
	if has_node("/root/SceneManager"):
		SceneManager.change_to(scene_name)
	else:
		# Fallback
		var scene_path = _get_fallback_scene_path(scene_name)
		if scene_path != "":
			get_tree().change_scene_to_file(scene_path)

func _get_fallback_scene_path(scene_name: String) -> String:
	# Paths por defecto si no hay SceneManager
	match scene_name:
		"main_menu":
			return "res://scenes/main_menu.tscn"
		"game_mode_menu":
			return "res://scenes/game_mode_menu.tscn"
		"character_selection":
			return "res://scenes/character_selection.tscn"
		"party_composition":
			return "res://scenes/party_composition.tscn"
		"multiplayer_lobby":
			return "res://scenes/multiplayer_lobby.tscn"
		"game":
			return "res://scenes/main.tscn"
		_:
			push_error("Unknown scene: ", scene_name)
			return ""

## Volver atrás
func go_back() -> void:
	# Override en subclases para definir a dónde volver
	pass

# ==================== HELPERS ====================

## Encontrar botón por nombre
func get_button(button_name: String) -> Button:
	for button in buttons:
		if button.name == button_name:
			return button
	return null

## Deshabilitar todos los botones
func disable_all_buttons() -> void:
	for button in buttons:
		button.disabled = true

## Habilitar todos los botones
func enable_all_buttons() -> void:
	for button in buttons:
		button.disabled = false
