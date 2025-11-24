extends Node2D
class_name TypingIndicator

## Indicador de "escribiendo..." que aparece sobre el personaje
## Se muestra cuando un jugador abre la rueda de comunicación

@export var config: CommunicationConfig

var dots_label: Label
var background: Panel
var dot_count: int = 0
var animation_timer: float = 0.0

func _ready() -> void:
	if not config:
		push_warning("TypingIndicator: No config assigned")
		return
	
	_create_visual()
	position = Vector2(0, -50)

func _create_visual() -> void:
	# Panel de fondo
	background = Panel.new()
	add_child(background)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.2, 0.2, 0.9)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	background.add_theme_stylebox_override("panel", style)
	background.custom_minimum_size = Vector2(60, 30)
	background.position = Vector2(-30, -15)
	
	# Label de puntos
	dots_label = Label.new()
	background.add_child(dots_label)
	dots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dots_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dots_label.custom_minimum_size = Vector2(60, 30)
	dots_label.add_theme_font_size_override("font_size", 20)
	dots_label.text = "."
	
	# Animación de entrada
	modulate.a = 0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.2)

func _process(delta: float) -> void:
	if not config:
		return
	
	animation_timer += delta
	
	if animation_timer >= config.typing_animation_speed:
		animation_timer = 0.0
		dot_count = (dot_count + 1) % (config.typing_dot_count + 1)
		
		var dots = ""
		for i in range(dot_count):
			dots += "."
		
		if dots_label:
			dots_label.text = dots if dots != "" else "."

func remove() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
