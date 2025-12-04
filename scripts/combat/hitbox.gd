extends Area2D
class_name Hitbox

## Hitbox mejorada para ataques cuerpo a cuerpo
## ✅ CORREGIDA: Añade cargas correctamente en hits normales

# ==================== CONFIGURACIÓN ====================

@export_group("Damage")
@export var damage: int = 1
@export var knockback_force: int = 300
@export var knockback_direction: Vector2 = Vector2.ZERO

@export_group("Targeting")
@export var target_enemies: bool = false
@export var target_players: bool = true
@export var continuous_damage: bool = false
@export var damage_interval: float = 0.5

@export_group("Activation")
@export var start_disabled: bool = true
@export var auto_disable_after: float = 0.0

# ==================== ESTADO ====================

var collision_shape: CollisionShape2D = null
var bodies_inside: Dictionary = {}
var is_enabled: bool = false
var damage_timer: Timer = null

# ==================== SETUP ====================

func _ready() -> void:
	collision_shape = get_child(0) as CollisionShape2D
	
	if not collision_shape:
		push_error("Hitbox needs a CollisionShape2D as first child")
		return
	
	if start_disabled:
		disable()
	else:
		enable()
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	if continuous_damage:
		damage_timer = Timer.new()
		damage_timer.wait_time = damage_interval
		damage_timer.one_shot = false
		damage_timer.timeout.connect(_apply_continuous_damage)
		add_child(damage_timer)
		damage_timer.start()
	
	if auto_disable_after > 0:
		await get_tree().create_timer(auto_disable_after).timeout
		disable()

# ==================== COLISIONES ====================

func _on_body_entered(body: Node2D) -> void:
	if not is_enabled:
		return
	
	
	var is_valid_target = false
	
	# ✅ Detección mejorada
	if target_enemies and _is_enemy(body):
		is_valid_target = true
		print("    ✓ Valid target: Enemy")
	
	if target_players and _is_playable_character(body):
		is_valid_target = true
		print("    ✓ Valid target: Player")
	
	if is_valid_target:
		if body not in bodies_inside:
			bodies_inside[body] = Time.get_ticks_msec() / 1000.0
			print("    → Adding to bodies_inside")
		
		# ✅ SIEMPRE hacer daño al entrar
		_deal_damage_to(body)
		
		# 🎯 SISTEMA DUAL DE CARGAS:
		# 1. Si es primera vez que toca este enemigo en este swing → +1 carga
		# 2. Cada enemigo cuenta como carga separada
		_try_add_charge_on_hit(body)

func _on_body_exited(body: Node2D) -> void:
	if body in bodies_inside:
		bodies_inside.erase(body)
		print("<<< Body exited hitbox: ", body.name)


# ==================== DAÑO ====================

func _deal_damage_to(body: Node2D) -> void:
	if not is_instance_valid(body):
		return
	
	if not body.has_method("take_damage"):
		print("    ✗ Target has no take_damage method!")
		return
	
	var kb_direction = knockback_direction
	if kb_direction == Vector2.ZERO:
		kb_direction = (body.global_position - global_position).normalized()
		
	# ✅ Aplicar daño
	body.take_damage(damage, kb_direction, knockback_force)

# ⚡ NUEVO: Sistema de cargas separado y genérico
func _try_add_charge_on_hit(target: Node2D) -> void:
	"""
	Sistema dual:
	- Modo A (default): Cada enemigo golpeado = +1 carga
	- Modo B (opcional): Un swing exitoso = +1 carga (sin importar cuántos golpea)
	"""
	
	# Solo añadir carga si golpeó a un enemigo
	if not _is_enemy(target):
		return
	
	# ✅ Buscar el Character owner
	var owner_node = _find_character_owner()
	
	if not is_instance_valid(owner_node):
		print("    ✗ No valid character owner found")
		return
	
	# 🎯 MODO A (default): CADA ENEMIGO CUENTA
	# Si un swing toca 3 enemigos → +3 cargas
	
	# 🎯 KNIGHT: Power Attack System
	if owner_node is Knight:
		var knight = owner_node as Knight
		if knight.power_enabled and knight.power_attack_system:
			knight.power_attack_system.add_charge()
			print("  → Knight charge added! (", knight.power_attack_system.get_current_charges(), "/", knight.power_attack_system.get_max_charges(), ")")
	
	# 🎯 ARCHER: Triple Arrow System
	elif owner_node is Archer:
		var archer = owner_node as Archer
		if archer.triple_enabled and archer.triple_arrow_system:
			archer.triple_arrow_system.add_charge()
			print("  → Archer charge added! (", archer.triple_arrow_system.get_current_charges(), "/", archer.triple_arrow_system.get_max_charges(), ")")
# ✅ NUEVO: Helper para encontrar el Character dueño del hitbox
func _find_character_owner() -> Character:
	"""Sube por el árbol de nodos hasta encontrar un Character"""
	var current_node = get_parent()
	var max_depth = 10
	var depth = 0
	
	while current_node and depth < max_depth:
		if current_node is Character:
			return current_node
		
		current_node = current_node.get_parent()
		depth += 1
	
	return null

func _apply_continuous_damage() -> void:
	if not is_enabled:
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	
	for body in bodies_inside.keys():
		if not is_instance_valid(body):
			bodies_inside.erase(body)
			continue
		
		var last_damage_time = bodies_inside[body]
		
		if current_time - last_damage_time >= damage_interval:
			_deal_damage_to(body)
			bodies_inside[body] = current_time

# ==================== ACTIVACIÓN ====================

func enable() -> void:
	is_enabled = true
	monitoring = true
	monitorable = true
	
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	
	print("Hitbox ENABLED - Targeting Players:", target_players, " | Enemies:", target_enemies)

func disable() -> void:
	is_enabled = false
	monitoring = false
	
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	bodies_inside.clear()
	print("Hitbox DISABLED")

func toggle() -> void:
	if is_enabled:
		disable()
	else:
		enable()

# ==================== HELPERS MEJORADOS ====================

func _is_enemy(body: Node2D) -> bool:
	if body.is_in_group("enemies"):
		return true
	
	if body.get_class() == "Enemy" or "Enemy" in body.get_class():
		return true
	
	var script = body.get_script()
	if script:
		var script_path = script.get_path()
		if "enemy" in script_path.to_lower():
			return true
	
	return false

func _is_playable_character(body: Node2D) -> bool:
	if body.is_in_group("playable_character"):
		return true
	
	if body.is_in_group("Player"):
		return true
	
	var body_class = body.get_class()
	if "PlayerCharacter" in body_class or "Knight" in body_class or "Archer" in body_class or "Cleric" in body_class:
		return true
	
	var script = body.get_script()
	if script:
		var script_path = script.get_path()
		if "player" in script_path.to_lower() or "knight" in script_path.to_lower() or "archer" in script_path.to_lower() or "cleric" in script_path.to_lower():
			return true
	
	return false

# ==================== CONFIGURACIÓN ====================

func set_damage(new_damage: int) -> void:
	damage = new_damage

func set_knockback(new_force: int) -> void:
	knockback_force = new_force

func set_knockback_direction(direction: Vector2) -> void:
	knockback_direction = direction.normalized()

# ==================== LIMPIEZA ====================

func _exit_tree() -> void:
	bodies_inside.clear()
	
	if damage_timer:
		damage_timer.stop()
		damage_timer.queue_free()
