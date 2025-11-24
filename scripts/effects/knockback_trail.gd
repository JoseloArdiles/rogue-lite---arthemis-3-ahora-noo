extends Node2D
class_name KnockbackTrail

## Sistema de trail (estela) visual durante knockback
## Crea sprites "fantasma" que siguen al personaje

var character: Character
var sprite_source: Node2D
var trail_sprites: Array[Sprite2D] = []
var is_active: bool = false
var spawn_timer: Timer

# Configuración
var trail_count: int = 5
var trail_opacity: float = 0.4
var trail_lifetime: float = 0.3
var spawn_interval: float = 0.05

func _ready() -> void:
	# Buscar personaje padre
	character = get_parent() as Character
	if not character:
		push_error("KnockbackTrail must be child of Character!")
		queue_free()
		return
	
	# Buscar sprite a clonar
	sprite_source = character.get_node_or_null("AnimatedSprite2D")
	if not sprite_source:
		sprite_source = character.get_node_or_null("Sprite2D")
	
	if not sprite_source:
		push_warning("KnockbackTrail: No sprite found on character")
		return
	
	# Timer para spawneo de sprites fantasma
	spawn_timer = Timer.new()
	spawn_timer.one_shot = false
	spawn_timer.wait_time = spawn_interval
	spawn_timer.timeout.connect(_spawn_ghost_sprite)
	add_child(spawn_timer)

## Activar trail
func start_trail(count: int = 5, opacity: float = 0.4, lifetime: float = 0.3) -> void:
	if not sprite_source:
		return
	
	trail_count = count
	trail_opacity = opacity
	trail_lifetime = lifetime
	
	is_active = true
	spawn_timer.start()

## Detener trail
func stop_trail() -> void:
	is_active = false
	if spawn_timer:
		spawn_timer.stop()

## Crear sprite fantasma
func _spawn_ghost_sprite() -> void:
	if not is_active or not is_instance_valid(character):
		stop_trail()
		return
	
	# Limitar cantidad de sprites activos
	if trail_sprites.size() >= trail_count:
		return
	
	var ghost: Sprite2D
	
	# Clonar según el tipo de sprite
	if sprite_source is AnimatedSprite2D:
		ghost = _create_ghost_from_animated_sprite(sprite_source as AnimatedSprite2D)
	elif sprite_source is Sprite2D:
		ghost = _create_ghost_from_sprite(sprite_source as Sprite2D)
	else:
		return
	
	if not ghost:
		return
	
	# Configurar sprite fantasma
	ghost.global_position = sprite_source.global_position
	ghost.rotation = sprite_source.rotation
	ghost.scale = sprite_source.scale
	ghost.flip_h = sprite_source.flip_h
	ghost.flip_v = sprite_source.flip_v
	ghost.modulate = Color(1, 1, 1, trail_opacity)
	
	# Añadir al mundo (no como hijo del personaje)
	character.get_tree().root.add_child(ghost)
	trail_sprites.append(ghost)
	
	# Animar fade out
	_animate_ghost(ghost)

## Crear ghost desde AnimatedSprite2D
func _create_ghost_from_animated_sprite(anim_sprite: AnimatedSprite2D) -> Sprite2D:
	var ghost = Sprite2D.new()
	
	# Obtener frame actual
	var sprite_frames = anim_sprite.sprite_frames
	if not sprite_frames:
		return null
	
	var animation = anim_sprite.animation
	var frame = anim_sprite.frame
	
	if not sprite_frames.has_animation(animation):
		return null
	
	var texture = sprite_frames.get_frame_texture(animation, frame)
	if not texture:
		return null
	
	ghost.texture = texture
	ghost.offset = anim_sprite.offset
	ghost.centered = anim_sprite.centered
	
	return ghost

## Crear ghost desde Sprite2D
func _create_ghost_from_sprite(sprite: Sprite2D) -> Sprite2D:
	var ghost = Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.offset = sprite.offset
	ghost.centered = sprite.centered
	ghost.region_enabled = sprite.region_enabled
	ghost.region_rect = sprite.region_rect
	return ghost

## Animar desvanecimiento del ghost
func _animate_ghost(ghost: Sprite2D) -> void:
	var tween = ghost.create_tween()
	tween.set_parallel(true)
	
	# Fade out
	tween.tween_property(ghost, "modulate:a", 0.0, trail_lifetime)
	
	# Escala ligeramente más pequeño
	tween.tween_property(ghost, "scale", ghost.scale * 0.8, trail_lifetime).set_ease(Tween.EASE_IN)
	
	# Cleanup
	await tween.finished
	
	if is_instance_valid(ghost):
		trail_sprites.erase(ghost)
		ghost.queue_free()

## Limpiar todos los ghosts
func clear_trail() -> void:
	for ghost in trail_sprites:
		if is_instance_valid(ghost):
			ghost.queue_free()
	trail_sprites.clear()

func _exit_tree() -> void:
	stop_trail()
	clear_trail()
