extends Node2D
class_name PingMarker

## Marcador de ping en el mapa
## Aparece cuando un jugador hace click derecho para señalar una ubicación

@export var config: CommunicationConfig

var circle_sprite: Sprite2D
var pulse_timer: float = 0.0
var lifetime: float = 0.0

func _ready() -> void:
	if not config:
		push_warning("PingMarker: No config assigned")
		return
	
	_create_visual()
	_animate_entrance()

func _create_visual() -> void:
	# Crear círculo visual
	circle_sprite = Sprite2D.new()
	add_child(circle_sprite)
	
	# Crear textura circular (simple)
	var image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	
	for x in range(64):
		for y in range(64):
			var dist = Vector2(x - 32, y - 32).length()
			if dist < 28 and dist > 24:
				image.set_pixel(x, y, Color.YELLOW)
	
	var texture = ImageTexture.create_from_image(image)
	circle_sprite.texture = texture
	circle_sprite.modulate = Color(1, 1, 0, 0.8)

func _animate_entrance() -> void:
	scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

func _process(delta: float) -> void:
	if not config:
		return
	
	lifetime += delta
	pulse_timer += delta
	
	# Animación de pulso
	var pulse = 1.0 + sin(pulse_timer * config.ping_pulse_speed * PI) * 0.2
	circle_sprite.scale = Vector2(pulse, pulse)
	
	# Fade out al final
	if lifetime >= config.ping_duration - 1.0:
		var fade_progress = lifetime - (config.ping_duration - 1.0)
		modulate.a = 1.0 - fade_progress
	
	# Auto-destruir
	if lifetime >= config.ping_duration:
		queue_free()
