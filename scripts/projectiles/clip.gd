extends ProjectileBase
class_name Clip

## Clip de papel - Proyectil rápido del boss Deadline
## Puede rebotar en paredes durante la fase 2
# ✅ Precargar script de constants para funciones estáticas
const ConstantsScript = preload("res://scripts/utils/constants.gd")
## Si el clip puede rebotar en paredes (se activa en fase 2 del boss)
@export var bounce_enabled: bool = false

## Número máximo de rebotes permitidos antes de destruirse
@export var max_bounces: int = 1

var bounce_count: int = 0

func _on_projectile_ready() -> void:
	
	ConstantsScript.setup_collision(self, "enemy_projectile")	
	# Los clips golpean jugadores y el entorno
	can_hit_enemies = false
	can_hit_characters = true
	can_hit_environment = true
	destroy_on_impact = true
	
	# Clips son rápidos
	speed = 450.0
	damage = 1
	knockback_force = 150

func _physics_update(delta: float) -> void:
	# Rotación visual
	if sprite:
		sprite.rotation += 15.0 * delta

func _on_environment_impact(body: Node2D) -> void:
	if bounce_enabled and bounce_count < max_bounces:
		_bounce_off_wall(body)
	else:
		_create_impact_effect()

func _bounce_off_wall(body: Node2D) -> void:
	bounce_count += 1
	
	# Calcular dirección de rebote
	var normal = Vector2.ZERO
	
	# Intentar obtener normal de colisión
	if body is TileMapLayer:
		# Aproximar normal según posición
		var to_wall = (body.global_position - global_position).normalized()
		normal = -to_wall
	else:
		# Rebote simple: invertir componente X o Y según el ángulo
		if abs(direction.x) > abs(direction.y):
			normal = Vector2(-sign(direction.x), 0)
		else:
			normal = Vector2(0, -sign(direction.y))
	
	# Reflejar dirección
	direction = direction.bounce(normal)
	
	if rotate_with_direction:
		rotation = direction.angle()
	
	print("Clip bounced! Bounces: ", bounce_count, "/", max_bounces)

func _on_hit_success(_target: Node2D) -> void:
	_create_impact_effect()

func _create_impact_effect() -> void:
	if not sprite:
		return
	
	# Efecto de desvanecimiento rápido
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.1)

func enable_bouncing() -> void:
	bounce_enabled = true
	destroy_on_impact = false
