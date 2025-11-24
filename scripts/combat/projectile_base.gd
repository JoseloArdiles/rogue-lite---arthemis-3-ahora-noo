extends Area2D
class_name ProjectileBase

## Clase base abstracta para todos los proyectiles
## Proporciona: movimiento, colisiones, lifetime, y efectos

# ==================== CONFIGURACIÓN ====================

@export_group("Movement")
## Velocidad de movimiento del proyectil en píxeles por segundo
@export var speed: float = 400.0

## Dirección inicial del proyectil (se normaliza automáticamente)
@export var direction: Vector2 = Vector2.RIGHT

## Si el sprite debe rotar para apuntar en la dirección de movimiento
@export var rotate_with_direction: bool = true

@export_group("Lifetime")
## Tiempo de vida del proyectil en segundos antes de destruirse
@export var lifetime: float = 3.0

## Si el proyectil se destruye al impactar con algo
@export var destroy_on_impact: bool = true

@export_group("Combat")
## Daño que inflige el proyectil al impactar
@export var damage: int = 1

## Fuerza del empuje (knockback) aplicado al objetivo
@export var knockback_force: int = 200

@export_group("Targeting")
## Si puede golpear y dañar enemigos
@export var can_hit_enemies: bool = true

## Si puede golpear y dañar personajes jugables
@export var can_hit_characters: bool = false

## Si puede colisionar con paredes y entorno (TileMaps, etc.)
@export var can_hit_environment: bool = true

# ==================== REFERENCIAS ====================

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")

# ==================== ESTADO ====================

var shooter: Node2D = null  # Quien disparó el proyectil
var is_active: bool = true
var traveled_distance: float = 0.0

# Lifetime timer
var lifetime_timer: float = 0.0

# ==================== SEÑALES ====================

signal hit_target(target: Node2D)
signal projectile_destroyed()

# ==================== SETUP ====================

func _ready() -> void:
	# Conectar señales de colisión
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Rotar según dirección
	if rotate_with_direction:
		rotation = direction.angle()
	
	# Setup adicional de subclases
	_on_projectile_ready()
	
	print("Projectile spawned: ", get_class(), " Speed: ", speed, " Damage: ", damage)

## Método virtual para subclases
func _on_projectile_ready() -> void:
	pass

# ==================== MOVIMIENTO ====================

func _physics_process(delta: float) -> void:
	if not is_active:
		return
	
	# Actualizar lifetime
	lifetime_timer += delta
	if lifetime_timer >= lifetime:
		_destroy()
		return
	
	# Mover proyectil
	var movement = direction * speed * delta
	position += movement
	traveled_distance += movement.length()
	
	# Permitir lógica adicional
	_physics_update(delta)

## Método virtual para física personalizada
func _physics_update(_delta: float) -> void:
	pass

# ==================== COLISIONES ====================

func _on_body_entered(body: Node2D) -> void:
	if not is_active:
		return
	
	# Ignorar al shooter
	if body == shooter:
		return
	
	# Verificar qué tipo de objeto golpeamos
	var hit_something = false
	
	# ¿Golpeamos un enemigo?
	if can_hit_enemies and body is Enemy:
		_hit_enemy(body)
		hit_something = true
	
	# ¿Golpeamos un personaje jugable?
	if can_hit_characters and body is PlayerCharacter:
		_hit_character(body)
		hit_something = true
	
	# ¿Golpeamos el entorno? (paredes, tilemaps)
	if can_hit_environment and (body is TileMapLayer or (body is CollisionObject2D and not body is Character)):
		_hit_environment(body)
		hit_something = true
	
	# Destruir si golpeamos algo
	if hit_something and destroy_on_impact:
		_destroy()

func _on_area_entered(area: Area2D) -> void:
	# Override en subclases si necesitas interactuar con áreas
	_on_area_collision(area)

## Método virtual para colisiones con áreas
func _on_area_collision(_area: Area2D) -> void:
	pass

# ==================== IMPACTOS ====================

## Golpear enemigo
func _hit_enemy(enemy: Enemy) -> void:
	if enemy.has_method("take_damage"):
		enemy.take_damage(damage, direction, knockback_force)
		hit_target.emit(enemy)
		_on_hit_success(enemy)
		print("Projectile hit enemy: ", enemy.name)

## Golpear personaje
func _hit_character(character: PlayerCharacter) -> void:
	if character.has_method("take_damage"):
		character.take_damage(damage, direction, knockback_force)
		hit_target.emit(character)
		_on_hit_success(character)
		print("Projectile hit character: ", character.name)

## Golpear entorno
func _hit_environment(body: Node2D) -> void:
	_on_environment_impact(body)
	print("Projectile hit environment: ", body.name)

## Métodos virtuales para personalizar impactos
func _on_hit_success(_target: Node2D) -> void:
	# Override para efectos especiales al golpear
	pass

func _on_environment_impact(_body: Node2D) -> void:
	# Override para efectos al golpear paredes
	pass

# ==================== DESTRUCCIÓN ====================

func _destroy() -> void:
	if not is_active:
		return
	
	is_active = false
	
	# Efecto de destrucción
	_on_destroy()
	
	# Emitir señal
	projectile_destroyed.emit()
	
	# Destruir el nodo
	queue_free()

## Método virtual para efectos de destrucción
func _on_destroy() -> void:
	# Override para efectos visuales/sonoros
	pass

# ==================== CONFIGURACIÓN ====================

func set_direction(new_direction: Vector2) -> void:
	direction = new_direction.normalized()
	if rotate_with_direction:
		rotation = direction.angle()

func set_shooter(new_shooter: Node2D) -> void:
	shooter = new_shooter

func set_damage(new_damage: int) -> void:
	damage = new_damage

func set_knockback(new_knockback: int) -> void:
	knockback_force = new_knockback

# ==================== GETTERS ====================

func get_remaining_lifetime() -> float:
	return lifetime - lifetime_timer

func get_lifetime_percent() -> float:
	return lifetime_timer / lifetime
