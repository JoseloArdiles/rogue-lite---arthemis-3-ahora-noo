extends ProjectileBase
class_name Arrow

## Flecha del Archer - Proyectil básico con daño directo
const ConstantsScript = preload("res://scripts/utils/constants.gd")
var can_generate_charge: bool = true
func _on_projectile_ready() -> void:
	ConstantsScript.setup_collision(self, "player_projectile")
	can_hit_enemies = true
	can_hit_characters = false
	can_hit_environment = true
	destroy_on_impact = true

func _physics_update(_delta: float) -> void:
	pass

func _on_hit_success(target: Node2D) -> void:
	# Crear efecto visual
	_create_hit_effect()
	if not shooter or not is_instance_valid(shooter):
		return
	if can_generate_charge and shooter is Archer and target is Enemy:
		var archer = shooter as Archer
		if archer.triple_enabled and archer.triple_arrow_system:
			archer.triple_arrow_system.add_charge()
			print("  → Archer charge added! (", archer.triple_arrow_system.get_current_charges(), "/", archer.triple_arrow_system.get_max_charges(), ")")

func _on_environment_impact(_body: Node2D) -> void:
	# Efecto visual al golpear pared
	_create_hit_effect()

func _create_hit_effect() -> void:
	# Crear partículas o sprite de impacto
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, 0.1)
