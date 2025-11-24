extends StaticBody2D  #  CAMBIADO de RigidBody2D a StaticBody2D
class_name DestructibleObject

## Sistema para objetos destructibles (mesas, furniture, etc.)
## Puede ser dañado, destruido, bloquea proyectiles, NO tiene física activa

# ==================== CONFIGURACIÓN ====================

@export_group("Destructible Settings")
@export var object_type: String = "mesa"
@export var max_health: int = 100
@export var destroys_on_hit: bool = false
@export var blocks_projectiles: bool = true

# ✨ NUEVO: Bloquear navegación de enemigos
@export var block_navigation: bool = true

@export_group("Visuals")
@export var base_color: Color = Color(0.7, 0.6, 0.5)
@export var destroyed_color: Color = Color(0.3, 0.3, 0.3)
@export var sprite_texture: Texture2D = null
@export var size: Vector2 = Vector2(32, 32)

@export_group("Effects")
@export var show_destruction_particles: bool = true
@export var particle_count: int = 8
@export var particle_color: Color = Color(0.8, 0.7, 0.6)
@export var play_destruction_sound: bool = false
@export var destruction_sound: AudioStream = null

@export_group("Rewards (Disabled)")
@export var drop_rewards: bool = false
@export var reward_type: String = "health"
@export var reward_amount: int = 10

# ==================== ESTADO ====================

var current_health: int = 0
var is_destroyed: bool = false
var hit_by: Array[Node] = []

# ==================== SEÑALES ====================

signal damaged(amount: int, hit_by: Node)
signal destroyed(destroyer: Node)
signal health_changed(current: int, max: int)

# ==================== LIFECYCLE ====================

func _ready() -> void:
	# Inicializar salud
	current_health = max_health
	
	# Setup visuals
	_setup_visuals()
	
	#  Setup collision según Constants
	Constants.setup_collision(self, "player")  # Usa config de "player" temporalmente
	
	# Pero ajustamos para ser obstáculo
	collision_layer = Constants.LAYERS.WORLD
	collision_mask = Constants.LAYERS.WORLD | Constants.LAYERS.PROJECTILES
	
	add_to_group("destructible_objects")
	add_to_group("obstacles")
	
	print(" DestructibleObject created: ", object_type, " at ", global_position)

func _setup_visuals() -> void:
	# Remover sprite por defecto si existe
	var existing_sprite = get_node_or_null("Sprite2D")
	if existing_sprite:
		existing_sprite.queue_free()
	
	# Crear sprite
	var sprite = Sprite2D.new()
	sprite.name = "Sprite2D"
	
	if sprite_texture:
		sprite.texture = sprite_texture
	else:
		# Placeholder: ColorRect visual
		var placeholder = ColorRect.new()
		placeholder.size = size
		placeholder.color = base_color
		placeholder.position = -size / 2
		add_child(placeholder)
		return
	
	sprite.modulate = base_color
	add_child(sprite)
	
	# Crear collision shape
	var shape = CollisionShape2D.new()
	var rect_shape = RectangleShape2D.new()
	rect_shape.size = size
	shape.shape = rect_shape
	add_child(shape)

# ==================== DAÑO & DESTRUCCIÓN ====================

## Recibir daño
func take_damage(amount: int, hit_by_node: Node = null) -> void:
	if is_destroyed:
		return
	
	current_health -= amount
	hit_by.append(hit_by_node)
	
	print(name, " damaged: ", current_health, "/", max_health)
	
	# Emitir señales
	damaged.emit(amount, hit_by_node)
	health_changed.emit(current_health, max_health)
	
	# Visual feedback
	_on_damage_taken()
	
	# Check destruction
	if current_health <= 0:
		destroy(hit_by_node)

## Destruir el objeto
func destroy(destroyer: Node = null) -> void:
	if is_destroyed:
		return
	
	is_destroyed = true
	
	print("💥 Destroying: ", name)
	
	# Efectos
	if show_destruction_particles:
		_spawn_destruction_particles()
	
	if play_destruction_sound and destruction_sound:
		_play_destruction_sound()
	
	# Drop rewards si configurado
	if drop_rewards:
		_drop_rewards()
	
	# Emitir señal
	destroyed.emit(destroyer)
	
	# Fade y eliminar
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	
	await tween.finished
	queue_free()

# ==================== EFECTOS ====================

func _on_damage_taken() -> void:
	# Flash color
	var sprite = get_node_or_null("Sprite2D")
	var placeholder = get_node_or_null("ColorRect")
	
	var target: CanvasItem = null
	
	if sprite:
		target = sprite
	elif placeholder:
		target = placeholder
	
	if target:
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_IN_OUT)
		
		tween.tween_property(target, "modulate", Color.WHITE, 0.1)
		tween.tween_property(target, "modulate", base_color, 0.1)

func _spawn_destruction_particles() -> void:
	for _i in range(particle_count):
		var particle_angle = randf() * TAU
		var particle_speed = randf_range(50, 150)
		var particle_velocity = Vector2(cos(particle_angle), sin(particle_angle)) * particle_speed
		
		_create_particle(particle_velocity)

func _create_particle(velocity: Vector2) -> void:
	var particle = ColorRect.new()
	particle.size = Vector2(4, 4)
	particle.color = particle_color
	particle.position = global_position - particle.size / 2
	
	get_tree().root.add_child(particle)
	
	var tween = particle.create_tween()
	tween.set_parallel(true)
	
	var lifetime = randf_range(0.3, 0.8)
	tween.tween_property(particle, "position", particle.position + velocity * lifetime, lifetime)
	tween.tween_property(particle, "modulate:a", 0.0, lifetime)
	
	await tween.finished
	particle.queue_free()

func _play_destruction_sound() -> void:
	var audio_player = AudioStreamPlayer.new()
	audio_player.bus = &"Master"
	add_child(audio_player)
	
	audio_player.stream = destruction_sound
	audio_player.play()
	
	await audio_player.finished
	audio_player.queue_free()

# ==================== REWARDS ====================

func _drop_rewards() -> void:
	if not drop_rewards:
		return
	
	# TODO: Implementar sistema de rewards cuando lo necesites
	print("Would drop reward: ", reward_type, " x", reward_amount)

# ==================== PROJECTILE BLOCKING ====================

func can_block_projectile() -> bool:
	return blocks_projectiles and not is_destroyed

# ==================== GETTERS ====================

func get_health_percent() -> float:
	return float(current_health) / float(max_health) if max_health > 0 else 0.0

func is_at_full_health() -> bool:
	return current_health == max_health

func get_destroyer_name() -> String:
	if hit_by.is_empty():
		return "Unknown"
	return hit_by[-1].name if hit_by[-1] else "Unknown"

# ==================== DEBUG ====================

func print_info() -> void:
	print("══════════════════════════════════════")
	print("🪑 DestructibleObject Info")
	print("  Type: ", object_type)
	print("  Health: ", current_health, "/", max_health)
	print("  Position: ", global_position)
	print("  Destroyed: ", is_destroyed)
	print("  Blocks Navigation: ", block_navigation)
	print("══════════════════════════════════════")
