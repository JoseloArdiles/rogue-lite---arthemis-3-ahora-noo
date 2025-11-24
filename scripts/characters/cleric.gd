extends PlayerCharacter
class_name Cleric

## Cleric - Sanador del equipo
## Hereda toda la lógica común de PlayerCharacter

# Referencias específicas del Cleric
@onready var staff: Node2D = get_node('staff')
@onready var staff_sprite: Sprite2D = staff.get_node('Sprite2D')
@onready var cup_spawn_point: Marker2D = staff.get_node('CupSpawnPoint')

const HEALING_CUP_SCENE = preload("res://scenes/healing_cup.tscn")

# Configuración de curación
@export_group("Healing Stats")
## Cantidad de HP que restaura cada copa curativa
@export var heal_amount: int = 2

## Velocidad de vuelo de la copa curativa en píxeles por segundo
@export var cup_speed: float = 250.0

## Tiempo de vida de la copa antes de desaparecer (en segundos)
@export var cup_lifetime: float = 2.0

## Radio de efecto de curación de la copa en píxeles
@export var cup_heal_radius: float = 80.0

# Variables internas
var can_throw: bool = true

func _on_player_ready() -> void:
	add_to_group("cleric")
	
	print("Cleric initialized | Local: ", is_local_player, " | AI: ", is_ai_controlled)

func get_character_type() -> String:
	return "cleric"

# ==================== PROCESAMIENTO ====================

func _process(_delta: float) -> void:
	if is_dead:
		return
	
	# Rotar bastón según control
	if is_ai_controlled:
		_process_ai_staff_rotation()
	elif is_local_player:
		_process_player_staff_rotation()

##  NUEVO: Rotación de bastón para IA
func _process_ai_staff_rotation() -> void:
	var target = get_ai_attack_target()  # En Cleric, esto es el objetivo de curación
	
	if is_instance_valid(target):
		var direction_to_target = (target.global_position - global_position).normalized()
		
		# Flip sprite
		if direction_to_target.x > 0 and animated_sprite.flip_h:
			animated_sprite.flip_h = false
		elif direction_to_target.x < 0 and not animated_sprite.flip_h:
			animated_sprite.flip_h = true
		
		# Rotar bastón
		staff.rotation = direction_to_target.angle()
		
		# Flip vertical
		if staff.scale.y == 1 and direction_to_target.x < 0:
			staff.scale.y = -1 
		elif staff.scale.y == -1 and direction_to_target.x > 0:
			staff.scale.y = 1
	else:
		# Sin objetivo, apuntar en dirección del movimiento
		if mov_direction.length() > 0.1:
			staff.rotation = mov_direction.angle()
			
			if mov_direction.x > 0 and animated_sprite.flip_h:
				animated_sprite.flip_h = false
			elif mov_direction.x < 0 and not animated_sprite.flip_h:
				animated_sprite.flip_h = true

## Rotación de bastón para jugador
func _process_player_staff_rotation() -> void:
	var mouse_direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	
	# Flip sprite
	if mouse_direction.x > 0 and animated_sprite.flip_h:
		animated_sprite.flip_h = false
	elif mouse_direction.x < 0 and not animated_sprite.flip_h:
		animated_sprite.flip_h = true
	
	# Rotar bastón
	staff.rotation = mouse_direction.angle()
	
	# Flip vertical
	if staff.scale.y == 1 and mouse_direction.x < 0:
		staff.scale.y = -1 
	elif staff.scale.y == -1 and mouse_direction.x > 0:
		staff.scale.y = 1

# ==================== INPUT ====================

func _get_player_input() -> void:
	# Movimiento
	mov_direction = Vector2.ZERO
	if Input.is_action_pressed("move_down"):
		mov_direction += Vector2.DOWN
	if Input.is_action_pressed("move_left"):
		mov_direction += Vector2.LEFT
	if Input.is_action_pressed("move_right"):
		mov_direction += Vector2.RIGHT
	if Input.is_action_pressed("move_up"):
		mov_direction += Vector2.UP
	
	# Lanzar taza curativa
	if Input.is_action_just_pressed("move_attack") and can_throw:
		var mouse_direction = (get_global_mouse_position() - global_position).normalized()
		throw_healing_cup(mouse_direction)

func _get_ai_input() -> void:
	# Obtener dirección de movimiento de IA
	super._get_ai_input()
	
	#  NUEVO: IA también cura
	if should_ai_attack() and can_throw:
		var target = get_ai_attack_target()
		if is_instance_valid(target):
			var direction_to_target = (target.global_position - global_position).normalized()
			throw_healing_cup(direction_to_target)
			print("AI Cleric healing: ", target.name)

# ==================== CURACIÓN ====================

# ==================== SOLO CAMBIAR ESTA FUNCIÓN ====================

## Lanzar copa curativa sincronizada
func throw_healing_cup(direction: Vector2) -> void:
	#  NUEVO: En multiplayer, sincronizar lanzamiento
	if multiplayer.has_multiplayer_peer():
		# Sincronizar con todos
		rpc("_sync_throw_cup", cup_spawn_point.global_position, direction)
	else:
		# Modo solo: crear copa localmente
		_create_cup_local(cup_spawn_point.global_position, direction)
	
	# Cooldown
	can_throw = false
	await get_tree().create_timer(combat_stats.attack_cooldown).timeout
	can_throw = true
	
	if is_ai_controlled:
		print("AI Cleric threw healing cup!")

#  NUEVO: RPC para sincronizar lanzamiento
@rpc("any_peer", "call_local", "reliable")
func _sync_throw_cup(spawn_pos: Vector2, direction: Vector2) -> void:
	_create_cup_local(spawn_pos, direction)

#  NUEVO: Crear copa local (usado por ambos modos)
func _create_cup_local(spawn_pos: Vector2, direction: Vector2) -> void:
	var cup = HEALING_CUP_SCENE.instantiate()
	
	cup.heal_amount = heal_amount
	cup.speed = cup_speed
	cup.lifetime = cup_lifetime
	cup.heal_radius = cup_heal_radius
	cup.set_direction(direction)
	cup.set_shooter(self)
	
	cup.global_position = spawn_pos
	get_tree().root.add_child(cup)
