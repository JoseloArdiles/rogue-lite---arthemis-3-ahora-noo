extends Enemy



func _on_enemy_ready() -> void:
	if hitbox:
		hitbox.damage = combat_stats.base_damage
		hitbox.knockback_force = combat_stats.knockback_force
		hitbox.target_players = true   
		hitbox.target_enemies = false  
		hitbox.continuous_damage = true 
		hitbox.enable()  
		
func _process(_delta: float) -> void:
	if is_dead:
		return
	
	if hitbox and velocity.length() > 0:
		hitbox.knockback_direction = velocity.normalized()
		hitbox.damage = combat_stats.base_damage
		hitbox.knockback_force = combat_stats.knockback_force

func _on_death() -> void:
	# CRÍTICO: Desactivar hitbox ANTES de llamar a super (y con call_deferred)
	if hitbox and is_instance_valid(hitbox):
		hitbox.call_deferred("disable")
	
	# Llamar a la muerte del enemigo base
	super._on_death()
