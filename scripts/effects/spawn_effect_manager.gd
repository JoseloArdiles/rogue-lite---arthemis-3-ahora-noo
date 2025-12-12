extends Node
class_name SpawnEffectManager

## 🎨 SPAWN EFFECT MANAGER
## Sistema centralizado para gestionar todos los efectos visuales de spawn
## Maneja efectos de entrada e inmunidad inicial

# ==================== 📡 SEÑALES ====================

signal spawn_effect_started(character: Character)
signal spawn_effect_completed(character: Character)
signal immunity_started(character: Character)
signal immunity_ended(character: Character)

# ==================== 🎯 REFERENCIAS ====================

var screen_shaker: ScreenShake

# ==================== 🛠️ SETUP ====================

func _ready() -> void:
	# Crear screen shaker si no existe
	if not screen_shaker:
		screen_shaker = ScreenShake.new()
		add_child(screen_shaker)
	
	print("✨ SpawnEffectManager initialized")

# ==================== 🌟 API PRINCIPAL ====================

## Ejecutar efecto completo de spawn (entrada + inmunidad)
func play_spawn_effects(character: Character, config: SpawnEffectsConfig) -> void:
	if not is_instance_valid(character) or not config:
		push_error("SpawnEffectManager: Invalid character or config!")
		return
	
	print("🎨 Playing spawn effects for: ", character.name)
	print("  └─ Entry: ", config.get_entry_effect_name())
	print("  └─ Shield: ", config.get_shield_effect_name())
	
	spawn_effect_started.emit(character)
	
	# 1. Deshabilitar colisiones si está configurado
	var original_collision_layer = character.collision_layer
	var original_collision_mask = character.collision_mask
	
	if config.advanced_disable_collision_during_spawn:
		character.collision_layer = 0
		character.collision_mask = 0
	
	# 2. Hacer invisible inicialmente (el efecto lo hará visible)
	if character.animated_sprite:
		character.animated_sprite.modulate.a = 0.0
	
	# 3. Ejecutar efecto de entrada
	await _play_entry_effect(character, config)
	
	# 4. Restaurar colisiones
	if config.advanced_disable_collision_during_spawn:
		character.collision_layer = original_collision_layer
		character.collision_mask = original_collision_mask
	
	# 5. Aplicar inmunidad con efecto visual
	_apply_immunity_shield(character, config)
	
	spawn_effect_completed.emit(character)

# ==================== 🎭 EFECTOS DE ENTRADA ====================

func _play_entry_effect(character: Character, config: SpawnEffectsConfig) -> void:
	match config.entry_effect:
		SpawnEffectsConfig.EntryEffect.NONE:
			# Solo fade in simple
			await _effect_simple_fade_in(character, config)
		
		SpawnEffectsConfig.EntryEffect.PORTAL_MAGICO:
			await _effect_portal_magico(character, config)
		
		SpawnEffectsConfig.EntryEffect.CAIDA_METEORICA:
			await _effect_caida_meteorica(character, config)
		
		SpawnEffectsConfig.EntryEffect.MATERIALIZACION_DIGITAL:
			await _effect_materializacion_digital(character, config)
		
		SpawnEffectsConfig.EntryEffect.INVOCACION_EPICA:
			await _effect_invocacion_epica(character, config)

# ==================== 🌀 PORTAL MÁGICO ====================

