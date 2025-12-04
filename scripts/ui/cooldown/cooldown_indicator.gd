extends Control
class_name CooldownIndicator

## 🎯 INDICADOR DE COOLDOWN BASE
## Clase base abstracta para todos los tipos de indicadores

# ==================== 🎨 CONFIGURACIÓN ====================
var config: CooldownIndicatorConfig

# ==================== 📊 ESTADO ====================
var current_time: float = 0.0
var max_time: float = 1.0
var is_ready: bool = true
var is_visible_cached: bool = true

# ==================== 🎭 COMPONENTES ====================
var ability_label: Label
var ready_sound_player: AudioStreamPlayer

# ==================== 📡 SEÑALES ====================
signal cooldown_started(duration: float)
signal cooldown_updated(time_remaining: float, progress: float)
signal cooldown_finished()

# ==================== ⚙️ SETUP ====================

func _ready() -> void:
	if not config:
		push_error("CooldownIndicator: No config assigned!")
		return
	
	_setup_position()
	_setup_label()
	_setup_sound()
	
	# Ocultar al inicio si está listo
	if is_ready and config.hide_when_ready:
		modulate.a = 0.0

## Configurar posición según config
func _setup_position() -> void:
	var viewport_size = get_viewport_rect().size
	position = config.get_absolute_position(viewport_size)
	scale = Vector2.ONE * config.get_adjusted_scale(viewport_size)

## Crear label del nombre de habilidad
func _setup_label() -> void:
	if not config.show_ability_name:
		return
	
	ability_label = Label.new()
	add_child(ability_label)
	
	ability_label.add_theme_font_size_override("font_size", config.label_font_size)
	ability_label.add_theme_color_override("font_color", config.label_color)
	ability_label.add_theme_constant_override("outline_size", 1)
	ability_label.add_theme_color_override("font_outline_color", Color.BLACK)
	
	ability_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ability_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

## Configurar reproductor de sonido
func _setup_sound() -> void:
	if not config.play_ready_sound or config.ready_sound_path.is_empty():
		return
	
	ready_sound_player = AudioStreamPlayer.new()
	add_child(ready_sound_player)
	
	var sound = load(config.ready_sound_path)
	if sound:
		ready_sound_player.stream = sound

# ==================== 🔄 UPDATE ====================

func _process(delta: float) -> void:
	if not is_ready:
		current_time -= delta
		
		if current_time <= 0:
			current_time = 0
			_on_cooldown_complete()
		
		_update_visual(get_progress())
		cooldown_updated.emit(current_time, get_progress())

## Obtener progreso (0.0 = completo, 1.0 = inicio)
func get_progress() -> float:
	if max_time <= 0:
		return 0.0
	return current_time / max_time

## Obtener progreso inverso (0.0 = inicio, 1.0 = completo)
func get_fill_progress() -> float:
	return 1.0 - get_progress()

# ==================== 🎯 CONTROL PÚBLICO ====================

## Iniciar cooldown
func start_cooldown(duration: float) -> void:
	if duration <= 0:
		return
	
	max_time = duration
	current_time = duration
	is_ready = false
	
	_show_indicator()
	_update_visual(1.0)
	
	cooldown_started.emit(duration)

## Resetear (marcar como listo)
func reset() -> void:
	is_ready = true
	current_time = 0.0
	
	_update_visual(0.0)
	
	if config.hide_when_ready:
		_hide_indicator()

## Forzar actualización
func force_update(time_remaining: float, max_duration: float) -> void:
	current_time = time_remaining
	max_time = max_duration
	is_ready = (time_remaining <= 0)
	
	_update_visual(get_progress())

## Establecer nombre de habilidad
func set_ability_name(ability_name: String) -> void:
	if ability_label:
		ability_label.text = ability_name if config.custom_ability_name.is_empty() else config.custom_ability_name

## Actualizar posición del label
func update_label_position(indicator_size: Vector2) -> void:
	if not ability_label:
		return
	
	match config.label_position:
		CooldownIndicatorConfig.LabelPosition.ABOVE:
			ability_label.position = Vector2(-ability_label.size.x / 2, -ability_label.size.y - 5)
		CooldownIndicatorConfig.LabelPosition.BELOW:
			ability_label.position = Vector2(-ability_label.size.x / 2, indicator_size.y + 5)
		CooldownIndicatorConfig.LabelPosition.LEFT:
			ability_label.position = Vector2(-ability_label.size.x - 5, indicator_size.y / 2 - ability_label.size.y / 2)
		CooldownIndicatorConfig.LabelPosition.RIGHT:
			ability_label.position = Vector2(indicator_size.x + 5, indicator_size.y / 2 - ability_label.size.y / 2)
		CooldownIndicatorConfig.LabelPosition.INSIDE:
			ability_label.position = Vector2(indicator_size.x / 2 - ability_label.size.x / 2, indicator_size.y / 2 - ability_label.size.y / 2)

# ==================== 🎭 CALLBACKS ====================

## Callback cuando el cooldown termina
func _on_cooldown_complete() -> void:
	is_ready = true
	
	if config.show_ready_animation:
		_play_ready_animation()
	
	if config.play_ready_sound and ready_sound_player:
		ready_sound_player.play()
	
	cooldown_finished.emit()
	
	if config.hide_when_ready:
		_hide_indicator()

# ==================== 🎬 ANIMACIONES ====================

## Mostrar indicador con fade
func _show_indicator() -> void:
	if not config.use_fade_transition:
		modulate.a = 1.0
		return
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, config.fade_duration)

## Ocultar indicador con fade
func _hide_indicator() -> void:
	if not config.use_fade_transition:
		modulate.a = 0.0
		return
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, config.fade_duration)

## Reproducir animación cuando está listo
func _play_ready_animation() -> void:
	var duration = config.ready_animation_duration
	
	match config.ready_animation:
		CooldownIndicatorConfig.ReadyAnimation.FLASH:
			_animate_flash(duration)
		CooldownIndicatorConfig.ReadyAnimation.GROW:
			_animate_grow(duration)
		CooldownIndicatorConfig.ReadyAnimation.PULSE:
			_animate_pulse(duration)
		CooldownIndicatorConfig.ReadyAnimation.SPIN:
			_animate_spin(duration)

func _animate_flash(duration: float) -> void:
	var tween = create_tween()
	tween.set_loops(3)
	tween.tween_property(self, "modulate:a", 0.3, duration / 6)
	tween.tween_property(self, "modulate:a", 1.0, duration / 6)

func _animate_grow(duration: float) -> void:
	var original_scale = scale
	var tween = create_tween()
	tween.tween_property(self, "scale", original_scale * 1.3, duration * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", original_scale, duration * 0.7).set_ease(Tween.EASE_OUT)

func _animate_pulse(duration: float) -> void:
	var tween = create_tween()
	tween.set_loops(3)
	tween.tween_property(self, "scale", scale * 1.15, duration / 6)
	tween.tween_property(self, "scale", scale, duration / 6)

func _animate_spin(duration: float) -> void:
	var tween = create_tween()
	tween.tween_property(self, "rotation", TAU, duration).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): rotation = 0)

# ==================== 🎨 VIRTUAL - DEBE SER IMPLEMENTADO ====================

## VIRTUAL: Actualizar visual según progreso (0.0 = completo, 1.0 = inicio)
func _update_visual(_progress: float) -> void:
	push_error("CooldownIndicator._update_visual() must be implemented in subclass!")
