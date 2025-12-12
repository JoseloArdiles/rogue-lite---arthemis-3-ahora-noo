extends VBoxContainer
class_name VolumeSlider

## 🎚️ VOLUME SLIDER PERSONALIZADO - Estilo corporativo con marcadores tipo regla
## Uso: Drag and drop en la escena, configurar bus_name y label_text

# ==================== CONFIGURACIÓN ====================

## Texto del label (ej: "Volumen Maestro")
@export var label_text: String = "Volumen":
	set(value):
		label_text = value
		if label_node:
			label_node.text = value

## Nombre del bus de audio ("Master", "Music", "SFX")
@export var bus_name: String = "Master"

## Valor inicial (0-100)
@export_range(0, 100, 1) var initial_value: float = 80.0

## Marcadores a mostrar (valores entre 0-100)
@export var markers: Array[int] = [0, 25, 50, 75, 100]

## Colores
@export_group("Colors")
@export var bar_color: Color = Color(0.8, 0.6, 0.3, 1.0)  # Dorado corporativo
@export var bar_bg_color: Color = Color(0.2, 0.2, 0.2, 0.3)
@export var marker_color: Color = Color(0.5, 0.5, 0.5, 1.0)

# ==================== REFERENCIAS ====================

var label_node: Label
var value_label: Label
var slider_container: HBoxContainer  # ✅ NUEVO: Contenedor horizontal
var bar_bg: Panel
var bar_fill: Panel
var slider: HSlider
var markers_container: HBoxContainer

# ==================== 🔧 FLAGS DE INICIALIZACIÓN ====================

var is_initializing: bool = false
var is_built: bool = false

# ==================== SETUP ====================

func _ready() -> void:
	is_initializing = true
	
	_build_ui()
	
	await get_tree().process_frame
	
	_load_from_audio_bus()
	_connect_signals()
	
	is_built = true
	is_initializing = false

func _build_ui() -> void:
	# Limpiar nodos existentes
	for child in get_children():
		child.queue_free()
	
	# ===== TOP ROW: Label y Valor =====
	var top_row = HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(top_row)
	
	label_node = Label.new()
	label_node.text = label_text
	label_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(label_node)
	
	value_label = Label.new()
	value_label.text = "%d%%" % int(initial_value)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.custom_minimum_size.x = 60
	top_row.add_child(value_label)
	
	# ===== SLIDER CONTAINER (HBoxContainer para layout horizontal) =====
	slider_container = HBoxContainer.new()
	slider_container.custom_minimum_size = Vector2(0, 40)
	slider_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(slider_container)
	
	# ===== SLIDER PRINCIPAL (el que recibe input) =====
	slider = HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = initial_value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# ✅ CRÍTICO: Permitir que reciba eventos de mouse
	slider.mouse_filter = Control.MOUSE_FILTER_PASS
	slider_container.add_child(slider)
	
	# ===== BARRA VISUAL (detrás del slider) =====
	var visual_layer = Control.new()
	visual_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE  # ✅ Ignorar mouse
	visual_layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visual_layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slider_container.add_child(visual_layer)
	slider_container.move_child(visual_layer, 0)  # Mover detrás del slider
	
	# Background panel
	bar_bg = Panel.new()
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visual_layer.add_child(bar_bg)
	
	# Estilo del background
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = bar_bg_color
	bg_style.corner_radius_top_left = 4
	bg_style.corner_radius_top_right = 4
	bg_style.corner_radius_bottom_left = 4
	bg_style.corner_radius_bottom_right = 4
	bar_bg.add_theme_stylebox_override("panel", bg_style)
	
	# Fill panel (progreso)
	bar_fill = Panel.new()
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	visual_layer.add_child(bar_fill)
	
	# Estilo del fill
	var fill_style = StyleBoxFlat.new()
	fill_style.bg_color = bar_color
	fill_style.corner_radius_top_left = 4
	fill_style.corner_radius_top_right = 4
	fill_style.corner_radius_bottom_left = 4
	fill_style.corner_radius_bottom_right = 4
	bar_fill.add_theme_stylebox_override("panel", fill_style)
	
	# ===== MARCADORES =====
	markers_container = HBoxContainer.new()
	markers_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	markers_container.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(markers_container)
	
	_create_markers()

