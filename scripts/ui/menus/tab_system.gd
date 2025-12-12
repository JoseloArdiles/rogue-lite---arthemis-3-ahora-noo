extends HBoxContainer
class_name TabSystem

## 📂 TAB SYSTEM - Tabs tipo carpetas con animaciones
## Uso: Agregar como hijo del contenedor principal, configurar tabs en el inspector

# ==================== SEÑALES ====================

signal tab_changed(tab_id: String, tab_index: int)

# ==================== CONFIGURACIÓN ====================

## Tabs a crear (format: "id:label:icon")
@export var tabs_config: Array[String] = [
	"audio:Audio:🔊",
	"video:Video:🖥️",
	"gameplay:Juego:🎮",
	"accessibility:Accesibilidad:♿"
]

## Tab activo inicial (índice)
@export var initial_tab: int = 0

## Duración de animación de cambio (segundos)
@export var fade_duration: float = 0.2

# ==================== ESTADO ====================

var tabs: Array[Button] = []
var active_tab_index: int = -1
var is_animating: bool = false

# ==================== SETUP ====================

func _ready() -> void:
	_create_tabs()
	_set_active_tab(initial_tab, false)

func _create_tabs() -> void:
	# Limpiar tabs existentes
	for child in get_children():
		child.queue_free()
	tabs.clear()
	
	# Crear cada tab
	for i in tabs_config.size():
		var tab_data = tabs_config[i].split(":")
		
		if tab_data.size() < 2:
			push_warning("Invalid tab config: ", tabs_config[i])
			continue
		
		var tab_id = tab_data[0]
		var tab_label = tab_data[1]
		var tab_icon = tab_data[2] if tab_data.size() > 2 else ""
		
		var tab_button = _create_tab_button(tab_id, tab_label, tab_icon, i)
		tabs.append(tab_button)
		add_child(tab_button)

func _create_tab_button(tab_id: String, label: String, icon: String, index: int) -> Button:
	var btn = Button.new()
	btn.name = "Tab_" + tab_id
	btn.toggle_mode = true
	btn.button_group = _get_or_create_button_group()
	
	# Texto con icono
	var display_text = icon + " " + label if not icon.is_empty() else label
	btn.text = display_text
	
	# Metadata
	btn.set_meta("tab_id", tab_id)
	btn.set_meta("tab_index", index)
	
	# ✅ CORREGIDO: Aplicar theme usando begin_bulk_theme_override
	_apply_tab_button_theme(btn)
	
	# Signal
	btn.pressed.connect(func(): _on_tab_pressed(index))
	
	return btn

func _apply_tab_button_theme(btn: Button) -> void:
	# ✅ En Godot 4.5, aplicamos estilos del theme corporativo directamente
	# El theme ya tiene los estilos "TabButton" definidos en corporate_theme.tres
	
	# Aplicar estilo base
	btn.add_theme_stylebox_override("normal", _get_tab_normal_style())
	btn.add_theme_stylebox_override("pressed", _get_tab_pressed_style())
	btn.add_theme_stylebox_override("hover", _get_tab_hover_style())
	
	# Aplicar colores
	btn.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	btn.add_theme_color_override("font_pressed_color", Color(0.89, 0.75, 0.25))
	btn.add_theme_color_override("font_hover_color", Color(0.89, 0.75, 0.25))

func _get_tab_normal_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.set_content_margin_all(12)
	style.bg_color = Color(0.95, 0.93, 0.9, 1)
	style.set_border_width_all(2)
	style.border_color = Color(0.75, 0.6, 0.3, 1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.set_border_width(SIDE_BOTTOM, 0)  # Sin borde abajo
	return style

func _get_tab_pressed_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.set_content_margin_all(12)
	style.bg_color = Color(1, 1, 1, 0.95)
	style.set_border_width_all(2)
	style.border_color = Color(0.89, 0.75, 0.25, 1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.set_border_width(SIDE_BOTTOM, 0)
	return style

func _get_tab_hover_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.set_content_margin_all(12)
	style.bg_color = Color(0.96, 0.87, 0.7, 1)
	style.set_border_width_all(2)
	style.border_color = Color(0.89, 0.75, 0.25, 1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.set_border_width(SIDE_BOTTOM, 0)
	return style

func _get_or_create_button_group() -> ButtonGroup:
	# Reutilizar o crear ButtonGroup
	if not has_meta("button_group"):
		var group = ButtonGroup.new()
		set_meta("button_group", group)
		return group
	return get_meta("button_group")

# ==================== TAB SWITCHING ====================

func _on_tab_pressed(index: int) -> void:
	if index == active_tab_index or is_animating:
		return
	
	_set_active_tab(index, true)

func _set_active_tab(index: int, animate: bool = true) -> void:
	if index < 0 or index >= tabs.size():
		return
	
	var old_index = active_tab_index
	active_tab_index = index
	
	# Actualizar visual de tabs
	_update_tabs_visual()
	
	# Emitir señal
	var tab_id = tabs[index].get_meta("tab_id")
	tab_changed.emit(tab_id, index)
	
	if animate and old_index != -1:
		_animate_content_change()
	
	# Sonido
	if AudioManager:
		AudioManager.play_ui_click()

func _update_tabs_visual() -> void:
	for i in tabs.size():
		var tab = tabs[i]
		tab.button_pressed = (i == active_tab_index)
		
		# Cambiar color según estado
		if i == active_tab_index:
			tab.add_theme_color_override("font_color", Color(0.89, 0.75, 0.25))
		else:
			tab.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))

func _animate_content_change() -> void:
	is_animating = true
	
	await get_tree().create_timer(fade_duration).timeout
	
	is_animating = false

# ==================== PUBLIC API ====================

## Cambiar a tab por índice
func set_active_tab_by_index(index: int, animate: bool = true) -> void:
	_set_active_tab(index, animate)

## Cambiar a tab por ID
func set_active_tab_by_id(tab_id: String, animate: bool = true) -> void:
	for i in tabs.size():
		if tabs[i].get_meta("tab_id") == tab_id:
			_set_active_tab(i, animate)
			return
	push_warning("Tab not found: ", tab_id)

## Obtener tab activo
func get_active_tab_id() -> String:
	if active_tab_index >= 0 and active_tab_index < tabs.size():
		return tabs[active_tab_index].get_meta("tab_id")
	return ""

## Obtener índice activo
func get_active_tab_index() -> int:
	return active_tab_index

## Habilitar/deshabilitar tab
func set_tab_enabled(index: int, enabled: bool) -> void:
	if index >= 0 and index < tabs.size():
		tabs[index].disabled = not enabled

## Cambiar label de tab
func set_tab_label(index: int, new_label: String) -> void:
	if index >= 0 and index < tabs.size():
		var icon = ""
		var old_text = tabs[index].text
		
		# Extraer icono si existe
		if old_text.find(" ") != -1:
			icon = old_text.split(" ")[0] + " "
		
		tabs[index].text = icon + new_label
