extends Node2D
class_name OverheadMessageIndicator

## Indicador de mensaje que aparece sobre la cabeza del personaje
## Muestra emoji + texto breve con animación bounce y fade

@export var config: CommunicationConfig

var message_label: Label
var emoji_label: Label
var background_panel: Panel

var duration: float = 3.0
var elapsed_time: float = 0.0

func _ready() -> void:
	if not config:
		push_warning("OverheadMessageIndicator: No config assigned")
		return
	
	# Crear estructura visual
	_create_visual_elements()
	
	# Posicionar por encima del personaje
	position = Vector2(0, -60)  # Ajustar según tamaño del sprite
	
	# Animación de entrada
	_animate_entrance()

func _create_visual_elements() -> void:
	# Panel de fondo
	background_panel = Panel.new()
	add_child(background_panel)
	
	var style = StyleBoxFlat.new()
	style.bg_color = config.message_panel_color
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color.WHITE
	style.corner_radius_top_left = config.message_corner_radius
	style.corner_radius_top_right = config.message_corner_radius
	style.corner_radius_bottom_left = config.message_corner_radius
	style.corner_radius_bottom_right = config.message_corner_radius
	background_panel.add_theme_stylebox_override("panel", style)
	background_panel.custom_minimum_size = Vector2(80, 40)
	background_panel.position = Vector2(-40, -20)  # Centrar
	
	# Label de emoji
	emoji_label = Label.new()
	background_panel.add_child(emoji_label)
	emoji_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emoji_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emoji_label.position = Vector2(0, 0)
	emoji_label.custom_minimum_size = Vector2(80, 40)
	emoji_label.add_theme_font_size_override("font_size", config.overhead_emoji_size)

func set_message(emoji: String, character_type: String) -> void:
	if emoji_label:
		emoji_label.text = emoji
		
		# Color según tipo de personaje
		if config:
			emoji_label.add_theme_color_override("font_color", config.get_character_color(character_type))

func _animate_entrance() -> void:
	if not config:
		return
	
	# Empezar desde abajo
	modulate.a = 0
	var start_pos = position
	position.y += 20
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Bounce hacia arriba
	tween.tween_property(self, "position:y", start_pos.y - config.overhead_bounce_height, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	
	# Volver a posición normal
	tween.chain().tween_property(self, "position:y", start_pos.y, 0.2).set_ease(Tween.EASE_IN_OUT)

func _process(delta: float) -> void:
	if not config:
		return
	
	elapsed_time += delta
	
	# Fade out cerca del final
	if elapsed_time >= config.overhead_duration - config.overhead_fade_time:
		var fade_progress = (elapsed_time - (config.overhead_duration - config.overhead_fade_time)) / config.overhead_fade_time
		modulate.a = 1.0 - fade_progress
	
	# Auto-destruir
	if elapsed_time >= config.overhead_duration:
		queue_free()

## Actualizar posición relativa al personaje (llamar desde el personaje)
func update_position(character_position: Vector2, character_flip: bool) -> void:
	global_position = character_position + Vector2(0, -60)
	
	# Flip horizontal si el personaje está volteado
	scale.x = -1 if character_flip else 1
