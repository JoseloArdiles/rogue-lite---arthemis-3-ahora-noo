extends Node
class_name HitEffectManager

## Sistema centralizado para gestionar todos los efectos visuales de golpe
## V2: Con filtros de multiplayer para controlar qué efectos se muestran

# Escena del número flotante (debe ser asignada)
const FLOATING_NUMBER_SCRIPT = preload("res://scripts/effects/floating_damage_number.gd")

# Referencias
var screen_shaker: ScreenShake

func _ready() -> void:
	# Crear screen shaker si no existe
	if not screen_shaker:
		screen_shaker = ScreenShake.new()
		add_child(screen_shaker)

# ==================== FUNCIÓN PRINCIPAL ====================

## Ejecutar todos los efectos configurados al recibir/infligir daño
## 🆕 Ahora detecta si el evento es local o remoto
func play_hit_effects(
	target: Node2D,
	amount: int,
	config: HitEffectsConfig,
	is_heal: bool = false,
	is_critical: bool = false
) -> void:
	
	if not is_instance_valid(target) or not config:
		return
	
	# 🆕 DETECTAR SI ES EVENTO LOCAL O REMOTO
	var is_local_event = _is_local_event(target)
	var is_damage_to_player = target.is_in_group("playable_character")
	
	if not is_heal:
		AudioManager.play_impact_sound(amount, is_critical)
	else:
		AudioManager.play_heal_sound(is_critical)	
	# 🆕 VERIFICAR FILTROS
	if not config.should_show_effects(is_local_event, is_damage_to_player):
		return
	
	# 1. Números flotantes
	if config.should_show_damage_number():
		_spawn_damage_number(target, amount, config, is_heal, is_critical)
	
	# 2. Flash de color
	if config.should_flash():
		_play_color_flash(target, config, is_heal)
	
	# 3. Partículas
	if config.should_spawn_particles():
		_spawn_hit_particles(target, config, is_heal)
	
	# 4. Screen shake (🆕 CON FILTROS)
	if not is_heal and config.should_shake_screen_filtered(amount, is_local_event, is_damage_to_player):
		_play_screen_shake(config)
	
	# 5. Freeze frame
	if not is_heal and config.should_freeze_frame(amount):
		_play_freeze_frame(config)

# ==================== 🆕 DETECCIÓN DE EVENTO LOCAL ====================

func _is_local_event(target: Node2D) -> bool:
	# Si no hay multiplayer, siempre es local
	if not multiplayer.has_multiplayer_peer():
		return true
	
	# Verificar si el target es nuestro personaje local
	if target.has_method("is_multiplayer_authority"):
		return target.is_multiplayer_authority()
	
	# Para personajes jugables, verificar la propiedad is_local_player
	if target.is_in_group("playable_character") and "is_local_player" in target:
		return target.is_local_player
	
	# Para enemigos (spawneados por servidor), considerar local si somos servidor
	if target.is_in_group("enemies"):
		return multiplayer.is_server()
	
	# Por defecto, asumir que es local
	return true

# ==================== NÚMEROS FLOTANTES ====================

func _spawn_damage_number(
	target: Node2D,
	amount: int,
	config: HitEffectsConfig,
	is_heal: bool,
	is_critical: bool
) -> void:
	var number = Node2D.new()
	var _script_instance = FLOATING_NUMBER_SCRIPT.new()
	number.set_script(FLOATING_NUMBER_SCRIPT)
	
	# Posición sobre el objetivo
	number.global_position = target.global_position + Vector2(0, -20)
	
	# Añadir al árbol (al root para que no se mueva con el personaje)
	target.get_tree().root.add_child(number)
	
	# Configurar
	var color = config.heal_color if is_heal else config.get_damage_color(is_critical)
	var font_size = config.get_damage_font_size(is_critical)
	
	number.setup(amount, color, font_size, is_critical, is_heal)
	number.duration = config.number_duration
	number.rise_height = config.number_rise_height

