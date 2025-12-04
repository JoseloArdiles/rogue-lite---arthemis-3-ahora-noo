extends StaticBody2D
class_name DestructibleObject

## Sistema para objetos destructibles (mesas, sillas, puertas, etc.)
## ✨ ACTUALIZADO: Colisiones correctas para office roguelike

# ==================== CONFIGURACIÓN ====================

@export_group("Destructible Settings")
@export var object_type: String = "mesa"
@export var max_health: int = 100
@export var destroys_on_hit: bool = false

## ✨ NUEVO: Configuración avanzada de colisiones
@export_subgroup("Collision Behavior")
## Bloquea movimiento de jugadores y enemigos
@export var blocks_movement: bool = true

## Bloquea proyectiles (si false, se puede disparar por encima)
@export var blocks_projectiles: bool = false

## Puede ser destruido por proyectiles de jugador
@export var destroyed_by_player_projectiles: bool = true

## Puede ser destruido por proyectiles de enemigos (ej: boss)
@export var destroyed_by_enemy_projectiles: bool = true

@export_subgroup("Navigation")
## Bloquear navegación de enemigos AI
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
	
	# ✨ NUEVO: Setup de colisiones avanzado
	_setup_advanced_collisions()
	
	add_to_group("destructible_objects")
	if block_navigation:
		add_to_group("obstacles")
	
	print("🪑 DestructibleObject created: ", object_type, " at ", global_position)
	_print_collision_config()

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
		sprite.modulate = base_color
		add_child(sprite)
	else:
		# Placeholder: ColorRect visual
		var placeholder = ColorRect.new()
		placeholder.size = size
		placeholder.color = base_color
		placeholder.position = -size / 2
		add_child(placeholder)
	
	# Crear collision shape
	var shape = CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect_shape = RectangleShape2D.new()
	rect_shape.size = size
	shape.shape = rect_shape
	add_child(shape)

# ==================== ✨ SISTEMA DE COLISIONES AVANZADO ====================

func _setup_advanced_collisions() -> void:
	"""
	Sistema de 3 capas de colisión:
	1. WORLD layer: Bloquea movimiento (jugadores + enemigos)
	2. PROJECTILES mask: Define qué proyectiles pueden chocar
	3. Comportamiento diferenciado según tipo de objeto
	"""
	
	# LAYER: Siempre en WORLD (layer 1)
	collision_layer = constants.LAYERS.WORLD
	
	# MASK: Configurar según comportamiento deseado
	collision_mask = 0  # Empezar sin colisiones
	
	if blocks_movement:
		# Colisiona con jugadores y enemigos
		collision_mask |= constants.LAYERS.PLAYERS
		collision_mask |= constants.LAYERS.ENEMIES
	
	if blocks_projectiles:
		# Colisiona con proyectiles (los detiene)
		collision_mask |= constants.LAYERS.PROJECTILES
	
	# Configurar áreas de detección para proyectiles si es destructible
	if destroyed_by_player_projectiles or destroyed_by_enemy_projectiles:
		_setup_projectile_detection()

func _setup_projectile_detection() -> void:
	"""
	Crear un Area2D separado para detectar proyectiles sin bloquearlos físicamente
	Esto permite que los proyectiles "pasen por encima" pero aún detecten colisión
	"""
	
	# Verificar si ya existe
	if get_node_or_null("ProjectileDetector"):
		return
	
	var detector = Area2D.new()
	detector.name = "ProjectileDetector"
	add_child(detector)
	
	# Copiar la collision shape
	var shape = CollisionShape2D.new()
	shape.name = "DetectorShape"
	var rect_shape = RectangleShape2D.new()
	rect_shape.size = size
	shape.shape = rect_shape
	detector.add_child(shape)
	
	# Configurar layers del detector
	detector.collision_layer = 0  # No está en ninguna layer
	detector.collision_mask = constants.LAYERS.PROJECTILES  # Detecta proyectiles
	
	# Conectar señales
	detector.body_entered.connect(_on_projectile_detected)
	detector.area_entered.connect(_on_projectile_area_detected)
	
	print("  └─ Projectile detector created for ", object_type)

func _on_projectile_detected(body: Node2D) -> void:
	"""Detectar proyectiles que entran (CharacterBody2D)"""
	if not body.is_in_group("projectiles"):
		return
	
	_handle_projectile_hit(body)

func _on_projectile_area_detected(area: Area2D) -> void:
	"""Detectar proyectiles que entran (Area2D)"""
	if not area.is_in_group("projectiles"):
		return
	
	_handle_projectile_hit(area)

