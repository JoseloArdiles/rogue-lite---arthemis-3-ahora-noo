extends Node
class_name ScreenShake

## Sistema de Screen Shake (sacudida de cámara)
## Se añade como Autoload o como hijo de la cámara

var camera: Camera2D
var shake_amount: float = 0.0
var original_offset: Vector2 = Vector2.ZERO
var is_shaking: bool = false

func _ready() -> void:
	set_process(false)

func shake(intensity: float, duration: float, target_camera: Camera2D = null) -> void:
	# Buscar cámara si no se proporciona
	if target_camera:
		camera = target_camera
	else:
		camera = get_viewport().get_camera_2d()
	
	if not camera:
		push_warning("ScreenShake: No camera found!")
		return
	
	# Guardar offset original si no estamos ya haciendo shake
	if not is_shaking:
		original_offset = camera.offset
	
	shake_amount = intensity
	is_shaking = true
	set_process(true)
	
	# Timer para detener el shake
	var timer = get_tree().create_timer(duration)
	await timer.timeout
	
	_stop_shake()

func _process(_delta: float) -> void:
	if not is_shaking or not camera:
		return
	
	# Aplicar shake aleatorio
	camera.offset = original_offset + Vector2(
		randf_range(-shake_amount, shake_amount),
		randf_range(-shake_amount, shake_amount)
	)

func _stop_shake() -> void:
	is_shaking = false
	set_process(false)
	
	if camera:
		# Volver suavemente al offset original
		var tween = create_tween()
		tween.tween_property(camera, "offset", original_offset, 0.1).set_ease(Tween.EASE_OUT)
	
	shake_amount = 0.0