# ==================== FLASH DE COLOR ====================

func _play_color_flash(target: Node2D, config: HitEffectsConfig, is_heal: bool) -> void:
	var sprite = target.get_node_or_null("AnimatedSprite2D")
	if not sprite:
		sprite = target.get_node_or_null("Sprite2D")
	
	if not sprite:
		return
	
	var original_modulate = sprite.modulate
	var flash_color = config.heal_flash_color if is_heal else config.damage_flash_color
	
	# Mezclar color original con color de flash
	var target_color = original_modulate.lerp(flash_color, config.flash_intensity)
	
	var tween = target.create_tween()
	tween.tween_property(sprite, "modulate", target_color, config.flash_duration * 0.3)
	tween.tween_property(sprite, "modulate", original_modulate, config.flash_duration * 0.7)

# ==================== PARTÍCULAS ====================

func _spawn_hit_particles(target: Node2D, config: HitEffectsConfig, is_heal: bool) -> void:
	var particle_color = config.particle_heal_color if is_heal else config.particle_damage_color
	
	for i in config.particle_count:
		_create_particle(
			target.global_position,
			particle_color,
			config.particle_size,
			config.particle_speed,
			config.particle_lifetime,
			target.get_tree()
		)

func _create_particle(
	pos: Vector2,
	color: Color,
	size: float,
	speed: float,
	lifetime: float,
	tree: SceneTree
) -> void:
	# Crear partícula simple (círculo coloreado)
	var particle = Node2D.new()
	var circle = _create_circle_sprite(size, color)
	particle.add_child(circle)
	
	particle.global_position = pos
	tree.root.add_child(particle)
	
	# Dirección aleatoria
	var angle = randf() * TAU
	var velocity = Vector2(cos(angle), sin(angle)) * speed
	
	# Animar
	var tween = particle.create_tween()
	tween.set_parallel(true)
	
	# Movimiento
	var target_pos = pos + velocity * lifetime
	tween.tween_property(particle, "global_position", target_pos, lifetime).set_ease(Tween.EASE_OUT)
	
	# Fade out
	tween.tween_property(circle, "modulate:a", 0.0, lifetime).set_ease(Tween.EASE_IN)
	
	# Escala (se hace más pequeño)
	tween.tween_property(circle, "scale", Vector2(0.2, 0.2), lifetime).set_ease(Tween.EASE_IN)
	
	await tween.finished
	particle.queue_free()

func _create_circle_sprite(radius: float, color: Color) -> Polygon2D:
	var circle = Polygon2D.new()
	var points = PackedVector2Array()
	var segments = 12
	
	for i in segments:
		var angle = (i / float(segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	circle.polygon = points
	circle.color = color
	return circle

# ==================== SCREEN SHAKE ====================

func _play_screen_shake(config: HitEffectsConfig) -> void:
	if screen_shaker:
		screen_shaker.shake(config.shake_intensity, config.shake_duration)

# ==================== FREEZE FRAME ====================

func _play_freeze_frame(config: HitEffectsConfig) -> void:
	# Pausar el juego brevemente para dar sensación de impacto
	get_tree().paused = true
	await get_tree().create_timer(config.freeze_duration, true, false, true).timeout
	get_tree().paused = false

# ==================== FUNCIONES HELPER PÚBLICAS ====================

## Crear efecto de daño rápido (shortcut)
func damage_effect(target: Node2D, damage: int, config: HitEffectsConfig) -> void:
	play_hit_effects(target, damage, config, false, false)

## Crear efecto de daño crítico
func critical_damage_effect(target: Node2D, damage: int, config: HitEffectsConfig) -> void:
	play_hit_effects(target, damage, config, false, true)

## Crear efecto de curación
func heal_effect(target: Node2D, heal_amount: int, config: HitEffectsConfig) -> void:
	play_hit_effects(target, heal_amount, config, true, false)