func _create_markers() -> void:
	for i in markers.size():
		var marker_box = VBoxContainer.new()
		marker_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		marker_box.alignment = BoxContainer.ALIGNMENT_CENTER
		
		# Línea vertical
		var line = ColorRect.new()
		line.color = marker_color
		line.custom_minimum_size = Vector2(2, 8)
		marker_box.add_child(line)
		
		# Número
		var number = Label.new()
		number.text = str(markers[i])
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", 10)
		marker_box.add_child(number)
		
		markers_container.add_child(marker_box)

# ==================== SIGNALS ====================

func _connect_signals() -> void:
	slider.value_changed.connect(_on_slider_value_changed)
	slider_container.resized.connect(_update_bar_fill)

func _on_slider_value_changed(value: float) -> void:
	# ✅ No aplicar durante inicialización
	if is_initializing:
		return
	
	# Actualizar label
	value_label.text = "%d%%" % int(value)
	
	# Actualizar barra visual
	_update_bar_fill()
	
	# ✅ Aplicar al AudioServer
	_apply_to_audio_bus(value)
	
	print("🎚️ ", bus_name, " changed to: ", value, "% (", _linear_to_db(value / 100.0), " dB)")

# ==================== AUDIO ====================

func _apply_to_audio_bus(value: float) -> void:
	var bus_idx = AudioServer.get_bus_index(bus_name)
	
	if bus_idx == -1:
		push_warning("VolumeSlider: Bus '%s' not found" % bus_name)
		return
	
	# ✅ Convertir 0-100 a dB (-80 a 0)
	var db_value = _linear_to_db(value / 100.0)
	AudioServer.set_bus_volume_db(bus_idx, db_value)

func _linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log(linear) / log(10.0)

func _db_to_linear(db: float) -> float:
	if db <= -80.0:
		return 0.0
	return pow(10.0, db / 20.0)

# ==================== VISUAL UPDATES ====================

func _update_bar_fill() -> void:
	if not bar_fill or not slider or not slider_container:
		return
	
	var percentage = slider.value / 100.0
	var bar_width = slider_container.size.x * percentage
	
	bar_fill.custom_minimum_size = Vector2(bar_width, 0)
	bar_fill.size = Vector2(bar_width, slider_container.size.y)

# ==================== PUBLIC API ====================

## Obtener valor actual (0-100)
func get_value() -> float:
	return slider.value if slider else initial_value

## Establecer valor (0-100)
func set_value(value: float) -> void:
	if not slider:
		return
	
	# ✅ Activar flag para evitar aplicar al bus durante seteo manual
	is_initializing = true
	slider.value = clamp(value, 0, 100)
	value_label.text = "%d%%" % int(value)
	_update_bar_fill()
	is_initializing = false
	
	# ✅ AHORA SÍ aplicar al bus
	_apply_to_audio_bus(value)

## ✅ Cargar valor desde AudioServer
func _load_from_audio_bus() -> void:
	var bus_idx = AudioServer.get_bus_index(bus_name)
	
	if bus_idx == -1:
		print("⚠️ Bus not found: ", bus_name, ", using initial_value")
		set_value(initial_value)
		return
	
	var db_value = AudioServer.get_bus_volume_db(bus_idx)
	var linear_value = _db_to_linear(db_value)
	var percentage = linear_value * 100.0
	
	print("📂 Loading ", bus_name, ": ", db_value, " dB → ", percentage, "%")
	
	# ✅ Setear valor SIN aplicar al bus (ya está en el bus)
	is_initializing = true
	slider.value = clamp(percentage, 0, 100)
	value_label.text = "%d%%" % int(percentage)
	_update_bar_fill()
	is_initializing = false

## Cargar valor desde AudioServer (alias público)
func load_from_audio_bus() -> void:
	_load_from_audio_bus()
