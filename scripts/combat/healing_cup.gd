extends ProjectileBase
class_name HealingCup

## Taza de curación del Cleric
## Cura en área al impactar

# ==================== CONFIGURACIÓN DE CURACIÓN ====================

@export_group("Healing")
## Cantidad de HP que restaura la copa a cada aliado
@export var heal_amount: int = 2

## Radio de efecto de curación en área (en píxeles)
@export var heal_radius: float = 80.0

# Estado
var is_exploding: bool = false
var thrower: Node2D = null  # Alias para shooter

# ==================== SETUP ====================================

func _on_projectile_ready() -> void:
	# Auto-configurar colisiones
	Constants.setup_collision(self, "healing_projectile")
	
	# Las tazas NO golpean enemigos, sí el entorno
	can_hit_enemies = false
	can_hit_characters = true
	can_hit_environment = true
	destroy_on_impact = true
	
	# Sincronizar thrower con shooter
	thrower = shooter

func _physics_update(delta: float) -> void:
	# Efecto de rotación visual
	if sprite:
		sprite.rotation += 10.0 * delta

# ==================== COLISIONES PERSONALIZADAS ====================

func _on_body_entered(body: Node2D) -> void:
	if not is_active or is_exploding:
		return
	
	# Ignorar al que lanzó
	if body == thrower:
		return
	
	# Si golpea un aliado directamente, curar
	if body is PlayerCharacter and body != thrower:
		if body.has_method("heal"):
			body.heal(heal_amount)
			print("Direct heal to: ", body.name)
	
	# Explotar y curar en área en cualquier impacto
	explode_and_heal()

func _on_environment_impact(_body: Node2D) -> void:
	# Al golpear pared, explotar y curar en área
	explode_and_heal()

# ==================== SISTEMA DE EXPLOSIÓN ====================

func explode_and_heal() -> void:
	if is_exploding:
		return
	
	is_exploding = true
	is_active = false
	
	print("Healing explosion at: ", global_position)
	
	# Desactivar colisión
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	# Efecto visual
	_create_heal_effect()
	
	# Buscar aliados cercanos
	_heal_nearby_allies()
	
	# Esperar efecto visual y destruir
	await get_tree().create_timer(0.5).timeout
	queue_free()

func _heal_nearby_allies() -> void:
	# Crear query para detectar aliados en radio
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	
	var shape = CircleShape2D.new()
	shape.radius = heal_radius
	query.shape = shape
	query.transform = global_transform
	query.collision_mask = 2  # Layer 2 (Players/Allies)
	
	var results = space_state.intersect_shape(query)
	
	for result in results:
		var body = result.collider
		if body is PlayerCharacter and body != thrower:
			if body.has_method("heal"):
				body.heal(heal_amount)
				print("Area heal to: ", body.name, " +", heal_amount, " HP")
				_create_heal_particle_on(body)

func _create_heal_effect() -> void:
	if not sprite:
		return
	
	# Hacer el sprite más grande y transparente
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(3, 3), 0.3)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.3)

func _create_heal_particle_on(character: Node2D) -> void:
	# Crear indicador visual en el personaje curado
	var heal_indicator = Label.new()
	character.add_child(heal_indicator)
	
	heal_indicator.text = "+%d HP" % heal_amount
	heal_indicator.add_theme_font_size_override("font_size", 20)
	heal_indicator.modulate = Color.GREEN
	heal_indicator.position = Vector2(0, -30)
	
	# Animar indicador
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(heal_indicator, "position:y", -60, 1.0)
	tween.tween_property(heal_indicator, "modulate:a", 0.0, 1.0)
	
	await tween.finished
	heal_indicator.queue_free()
