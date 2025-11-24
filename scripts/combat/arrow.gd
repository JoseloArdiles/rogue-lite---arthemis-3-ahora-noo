extends ProjectileBase
class_name Arrow

## Flecha del Archer - Proyectil básico con daño directo


func _on_projectile_ready() -> void:
	# Auto-configurar colisiones
	Constants.setup_collision(self, "player_projectile")
	
	# Las flechas pueden golpear enemigos y el entorno
	can_hit_enemies = true
	can_hit_characters = false
	can_hit_environment = true
	destroy_on_impact = true

func _physics_update(_delta: float) -> void:
	pass

func _on_hit_success(_target: Node2D) -> void:
	# Efecto visual al golpear
	_create_hit_effect()

func _on_environment_impact(_body: Node2D) -> void:
	# Efecto visual al golpear pared
	_create_hit_effect()

func _create_hit_effect() -> void:
	# Crear partículas o sprite de impacto
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, 0.1)
