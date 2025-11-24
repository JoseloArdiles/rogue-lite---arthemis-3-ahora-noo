extends Control
class_name QuickResponse

## Botón de respuesta rápida que aparece al recibir un mensaje
## Permite responder con un "👍 OK" rápidamente

signal response_sent(message: String)

@export var config: CommunicationConfig

var button: Button
var lifetime: float = 0.0
var responding_to: String = ""

func _ready() -> void:
	if not config:
		push_warning("QuickResponse: No config assigned")
		return
	
	_create_button()
	_animate_entrance()

func _create_button() -> void:
	button = Button.new()
	add_child(button)
	
	button.text = config.quick_response_text
	button.custom_minimum_size = Vector2(100, 40)
	
	# Estilo
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = Color(0.3, 0.6, 0.3, 0.9)
	style_normal.corner_radius_top_left = 8
	style_normal.corner_radius_top_right = 8
	style_normal.corner_radius_bottom_left = 8
	style_normal.corner_radius_bottom_right = 8
	button.add_theme_stylebox_override("normal", style_normal)
	
	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = Color(0.4, 0.7, 0.4, 1.0)
	style_hover.corner_radius_top_left = 8
	style_hover.corner_radius_top_right = 8
	style_hover.corner_radius_bottom_left = 8
	style_hover.corner_radius_bottom_right = 8
	button.add_theme_stylebox_override("hover", style_hover)
	
	button.pressed.connect(_on_button_pressed)

func _animate_entrance() -> void:
	modulate.a = 0
	scale = Vector2(0.5, 0.5)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

func _process(delta: float) -> void:
	if not config:
		return
	
	lifetime += delta
	
	# Fade out cerca del final
	if lifetime >= config.quick_response_duration - 0.5:
		var fade_progress = (lifetime - (config.quick_response_duration - 0.5)) / 0.5
		modulate.a = 1.0 - fade_progress
	
	# Auto-destruir
	if lifetime >= config.quick_response_duration:
		queue_free()

func _on_button_pressed() -> void:
	response_sent.emit(config.quick_response_text)
	
	# Animación de salida rápida
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	tween.tween_property(self, "scale", Vector2(0.5, 0.5), 0.15)
	tween.tween_callback(queue_free)

func set_responding_to(sender: String) -> void:
	responding_to = sender
