extends ProjectileBase
class_name Paper

## Papel urgente - Proyectil en arco del boss Deadline
## Se mueve en trayectoria parabólica y rota mientras vuela

## Altura máxima del arco parabólico en píxeles
@export var arc_height: float = 50.0

## Duración del vuelo en arco en segundos
@export var float_duration: float = 1.5

var time_alive: float = 0.0
var start_pos: Vector2

func _on_projectile_ready() -> void:
	# Los papeles golpean jugadores y el entorno
	can_hit_enemies = false
	can_hit_characters = true
	can_hit_environment = true
	destroy_on_impact = true
	
	# Papeles son más lentos pero cubren área
	speed = 250.0
	damage = 1
	knockback_force = 100
	
	start_pos = global_position

func _physics_update(delta: float) -> void:
	time_alive += delta
	
	# Movimiento en arco (parábola)
	var progress = time_alive / float_duration
	
	# Altura del arco (parábola invertida)
	var arc_offset = arc_height * sin(progress * PI)
	
	# Aplicar offset vertical
	if sprite:
		sprite.position.y = -arc_offset
	
	# Rotación como papel volando
	if sprite:
		sprite.rotation += 3.0 * delta
	
	# Desacelerar gradualmente
	speed = lerp(speed, speed * 0.5, delta * 0.5)

func _on_hit_success(_target: Node2D) -> void:
	_create_paper_effect()

func _on_environment_impact(_body: Node2D) -> void:
	_create_paper_effect()

func _create_paper_effect() -> void:
	if not sprite:
		return
	
	# Efecto de papel cayendo
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "rotation", sprite.rotation + PI * 2, 0.5)
	tween.tween_property(sprite, "position:y", sprite.position.y + 50, 0.5)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
