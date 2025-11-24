extends Node2D
class_name FloatingDamageNumber

## Número flotante que muestra daño/curación
## Se anima automáticamente y se autodestruye

var label: Label
var amount: int = 0
var is_critical: bool = false
var is_heal: bool = false
var duration: float = 1.0
var rise_height: float = 50.0

func _ready() -> void:
	# Crear el Label
	label = Label.new()
	add_child(label)
	
	# Configurar el label
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Posición inicial centrada
	label.position = Vector2(-20, -10)
	label.size = Vector2(40, 20)
	
	# Iniciar animación
	_animate()

func setup(value: int, color: Color, font_size: int, is_crit: bool = false, heal: bool = false) -> void:
	amount = value
	is_critical = is_crit
	is_heal = heal
	
	if label:
		# Configurar texto
		if is_heal:
			label.text = "+%d HP" % abs(amount)
		elif is_crit:
			label.text = "%d!" % abs(amount)
		else:
			label.text = "%d" % abs(amount)
		
		# Configurar apariencia
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", color)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 2)

func _animate() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Movimiento hacia arriba con curva
	tween.tween_property(self, "position:y", position.y - rise_height, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	
	# Movimiento horizontal aleatorio ligero
	var random_offset = randf_range(-10, 10)
	tween.tween_property(self, "position:x", position.x + random_offset, duration * 0.5).set_ease(Tween.EASE_OUT)
	
	# Fade out en la segunda mitad
	tween.tween_property(label, "modulate:a", 0.0, duration * 0.5).set_delay(duration * 0.5)
	
	# Escala (más grande si es crítico)
	if is_critical:
		tween.tween_property(label, "scale", Vector2(1.3, 1.3), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.15).set_delay(0.15)
	
	# Autodestruir al terminar
	await tween.finished
	queue_free()