func _effect_portal_magico(character: Character, config: SpawnEffectsConfig) -> void:
	var spawn_pos = character.global_position
	
	# 1. Crear círculo del portal en el suelo
	var portal_circle = _create_portal_circle(spawn_pos, config)
	character.get_tree().root.add_child(portal_circle)
	
	# 2. Crear partículas en espiral
	_spawn_spiral_particles(spawn_pos, config)
	
	# 3. Animar aparición del personaje
	var tween = character.create_tween()
	tween.set_parallel(true)
	
	# Fade in
	if character.animated_sprite:
		tween.tween_property(character.animated_sprite, "modulate:a", 1.0, config.entry_duration * 0.7)
	
	# Escala desde pequeño
	tween.tween_property(character, "scale", Vector2.ONE, config.entry_duration).from(Vector2(0.3, 0.3)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	
	await tween.finished
	
	# Cleanup portal
	if is_instance_valid(portal_circle):
		var fade_tween = portal_circle.create_tween()
		fade_tween.tween_property(portal_circle, "modulate:a", 0.0, 0.3)
		await fade_tween.finished
		portal_circle.queue_free()

func _create_portal_circle(pos: Vector2, config: SpawnEffectsConfig) -> Node2D:
	var portal = Node2D.new()
	portal.global_position = pos
	
	# Círculo base
	var circle = _create_circle_polygon(config.specific_entry_portal_radius, config.entry_color, 32)
	portal.add_child(circle)
	
	# Círculo interior brillante
	var inner_circle = _create_circle_polygon(config.specific_entry_portal_radius * 0.8, config.entry_secondary_color, 32)
	inner_circle.modulate.a = 0.5
	portal.add_child(inner_circle)
	
	# Animar rotación
	var tween = portal.create_tween()
	tween.set_loops()
	tween.tween_property(portal, "rotation", TAU, 1.0 / config.specific_entry_portal_spin_speed)
	
	return portal

func _spawn_spiral_particles(pos: Vector2, config: SpawnEffectsConfig) -> void:
	for i in config.advanced_particle_count:
		await get_tree().create_timer(config.entry_duration / config.advanced_particle_count).timeout
		
		var angle = (i / float(config.advanced_particle_count)) * TAU * 3
		var radius = 10 + (i / float(config.advanced_particle_count)) * 50
		
		var particle_pos = pos + Vector2(cos(angle), sin(angle)) * radius
		_create_rising_particle(particle_pos, pos + Vector2(0, -100), config.entry_color, config.entry_duration * 0.5)

# ==================== ☄️ CAÍDA METEÓRICA ====================

func _effect_caida_meteorica(character: Character, config: SpawnEffectsConfig) -> void:
	var final_pos = character.global_position
	var start_pos = final_pos + Vector2(0, -config.specific_entry_meteor_fall_height)
	
	# 1. Posicionar arriba
	character.global_position = start_pos
	
	# 2. Crear destello inicial arriba
	_create_flash_effect(start_pos, config.entry_color, 30.0)
	
	# 3. Hacer visible el personaje
	if character.animated_sprite:
		character.animated_sprite.modulate.a = 1.0
	
	# 4. Crear estela durante la caída
	var trail = _create_meteor_trail(character, config)
	
	# 5. Animar caída
	var fall_duration = config.specific_entry_meteor_fall_height / config.specific_entry_meteor_fall_speed
	var tween = character.create_tween()
	tween.tween_property(character, "global_position", final_pos, fall_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	
	await tween.finished
	
	# 6. Impacto
	if is_instance_valid(trail):
		trail.queue_free()
	
	_create_impact_effect(final_pos, config)
	
	# Screen shake
	if config.advanced_screen_shake_on_land and screen_shaker:
		screen_shaker.shake(config.advanced_shake_intensity, 0.3)

func _create_meteor_trail(character: Character, config: SpawnEffectsConfig) -> Node2D:
	var trail = Node2D.new()
	character.add_child(trail)
	
	# Timer para spawneo de partículas de estela
	var timer = Timer.new()
	timer.wait_time = 0.05
	timer.timeout.connect(func():
		if is_instance_valid(character):
			_create_trail_particle(character.global_position, config.entry_color)
	)
	trail.add_child(timer)
	timer.start()
	
	return trail

func _create_impact_effect(pos: Vector2, config: SpawnEffectsConfig) -> void:
	# Flash de impacto
	_create_flash_effect(pos, config.entry_secondary_color, 50.0)
	
	# Onda expansiva
	_create_shockwave(pos, config)
	var particle_half = config.advanced_particle_count / 2.0
	# Partículas que rebotan
	for i in range(int(particle_half)):
		var angle = (i / particle_half) * TAU
		var velocity = Vector2(cos(angle), sin(angle)) * config.advanced_particle_speed
		_create_bouncing_particle(pos, velocity, config.entry_color)

func _create_shockwave(pos: Vector2, config: SpawnEffectsConfig) -> void:
	var shockwave = Node2D.new()
	shockwave.global_position = pos
	get_tree().root.add_child(shockwave)
	
	var circle = _create_circle_polygon(10, config.entry_secondary_color, 32)
	circle.modulate.a = 0.7
	shockwave.add_child(circle)
	
	var tween = shockwave.create_tween()
	tween.set_parallel(true)
	tween.tween_property(circle, "scale", Vector2(5, 5), 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "modulate:a", 0.0, 0.5)
	
	await tween.finished
	shockwave.queue_free()

# ==================== 🖥️ MATERIALIZACIÓN DIGITAL ====================

func _effect_materializacion_digital(character: Character, config: SpawnEffectsConfig) -> void:
	var spawn_pos = character.global_position
	
	# 1. Obtener tamaño del sprite
	var sprite_size = Vector2(32, 32)
	if character.animated_sprite and character.animated_sprite.sprite_frames:
		var frames = character.animated_sprite.sprite_frames
		if frames.has_animation("Idle"):
			var texture = frames.get_frame_texture("Idle", 0)
			if texture:
				sprite_size = texture.get_size()
	
	# 2. Crear píxeles/cubos
	var pixels: Array[Node2D] = []
	var grid_size = config.specific_entry_digital_pixel_size
	# ✅ CORREGIDO: Usar división flotante para evitar pérdida de precisión
	var cols = int(sprite_size.x / float(grid_size))
	var rows = int(sprite_size.y / float(grid_size))
	
	for x in cols:
		for y in rows:
			var pixel = _create_pixel_cube(
				spawn_pos + Vector2(x * grid_size - sprite_size.x/2, y * grid_size - sprite_size.y/2),
				grid_size,
				config.entry_color
			)
			get_tree().root.add_child(pixel)
			pixels.append(pixel)
	
	# 3. Efecto glitch inicial
	await _play_glitch_effect(character, config.specific_entry_digital_glitch_duration)
	
	# 4. Ensamblar píxeles con delays aleatorios
	for pixel in pixels:
		if is_instance_valid(pixel):
			_animate_pixel_assembly(pixel, spawn_pos, config.entry_duration * randf_range(0.5, 1.0))
		await get_tree().create_timer(config.entry_duration / pixels.size() * 0.5).timeout
	
	# 5. Fade in del personaje
	if character.animated_sprite:
		var tween = character.create_tween()
		tween.tween_property(character.animated_sprite, "modulate:a", 1.0, config.entry_duration * 0.3)
		await tween.finished
	
	# 6. Cleanup píxeles
	await get_tree().create_timer(0.5).timeout
	for pixel in pixels:
		if is_instance_valid(pixel):
			pixel.queue_free()

func _create_pixel_cube(pos: Vector2, size: float, color: Color) -> Node2D:
	var pixel = Node2D.new()
	pixel.global_position = pos
	
	var rect = ColorRect.new()
	rect.size = Vector2(size, size)
	rect.position = Vector2(-size/2, -size/2)
	rect.color = color
	pixel.add_child(rect)
	
	# Posición inicial dispersa
	pixel.global_position += Vector2(randf_range(-100, 100), randf_range(-100, 100))
	pixel.modulate.a = 0.0
	
	return pixel

func _animate_pixel_assembly(pixel: Node2D, target: Vector2, duration: float) -> void:
	var tween = pixel.create_tween()
	tween.set_parallel(true)
	tween.tween_property(pixel, "global_position", target, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(pixel, "modulate:a", 1.0, duration * 0.5)

func _play_glitch_effect(character: Character, duration: float) -> void:
	if not character.animated_sprite:
		return
	
	var original_offset = character.animated_sprite.offset
	var timer = Timer.new()
	timer.wait_time = 0.05
	timer.timeout.connect(func():
		if is_instance_valid(character.animated_sprite):
			character.animated_sprite.offset = original_offset + Vector2(randf_range(-3, 3), randf_range(-3, 3))
	)
	character.add_child(timer)
	timer.start()
	
	await get_tree().create_timer(duration).timeout
	
	if is_instance_valid(timer):
		timer.queue_free()
	if is_instance_valid(character.animated_sprite):
		character.animated_sprite.offset = original_offset

# ==================== ✨ INVOCACIÓN ÉPICA ====================

func _effect_invocacion_epica(character: Character, config: SpawnEffectsConfig) -> void:
	var spawn_pos = character.global_position
	
	# 1. Crear círculo mágico en el suelo
	var magic_circle = _create_magic_circle(spawn_pos, config)
	get_tree().root.add_child(magic_circle)
	
	# 2. Crear haz de luz vertical
	var light_beam = _create_light_beam(spawn_pos, config)
	get_tree().root.add_child(light_beam)
	
	# 3. Crear runas flotantes
	var runes = _create_floating_runes(spawn_pos, config)
	for rune in runes:
		get_tree().root.add_child(rune)
	
	# 4. Animar aparición del personaje
	var tween = character.create_tween()
	tween.set_parallel(true)
	
	# Fade in + escala
	if character.animated_sprite:
		tween.tween_property(character.animated_sprite, "modulate:a", 1.0, config.entry_duration * 0.8).set_delay(config.entry_duration * 0.2)
	
	tween.tween_property(character, "scale", Vector2.ONE, config.entry_duration * 0.8).from(Vector2(0.5, 0.5)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(config.entry_duration * 0.2)
	
	await tween.finished
	
	# 5. Cleanup
	var cleanup_tween = get_tree().create_tween()
	cleanup_tween.set_parallel(true)
	
	if is_instance_valid(magic_circle):
		cleanup_tween.tween_property(magic_circle, "modulate:a", 0.0, 0.5)
	if is_instance_valid(light_beam):
		cleanup_tween.tween_property(light_beam, "modulate:a", 0.0, 0.5)
	for rune in runes:
		if is_instance_valid(rune):
			cleanup_tween.tween_property(rune, "modulate:a", 0.0, 0.5)
	
	await cleanup_tween.finished
	
	if is_instance_valid(magic_circle):
		magic_circle.queue_free()
	if is_instance_valid(light_beam):
		light_beam.queue_free()
	for rune in runes:
		if is_instance_valid(rune):
			rune.queue_free()

func _create_magic_circle(pos: Vector2, config: SpawnEffectsConfig) -> Node2D:
	var circle_node = Node2D.new()
	circle_node.global_position = pos
	
	# Círculo exterior
	var outer = _create_circle_polygon(config.specific_entry_epic_circle_radius, config.entry_color, 48)
	outer.modulate.a = 0.7
	circle_node.add_child(outer)
	
	# Círculo interior
	var inner = _create_circle_polygon(config.specific_entry_epic_circle_radius * 0.7, config.entry_secondary_color, 36)
	inner.modulate.a = 0.5
	circle_node.add_child(inner)
	
	# Símbolos (líneas decorativas)
	for i in 6:
		var angle = (i / 6.0) * TAU
		var line = Line2D.new()
		line.add_point(Vector2.ZERO)
		line.add_point(Vector2(cos(angle), sin(angle)) * config.specific_entry_epic_circle_radius * 0.9)
		line.default_color = config.entry_color
		line.width = 2
		circle_node.add_child(line)
	
	# Rotar
	var tween = circle_node.create_tween()
	tween.set_loops()
	tween.tween_property(circle_node, "rotation", TAU, 3.0)
	
	return circle_node

func _create_light_beam(pos: Vector2, config: SpawnEffectsConfig) -> Node2D:
	var beam = Node2D.new()
	beam.global_position = pos
	
	var rect = ColorRect.new()
	rect.size = Vector2(40, 300)
	rect.position = Vector2(-20, -300)
	rect.color = config.entry_secondary_color
	rect.color.a = 0.4
	beam.add_child(rect)
	
	# Animar expansión
	var tween = beam.create_tween()
	tween.tween_property(rect, "size:x", 60.0, config.entry_duration).set_ease(Tween.EASE_IN_OUT)
	
	return beam

func _create_floating_runes(pos: Vector2, config: SpawnEffectsConfig) -> Array[Node2D]:
	var runes: Array[Node2D] = []
	
	for i in config.specific_entry_epic_rune_count:
		var angle = (i / float(config.specific_entry_epic_rune_count)) * TAU
		var radius = config.specific_entry_epic_circle_radius * 0.6
		
		var rune = Node2D.new()
		rune.global_position = pos + Vector2(cos(angle), sin(angle)) * radius
		
		# Símbolo de runa (rectángulo brillante)
		var symbol = ColorRect.new()
		symbol.size = Vector2(8, 8)
		symbol.position = Vector2(-4, -4)
		symbol.color = config.entry_color
		rune.add_child(symbol)
		
		runes.append(rune)
		
		# Animar rotación y float
		var tween = rune.create_tween()
		tween.set_loops()
		tween.set_parallel(true)
		tween.tween_property(rune, "rotation", TAU, 2.0)
		tween.tween_property(rune, "position:y", rune.position.y - 10, 1.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	
	return runes

# ==================== 🌟 SIMPLE FADE IN ====================

func _effect_simple_fade_in(character: Character, config: SpawnEffectsConfig) -> void:
	if not character.animated_sprite:
		return
	
	var tween = character.create_tween()
	tween.set_parallel(true)
	tween.tween_property(character.animated_sprite, "modulate:a", 1.0, config.entry_duration)
	tween.tween_property(character, "scale", Vector2.ONE, config.entry_duration).from(Vector2(0.8, 0.8))
	await tween.finished

# ==================== 🛡️ EFECTOS DE INMUNIDAD ====================

func _apply_immunity_shield(character: Character, config: SpawnEffectsConfig) -> void:
	# Marcar como invulnerable
	character.set_meta("is_invulnerable", true)
	immunity_started.emit(character)
	
	print("🛡️ Immunity shield activated for: ", character.name, " (", config.immunity_duration, "s)")
	
	# Crear efecto visual del escudo
	var shield_node: Node2D = null
	
	match config.shield_effect:
		SpawnEffectsConfig.ShieldEffect.NONE:
			pass  # Sin efecto visual
		
		SpawnEffectsConfig.ShieldEffect.ESCUDO_HEXAGONAL:
			shield_node = _create_hexagonal_shield(character, config)
		
		SpawnEffectsConfig.ShieldEffect.AURA_BRILLANTE:
			shield_node = _create_aura_shield(character, config)
		
		SpawnEffectsConfig.ShieldEffect.ESCUDO_FANTASMA:
			shield_node = _create_ghost_shield(character, config)
		
		SpawnEffectsConfig.ShieldEffect.CAMPO_ENERGIA:
			shield_node = _create_energy_field_shield(character, config)
	
	# Esperar duración de inmunidad
	await get_tree().create_timer(config.immunity_duration).timeout
	
	# Remover inmunidad
	if is_instance_valid(character):
		character.set_meta("is_invulnerable", false)
		immunity_ended.emit(character)
		print("🛡️ Immunity ended for: ", character.name)
	
	# Fade out del escudo
	if is_instance_valid(shield_node):
		var fade_tween = shield_node.create_tween()
		fade_tween.tween_property(shield_node, "modulate:a", 0.0, 0.5)
		await fade_tween.finished
		shield_node.queue_free()

# ==================== 🔷 ESCUDO HEXAGONAL ====================

func _create_hexagonal_shield(character: Character, config: SpawnEffectsConfig) -> Node2D:
	var shield = Node2D.new()
	shield.name = "HexagonalShield"
	character.add_child(shield)
	
	# Crear hexágonos formando una esfera
	for i in config.specific_shield_hex_count:
		var hex = _create_hexagon(config.shield_radius * 0.15, config.shield_color)
		shield.add_child(hex)
		
		# Posicionar en círculo
		var angle = (i / float(config.specific_shield_hex_count)) * TAU
		var radius = config.shield_radius
		hex.position = Vector2(cos(angle), sin(angle)) * radius
	
	# Animar pulso
	_animate_shield_pulse(shield, config)
	
	# Rotar suavemente
	var tween = shield.create_tween()
	tween.set_loops()
	tween.tween_property(shield, "rotation", TAU, 4.0)
	
	return shield

func _create_hexagon(size: float, color: Color) -> Polygon2D:
	var hex = Polygon2D.new()
	var points = PackedVector2Array()
	
	for i in 6:
		var angle = (i / 6.0) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * size)
	
	hex.polygon = points
	hex.color = color
	
	return hex

# ==================== ✨ AURA BRILLANTE ====================

func _create_aura_shield(character: Character, config: SpawnEffectsConfig) -> Node2D:
	var shield = Node2D.new()
	shield.name = "AuraShield"
	character.add_child(shield)
	
	# Círculo principal pulsante
	var main_circle = _create_circle_polygon(config.shield_radius, config.shield_color, 32)
	main_circle.modulate.a = 0.4
	shield.add_child(main_circle)
	
	# Anillo exterior
	var outer_ring = _create_ring_polygon(config.shield_radius, config.shield_radius + 5, config.shield_color, 32)
	outer_ring.modulate.a = 0.6
	shield.add_child(outer_ring)
	
	# Animar pulso
	_animate_shield_pulse(shield, config)
	
	# Spawneo continuo de partículas flotantes
	_spawn_aura_particles(shield, config)
	
	return shield

func _spawn_aura_particles(shield: Node2D, config: SpawnEffectsConfig) -> void:
	var timer = Timer.new()
	timer.wait_time = 0.1
	timer.timeout.connect(func():
		if is_instance_valid(shield):
			var angle = randf() * TAU
			var radius = config.shield_radius * randf_range(0.7, 1.0)
			var pos = Vector2(cos(angle), sin(angle)) * radius
			_create_floating_particle(shield.global_position + pos, config.shield_color)
	)
	shield.add_child(timer)
	timer.start()

# ==================== 👻 ESCUDO FANTASMA ====================

func _create_ghost_shield(character: Character, config: SpawnEffectsConfig) -> Node2D:
	var shield = Node2D.new()
	shield.name = "GhostShield"
	character.add_child(shield)
	
	# Sistema de afterimages continuo
	var timer = Timer.new()
	timer.wait_time = 0.15
	timer.timeout.connect(func():
		if is_instance_valid(character) and character.animated_sprite:
			_create_ghost_afterimage(character, config)
	)
	shield.add_child(timer)
	timer.start()
	
	# Borde brillante sutil
	var outline = _create_circle_polygon(config.shield_radius, config.shield_color, 32)
	outline.modulate.a = 0.3
	shield.add_child(outline)
	
	_animate_shield_pulse(outline, config)
	
	return shield

func _create_ghost_afterimage(character: Character, config: SpawnEffectsConfig) -> void:
	if not character.animated_sprite:
		return
	
	var ghost = Sprite2D.new()
	
	# Clonar sprite actual
	var sprite_frames = character.animated_sprite.sprite_frames
	if not sprite_frames or not sprite_frames.has_animation(character.animated_sprite.animation):
		return
	
	var texture = sprite_frames.get_frame_texture(character.animated_sprite.animation, character.animated_sprite.frame)
	if not texture:
		return
	
	ghost.texture = texture
	ghost.global_position = character.global_position
	ghost.rotation = character.rotation
	ghost.scale = character.scale
	ghost.flip_h = character.animated_sprite.flip_h
	ghost.modulate = config.shield_color
	ghost.modulate.a = 0.4
	
	character.get_tree().root.add_child(ghost)
	
	# Fade out
	var tween = ghost.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.5)
	tween.tween_property(ghost, "scale", ghost.scale * 1.2, 0.5)
	
	await tween.finished
	ghost.queue_free()

# ==================== ⚡ CAMPO DE ENERGÍA ====================

func _create_energy_field_shield(character: Character, config: SpawnEffectsConfig) -> Node2D:
	var shield = Node2D.new()
	shield.name = "EnergyFieldShield"
	character.add_child(shield)
	
	# Anillo en el suelo
	var ground_ring = _create_ring_polygon(config.shield_radius * 0.8, config.shield_radius, config.shield_color, 32)
	ground_ring.modulate.a = 0.5
	shield.add_child(ground_ring)
	
	# Animar anillo subiendo y bajando
	var ring_tween = ground_ring.create_tween()
	ring_tween.set_loops()
	ring_tween.set_parallel(false)
	ring_tween.tween_property(ground_ring, "position:y", -config.specific_shield_field_ring_height, 1.5).set_ease(Tween.EASE_IN_OUT)
	ring_tween.tween_property(ground_ring, "position:y", 0, 1.5).set_ease(Tween.EASE_IN_OUT)
	
	# Barras verticales de energía
	for i in 8:
		var angle = (i / 8.0) * TAU
		var bar = _create_energy_bar(config)
		bar.position = Vector2(cos(angle), sin(angle)) * config.shield_radius * 0.9
		shield.add_child(bar)
	
	# Chispas ocasionales
	_spawn_energy_sparks(shield, config)
	
	return shield

func _create_energy_bar(config: SpawnEffectsConfig) -> ColorRect:
	var bar = ColorRect.new()
	bar.size = Vector2(3, config.specific_shield_field_ring_height)
	bar.position = Vector2(-1.5, -config.specific_shield_field_ring_height)
	bar.color = config.shield_color
	
	# Pulso de opacidad
	var tween = bar.create_tween()
	tween.set_loops()
	tween.tween_property(bar, "modulate:a", 0.3, 0.5).from(0.7)
	tween.tween_property(bar, "modulate:a", 0.7, 0.5)
	
	return bar

func _spawn_energy_sparks(shield: Node2D, config: SpawnEffectsConfig) -> void:
	var timer = Timer.new()
	timer.wait_time = 0.3
	timer.timeout.connect(func():
		if is_instance_valid(shield):
			var angle = randf() * TAU
			var pos = Vector2(cos(angle), sin(angle)) * config.shield_radius
			_create_spark_particle(shield.global_position + pos, config.shield_color)
	)
	shield.add_child(timer)
	timer.start()

# ==================== 🎨 HELPERS DE ANIMACIÓN ====================

func _animate_shield_pulse(node: Node2D, config: SpawnEffectsConfig) -> void:
	var tween = node.create_tween()
	tween.set_loops()
	var pulse_scale = 1.0 + (config.shield_pulse_intensity * 0.1)
	var pulse_duration = 1.0 / config.shield_pulse_speed
	
	tween.tween_property(node, "scale", Vector2(pulse_scale, pulse_scale), pulse_duration / 2).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, "scale", Vector2.ONE, pulse_duration / 2).set_ease(Tween.EASE_IN_OUT)

# ==================== 🎨 HELPERS DE GEOMETRÍA ====================

func _create_circle_polygon(radius: float, color: Color, segments: int = 32) -> Polygon2D:
	var circle = Polygon2D.new()
	var points = PackedVector2Array()
	
	for i in segments:
		var angle = (i / float(segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	circle.polygon = points
	circle.color = color
	
	return circle

func _create_ring_polygon(inner_radius: float, outer_radius: float, color: Color, segments: int = 32) -> Node2D:
	var ring = Node2D.new()
	
	# Anillo exterior
	var outer = _create_circle_polygon(outer_radius, color, segments)
	ring.add_child(outer)
	
	# Anillo interior (negro para "cortar")
	var inner = _create_circle_polygon(inner_radius, Color.BLACK, segments)
	inner.modulate = Color(1, 1, 1, 0)  # Transparente
	ring.add_child(inner)
	
	return ring

# ==================== 🎨 HELPERS DE PARTÍCULAS ====================

func _create_rising_particle(start_pos: Vector2, end_pos: Vector2, color: Color, duration: float) -> void:
	var particle = Node2D.new()
	particle.global_position = start_pos
	get_tree().root.add_child(particle)
	
	var circle = _create_circle_polygon(3, color, 8)
	particle.add_child(circle)
	
	var tween = particle.create_tween()
	tween.set_parallel(true)
	tween.tween_property(particle, "global_position", end_pos, duration).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "modulate:a", 0.0, duration * 0.5).set_delay(duration * 0.5)
	tween.tween_property(circle, "scale", Vector2(0.5, 0.5), duration)
	
	await tween.finished
	particle.queue_free()

func _create_trail_particle(pos: Vector2, color: Color) -> void:
	var particle = Node2D.new()
	particle.global_position = pos
	get_tree().root.add_child(particle)
	
	var circle = _create_circle_polygon(5, color, 8)
	particle.add_child(circle)
	
	var tween = particle.create_tween()
	tween.set_parallel(true)
	tween.tween_property(circle, "modulate:a", 0.0, 0.5)
	tween.tween_property(circle, "scale", Vector2(0.3, 0.3), 0.5)
	
	await tween.finished
	particle.queue_free()

func _create_bouncing_particle(pos: Vector2, velocity: Vector2, color: Color) -> void:
	var particle = Node2D.new()
	particle.global_position = pos
	get_tree().root.add_child(particle)
	
	var circle = _create_circle_polygon(4, color, 8)
	particle.add_child(circle)
	
	var end_pos = pos + velocity.normalized() * randf_range(50, 100)
	
	var tween = particle.create_tween()
	tween.set_parallel(true)
	tween.tween_property(particle, "global_position", end_pos, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
	tween.tween_property(circle, "modulate:a", 0.0, 0.5)
	tween.tween_property(circle, "scale", Vector2(0.2, 0.2), 0.5)
	
	await tween.finished
	particle.queue_free()

func _create_floating_particle(pos: Vector2, color: Color) -> void:
	var particle = Node2D.new()
	particle.global_position = pos
	get_tree().root.add_child(particle)
	
	var circle = _create_circle_polygon(3, color, 8)
	particle.add_child(circle)
	
	var end_pos = pos + Vector2(randf_range(-20, 20), randf_range(-40, -20))
	
	var tween = particle.create_tween()
	tween.set_parallel(true)
	tween.tween_property(particle, "global_position", end_pos, 1.0).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "modulate:a", 0.0, 1.0)
	
	await tween.finished
	particle.queue_free()

func _create_spark_particle(pos: Vector2, color: Color) -> void:
	var particle = Node2D.new()
	particle.global_position = pos
	get_tree().root.add_child(particle)
	
	# Chispa (línea pequeña)
	var line = Line2D.new()
	line.add_point(Vector2.ZERO)
	line.add_point(Vector2(randf_range(-5, 5), randf_range(-5, 5)))
	line.default_color = color
	line.width = 2
	particle.add_child(line)
	
	var tween = particle.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.3)
	
	await tween.finished
	particle.queue_free()

func _create_flash_effect(pos: Vector2, color: Color, size: float) -> void:
	var flash = Node2D.new()
	flash.global_position = pos
	get_tree().root.add_child(flash)
	
	var circle = _create_circle_polygon(size, color, 32)
	flash.add_child(circle)
	
	var tween = flash.create_tween()
	tween.set_parallel(true)
	tween.tween_property(circle, "scale", Vector2(2, 2), 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "modulate:a", 0.0, 0.3)
	
	await tween.finished
	flash.queue_free()
