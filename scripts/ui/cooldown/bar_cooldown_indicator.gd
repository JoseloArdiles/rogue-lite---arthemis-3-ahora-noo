extends CooldownIndicator
class_name BarCooldownIndicator

## 📊 INDICADOR DE BARRA DE COOLDOWN
## Barra horizontal o vertical que se llena

var background_bar: ColorRect
var progress_bar: ColorRect
var border: Panel

# ==================== ⚙️ SETUP ====================

func _ready() -> void:
	super._ready()
	
	if not config:
		return
	
	_create_bar()
	update_label_position(config.bar_size)

## Crear los componentes de la barra
func _create_bar() -> void:
	# Borde
	if config.bar_show_border:
		border = Panel.new()
		add_child(border)
		
		var style = StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT
		style.border_width_left = config.bar_border_width
		style.border_width_top = config.bar_border_width
		style.border_width_right = config.bar_border_width
		style.border_width_bottom = config.bar_border_width
		style.border_color = config.bar_border_color
		
		border.add_theme_stylebox_override("panel", style)
		border.size = config.bar_size
		border.z_index = 2
	
	# Fondo
	background_bar = ColorRect.new()
	add_child(background_bar)
	background_bar.color = config.bar_background_color
	background_bar.size = config.bar_size
	background_bar.z_index = 0
	
	# Progreso
	progress_bar = ColorRect.new()
	add_child(progress_bar)
	progress_bar.color = config.bar_cooldown_color
	progress_bar.z_index = 1
	
	_update_bar_size(0.0)

# ==================== 🎨 UPDATE VISUAL ====================

func _update_visual(_progress: float) -> void:
	_update_bar_size(get_fill_progress())
	_update_bar_color()

## Actualizar tamaño de la barra según progreso
func _update_bar_size(fill_progress: float) -> void:
	if not progress_bar:
		return
	
	if config.bar_orientation == CooldownIndicatorConfig.BarOrientation.HORIZONTAL:
		# Barra horizontal: crece de izquierda a derecha
		progress_bar.size = Vector2(
			config.bar_size.x * fill_progress,
			config.bar_size.y
		)
	else:
		# Barra vertical: crece de abajo hacia arriba
		var height = config.bar_size.y * fill_progress
		progress_bar.size = Vector2(
			config.bar_size.x,
			height
		)
		progress_bar.position.y = config.bar_size.y - height

## Actualizar color según estado
func _update_bar_color() -> void:
	if not progress_bar:
		return
	
	var target_color = config.bar_ready_color if is_ready else config.bar_cooldown_color
	
	# Transición suave de color
	var tween = create_tween()
	tween.tween_property(progress_bar, "color", target_color, 0.2)
