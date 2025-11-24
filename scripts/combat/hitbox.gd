extends Area2D
class_name Hitbox

## Hitbox mejorada para ataques cuerpo a cuerpo
## CORREGIDA para detectar correctamente a los jugadores

# ==================== CONFIGURACIÓN ====================

@export_group("Damage")
## Daño que inflige esta hitbox al impactar
@export var damage: int = 1

## Fuerza del empuje (knockback) aplicado al objetivo
@export var knockback_force: int = 300

## Dirección del knockback (si es Vector2.ZERO, usa dirección al objetivo)
@export var knockback_direction: Vector2 = Vector2.ZERO

@export_group("Targeting")
## Si puede dañar enemigos (para ataques de jugador)
@export var target_enemies: bool = false

## Si puede dañar jugadores (para ataques de enemigos)
@export var target_players: bool = true

## Si aplica daño continuo mientras el objetivo está dentro
@export var continuous_damage: bool = false

## Intervalo entre aplicaciones de daño continuo (en segundos)
@export var damage_interval: float = 0.5

@export_group("Activation")
## Si la hitbox inicia desactivada (debe activarse manualmente)
@export var start_disabled: bool = true

## Tiempo en segundos antes de desactivarse automáticamente (0 = no auto-desactivar)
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
	
	print(">>> HITBOX COLLISION DETECTED <<<")
	# Convertir explícitamente a String para que ambos lados del operador ternario sean del mismo tipo
	print("    Hitbox owner: ", get_parent().name if get_parent() else "NO PARENT")
	print("    Is enabled: ", is_enabled)
	print("    Monitoring: ", monitoring)
	print("    Body: ", body.name)
	print("    Body groups: ", body.get_groups())
	print("    Target players: ", target_players)
	print("    Target enemies: ", target_enemies)
	
	var is_valid_target = false
	
	#  MEJORADA: Detección más robusta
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
		
		#  SIEMPRE hacer daño al entrar, sin importar continuous_damage
		_deal_damage_to(body)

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
	
	print("=== DEALING DAMAGE ===")
	print("    Target: ", body.name)
	print("    Damage: ", damage)
	print("    Knockback: ", knockback_force)
	print("    Direction: ", kb_direction)
	
	body.take_damage(damage, kb_direction, knockback_force)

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
	# Verificar si es un enemigo de múltiples formas
	if body.is_in_group("enemies"):
		return true
	
	# Verificar por clase
	if body.get_class() == "Enemy" or "Enemy" in body.get_class():
		return true
	
	# Verificar por nombre de script
	var script = body.get_script()
	if script:
		var script_path = script.get_path()
		if "enemy" in script_path.to_lower():
			return true
	
	return false

func _is_playable_character(body: Node2D) -> bool:
	# Verificar si es un personaje jugable
	if body.is_in_group("playable_character"):
		return true
	
	if body.is_in_group("Player"):
		return true
	
	# Verificar por clase
	var body_class = body.get_class()
	if "PlayerCharacter" in body_class or "Knight" in body_class or "Archer" in body_class or "Cleric" in body_class:
		return true
	
	# Verificar por script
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
