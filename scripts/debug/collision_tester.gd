extends Node

## Script de testing para validar colisiones
## Adjuntar al nodo principal en escenas de prueba

func _ready() -> void:
	print("\n" + "=".repeat(50))
	print("🔍 COLLISION SYSTEM TEST")
	print("=".repeat(50) + "\n")
	
	# Test 1: Verificar configuraciones
	_test_configurations()
	
	# Test 2: Validar nodos en escena
	await get_tree().process_frame
	_validate_scene_collisions()
	
	print("\n" + "=".repeat(50))
	print(" TEST COMPLETE")
	print("=".repeat(50) + "\n")

func _test_configurations() -> void:
	print(" Testing collision configurations...")
	
	for config_name in constants.COLLISION_CONFIG:
		var config = constants.COLLISION_CONFIG[config_name]
		print("  ✓ %s: Layer=%d, Mask=%d" % [config_name, config.layer, config.mask])

func _validate_scene_collisions() -> void:
	print("\n🎯 Validating scene collisions...")
	
	# Validar jugadores
	var players = get_tree().get_nodes_in_group("playable_character")
	for player in players:
		if player is CollisionObject2D:
			print("\n  Player: " + str(player.name))
			constants.debug_collision(player)
	
	# Validar enemigos
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if enemy is CollisionObject2D:
			print("\n  Enemy: " + str(enemy.name))
			constants.debug_collision(enemy)
	
	# Validar proyectiles
	var projectiles = get_tree().get_nodes_in_group("projectiles")
	for proj in projectiles:
		if proj is CollisionObject2D:
			print("\n  Projectile: " + str(proj.name))
			constants.debug_collision(proj)
