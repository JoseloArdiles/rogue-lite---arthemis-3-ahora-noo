extends CanvasLayer
class_name BossAttackNameUI

## 📢 UI DE NOMBRES DE ATAQUES DEL BOSS
## Muestra nombres dramáticos de ataques en pantalla

# ==================== 📦 CONFIGURACIÓN ====================

@export_group("Visual")
## Color del texto (dorado por defecto)
@export var text_color: Color = Color(1.0, 0.9, 0.2)

## Color del borde del texto
@export var outline_color: Color = Color(0.0, 0.0, 0.0)

## Tamaño de fuente
@export var font_size: int = 72

## Grosor del borde
@export var outline_size: int = 8

@export_group("Animation")
## Duración de la animación de entrada (segundos)
@export var enter_duration: float = 0.3

## Duración que permanece visible (segundos)
@export var display_duration: float = 1.5

## Duración de la animación de salida (segundos)
@export var exit_duration: float = 0.3

## Escala inicial (más pequeño)
@export var start_scale: float = 0.5

## Escala final (normal)
@export var end_scale: float = 1.0

## Overshooting de la escala (efecto bounce)
@export var overshoot_scale: float = 1.2

@export_group("Audio")
## Reproducir sonido al mostrar
@export var play_sound: bool = true

## Nombre del sonido
@export var attack_announce_sound: String = "enemies/boss/attack_announce"

## Volumen del sonido (dB)
@export var sound_volume: float = 5.0

# ==================== 🎯 REFERENCIAS ====================

var label: Label
var is_showing: bool = false

# ==================== 🛠️ SETUP ====================

func _ready() -> void:
	layer = 100  # Siempre visible encima de todo
	_create_label()
	hide_attack_name()
	print("BossAttackNameUI initialized")

func _create_label() -> void:
	label = Label.new()
	add_child(label)
	
	# Configuración del label
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	
	# Estilo
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color)
	label.add_theme_color_override("font_outline_color", outline_color)
	label.add_theme_constant_override("outline_size", outline_size)
	
	# Posición y tamaño
	_update_label_position()
	
	# Conectar cambio de tamaño de ventana
	get_tree().root.size_changed.connect(_update_label_position)

func _update_label_position() -> void:
	if not label:
		return
	
	var viewport_size = get_viewport().get_visible_rect().size
	label.size = viewport_size
	label.position = Vector2.ZERO

# ==================== 🎯 API PRINCIPAL ====================

## Mostrar nombre de ataque con animación
func show_attack_name(attack_name: String, danger_level: float = 0.5) -> void:
	if is_showing:
		# Si ya hay uno mostrándose, cancelarlo
		hide_attack_name()
	
	is_showing = true
	
	# Configurar texto
	label.text = attack_name
	label.visible = true
	
	# Ajustar color según peligrosidad
	var color = _get_color_by_danger(danger_level)
	label.add_theme_color_override("font_color", color)
	
	# Sonido
	if play_sound:
		AudioManager.play_sfx(attack_announce_sound, sound_volume)
	
	# Animación
	_animate_entrance()
	
	print("📢 Attack name shown: ", attack_name)

## Ocultar nombre de ataque
func hide_attack_name() -> void:
	if not is_showing:
		return
	
	is_showing = false
	_animate_exit()

# ==================== 🎬 ANIMACIONES ====================

func _animate_entrance() -> void:
	# Estado inicial
	label.scale = Vector2(start_scale, start_scale)
	label.modulate.a = 0.0
	
	# Crear tween
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Escala con overshoot (efecto bounce)
	var scale_tween = tween.tween_property(label, "scale", Vector2(overshoot_scale, overshoot_scale), enter_duration * 0.6)
	scale_tween.set_trans(Tween.TRANS_BACK)
	scale_tween.set_ease(Tween.EASE_OUT)
	
	tween.chain().tween_property(label, "scale", Vector2(end_scale, end_scale), enter_duration * 0.4)
	
	# Fade in
	tween.parallel().tween_property(label, "modulate:a", 1.0, enter_duration * 0.5)
	
	# Esperar y luego salir
	await tween.finished
	await get_tree().create_timer(display_duration).timeout
	
	if is_showing:
		hide_attack_name()

func _animate_exit() -> void:
	if not label.visible:
		return
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Escalar hacia abajo
	tween.tween_property(label, "scale", Vector2(0.5, 0.5), exit_duration)
	
	# Fade out
	tween.tween_property(label, "modulate:a", 0.0, exit_duration)
	
	await tween.finished
	label.visible = false
	is_showing = false

# ==================== 🎨 HELPERS ====================

func _get_color_by_danger(danger_level: float) -> Color:
	# Interpolate entre amarillo (bajo) y rojo (alto)
	var safe_color = Color(1.0, 1.0, 0.2)  # Amarillo
	var danger_color = Color(1.0, 0.2, 0.2)  # Rojo
	
	return safe_color.lerp(danger_color, danger_level)

# ==================== 📢 API EXTENDIDA ====================

## Mostrar con efecto de shake adicional
func show_attack_name_with_shake(attack_name: String, danger_level: float = 0.5, shake_intensity: float = 10.0) -> void:
	show_attack_name(attack_name, danger_level)
	
	# Agregar shake durante la animación
	_add_shake_effect(shake_intensity)

func _add_shake_effect(intensity: float) -> void:
	var original_pos = label.position
	
	for i in 8:
		var shake_offset = Vector2(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity)
		)
		label.position = original_pos + shake_offset
		await get_tree().create_timer(0.05).timeout
	
	label.position = original_pos

## Mostrar con subtítulo adicional
func show_attack_with_subtitle(attack_name: String, subtitle: String, danger_level: float = 0.5) -> void:
	var full_text = attack_name + "\n" + subtitle
	show_attack_name(full_text, danger_level)