func _handle_projectile_hit(projectile: Node) -> void:
	"""Manejar impacto de proyectil"""
	
	# Determinar si es proyectil de jugador o enemigo
	var is_player_projectile = projectile.is_in_group("player_projectile")
	var is_enemy_projectile = projectile.is_in_group("enemy_projectile")
	
	# Verificar si debemos recibir daño de este tipo de proyectil
	var should_damage = false
	
	if is_player_projectile and destroyed_by_player_projectiles:
		should_damage = true
	elif is_enemy_projectile and destroyed_by_enemy_projectiles:
		should_damage = true
	
	if should_damage:
		# Obtener daño del proyectil
		var damage = 1
		if projectile.has_method("get_damage"):
			damage = projectile.get_damage()
		elif "damage" in projectile:
			damage = projectile.damage
		
		take_damage(damage, projectile)
		
		print("  └─ ", object_type, " hit by projectile (", damage, " damage)")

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

# ==================== GETTERS ====================

func get_health_percent() -> float:
	return float(current_health) / float(max_health) if max_health > 0 else 0.0

func is_at_full_health() -> bool:
	return current_health == max_health

func get_destroyer_name() -> String:
	if hit_by.is_empty() or hit_by[-1] == null:
		return "Unknown"
	return str(hit_by[-1].name)


func can_block_movement() -> bool:
	return blocks_movement and not is_destroyed

func can_block_projectiles() -> bool:
	return blocks_projectiles and not is_destroyed

# ==================== DEBUG ====================

func _print_collision_config() -> void:
	print("  Collision Config:")
	print("    └─ Blocks Movement: ", blocks_movement)
	print("    └─ Blocks Projectiles: ", blocks_projectiles)
	print("    └─ Layer: ", collision_layer, " (", _layer_to_binary(collision_layer), ")")
	print("    └─ Mask: ", collision_mask, " (", _layer_to_binary(collision_mask), ")")

func _layer_to_binary(value: int) -> String:
	var binary = ""
	for i in range(8):
		binary = str(value & 1) + binary
		value >>= 1
	return "0b" + binary

func print_info() -> void:
	print("╔════════════════════════════════════════════╗")
	print("║  🪑 DestructibleObject Info               ║")
	print("╚════════════════════════════════════════════╝")
	print("  Type: ", object_type)
	print("  Health: ", current_health, "/", max_health)
	print("  Position: ", global_position)
	print("  Destroyed: ", is_destroyed)
	print("  Blocks Movement: ", blocks_movement)
	print("  Blocks Projectiles: ", blocks_projectiles)
	print("  Block Navigation: ", block_navigation)
	print("════════════════════════════════════════════")

# ==================== ✨ FACTORY METHODS ====================

## Crear mesa destructible (escritorio)
static func create_desk(pos: Vector2, rotation_deg: float = 0.0) -> DestructibleObject:
	var desk = DestructibleObject.new()
	desk.object_type = "desk"
	desk.max_health = 150
	desk.global_position = pos
	desk.rotation = deg_to_rad(rotation_deg)
	desk.size = Vector2(48, 32)  # Escritorio rectangular
	
	# Configuración de colisión
	desk.blocks_movement = true
	desk.blocks_projectiles = false  # Puedes disparar por encima
	desk.destroyed_by_player_projectiles = false
	desk.destroyed_by_enemy_projectiles = true  # Boss puede destruirlo
	
	desk.base_color = Color(0.6, 0.4, 0.2)  # Marrón madera
	desk.particle_color = Color(0.7, 0.5, 0.3)
	
	return desk

## Crear silla destructible
static func create_chair(pos: Vector2, rotation_deg: float = 0.0) -> DestructibleObject:
	var chair = DestructibleObject.new()
	chair.object_type = "chair"
	chair.max_health = 50
	chair.global_position = pos
	chair.rotation = deg_to_rad(rotation_deg)
	chair.size = Vector2(20, 20)
	
	# Configuración de colisión
	chair.blocks_movement = true
	chair.blocks_projectiles = false
	chair.destroyed_by_player_projectiles = false
	chair.destroyed_by_enemy_projectiles = true
	
	chair.base_color = Color(0.3, 0.3, 0.3)  # Gris
	chair.particle_color = Color(0.4, 0.4, 0.4)
	
	return chair

## Crear puerta destructible
static func create_door(pos: Vector2, is_horizontal: bool = true) -> DestructibleObject:
	var door = DestructibleObject.new()
	door.object_type = "door"
	door.max_health = 100
	door.global_position = pos
	door.size = Vector2(32, 8) if is_horizontal else Vector2(8, 32)
	
	# Configuración de colisión
	door.blocks_movement = true
	door.blocks_projectiles = true  # Puertas bloquean todo
	door.destroyed_by_player_projectiles = true
	door.destroyed_by_enemy_projectiles = true
	
	door.base_color = Color(0.4, 0.25, 0.15)  # Marrón oscuro
	door.particle_color = Color(0.5, 0.35, 0.25)
	
	return door
