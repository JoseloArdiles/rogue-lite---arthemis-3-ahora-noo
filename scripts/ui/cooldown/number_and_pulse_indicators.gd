# ==================== 🔢 NUMBER COOLDOWN INDICATOR ====================

extends CooldownIndicator
class_name NumberCooldownIndicator

## Indicador de cooldown con números grandes

var number_label: Label
var last_displayed_time: int = -1

func _ready() -> void:
	super._ready()
	
	if not config:
		return
	
	_create_number_label()

func _create_number_label() -> void:
	number_label = Label.new()
	add_child(number_label)
	
	number_label.add_theme_font_size_override("font_size", config.number_font_size)
	number_label.add_theme_constant_override("outline_size", 3)
	number_label.add_theme_color_override("font_outline_color", Color.BLACK)
	
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Tamaño mínimo para que no se corte
	number_label.custom_minimum_size = Vector2(config.number_font_size * 2, config.number_font_size * 1.5)
	
	update_label_position(number_label.custom_minimum_size)

func _update_visual(_progress: float) -> void:
	if not number_label:
		return
	
	if is_ready:
		number_label.text = config.number_ready_text
		number_label.add_theme_color_override("font_color", config.number_ready_color)
	else:
		var display_time: int
		
		if config.number_show_decimals:
			display_time = int(current_time * 10)  # Mostrar décimas
			number_label.text = "%.1f" % current_time
		else:
			display_time = int(ceil(current_time))
			number_label.text = str(display_time)
		
		if config.number_show_unit and not config.number_show_decimals:
			number_label.text += "s"
		
		number_label.add_theme_color_override("font_color", config.number_cooldown_color)
		
		# Animación de escala cuando cambia el número
		if config.number_animate_scale and display_time != last_displayed_time:
			_animate_number_change()
			last_displayed_time = display_time

func _animate_number_change() -> void:
	var tween = create_tween()
	tween.tween_property(number_label, "scale", Vector2(1.3, 1.3), 0.1).set_ease(Tween.EASE_OUT)
	tween.tween_property(number_label, "scale", Vector2(1.0, 1.0), 0.1).set_ease(Tween.EASE_IN)


# ==================== 💫 PULSE COOLDOWN INDICATOR ====================

class PulseCooldownIndicator extends CooldownIndicator:
	## Indicador con sprite que pulsa cuando está listo
	
	var icon_sprite: TextureRect
	var pulse_tween: Tween
	
	func _ready() -> void:
		super._ready()
		
		if not config:
			return
		
		_create_icon()
	
	func _create_icon() -> void:
		icon_sprite = TextureRect.new()
		add_child(icon_sprite)
		
		icon_sprite.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		icon_sprite.custom_minimum_size = config.pulse_icon_size
		icon_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		# Configurar textura inicial
		if is_ready and config.pulse_ready_icon:
			icon_sprite.texture = config.pulse_ready_icon
		elif config.pulse_cooldown_icon:
			icon_sprite.texture = config.pulse_cooldown_icon
		
		update_label_position(config.pulse_icon_size)
	
	func _update_visual(_progress: float) -> void:
		if not icon_sprite:
			return
		
		# Cambiar icono según estado
		if is_ready:
			if config.pulse_ready_icon:
				icon_sprite.texture = config.pulse_ready_icon
			
			# Iniciar pulso continuo
			_start_pulse()
			
			# Aplicar glow si está habilitado
			if config.pulse_glow_enabled:
				icon_sprite.modulate = config.pulse_glow_color
		else:
			if config.pulse_cooldown_icon:
				icon_sprite.texture = config.pulse_cooldown_icon
			
			# Detener pulso
			_stop_pulse()
			
			# Remover glow
			icon_sprite.modulate = Color.WHITE
			
			# Opcional: mostrar progreso con opacidad
			icon_sprite.modulate.a = 0.5 + (get_fill_progress() * 0.5)
	
	func _start_pulse() -> void:
		if pulse_tween and pulse_tween.is_running():
			return
		
		pulse_tween = create_tween()
		pulse_tween.set_loops()
		
		var duration = 1.0 / config.pulse_speed
		
		pulse_tween.tween_property(
			icon_sprite,
			"scale",
			Vector2.ONE * config.pulse_intensity,
			duration * 0.5
		).set_ease(Tween.EASE_IN_OUT)
		
		pulse_tween.tween_property(
			icon_sprite,
			"scale",
			Vector2.ONE,
			duration * 0.5
		).set_ease(Tween.EASE_IN_OUT)
	
	func _stop_pulse() -> void:
		if pulse_tween:
			pulse_tween.kill()
		
		# Volver a escala normal
		icon_sprite.scale = Vector2.ONE
	
	func _exit_tree() -> void:
		_stop_pulse()
