extends PlayerCharacter
class_name Archer

## Archer - Atacante a distancia
## Hereda toda la lógica común de PlayerCharacter

# Referencias específicas del Archer
@onready var bow: Node2D = get_node('bow')
@onready var bow_sprite: Sprite2D = bow.get_node('Sprite2D')
@onready var arrow_spawn_point: Marker2D = bow.get_node('ArrowSpawnPoint')

const ARROW_SCENE = preload("res://scenes/arrow.tscn")

# Configuración de arquería
@export_group("Archery Stats")
## Velocidad de vuelo de las flechas en píxeles por segundo
@export var arrow_speed: float = 400.0

## Tiempo de vida de las flechas antes de desaparecer (en segundos)
@export var arrow_lifetime: float = 3.0

# Sistema de auto-ataque
@export_group("Auto Attack")
## Habilitar disparo automático al enemigo más cercano
@export var auto_attack_enabled: bool = true

## Rango máximo para activar el auto-ataque en píxeles
@export var auto_attack_range: float = 350.0

## Si está marcado, el auto-ataque siempre está activo y NO se puede desactivar con clic derecho
@export var force_auto_attack: bool = false

# Variables internas
var can_shoot: bool = true
var nearest_enemy: Enemy = null

func _on_player_ready() -> void:
	add_to_group("archer")
	
	print("Archer initialized - Auto-attack: ", auto_attack_enabled, " | Force Auto: ", force_auto_attack, " | Local: ", is_local_player, " | AI: ", is_ai_controlled)

func get_character_type() -> String:
	return "archer"

# ==================== PROCESAMIENTO ====================

func _process(_delta: float) -> void:
	if is_dead:
		return
	
	# Rotar arco según control
	if is_ai_controlled:
		_process_ai_bow_rotation()
	elif is_local_player:
		_process_player_bow_rotation()

##  Rotación de arco para IA
func _process_ai_bow_rotation() -> void:
	var target = get_ai_attack_target()
	
	if is_instance_valid(target):
		var direction_to_target = (target.global_position - global_position).normalized()
		
		# Flip sprite
		if direction_to_target.x > 0 and animated_sprite.flip_h:
			animated_sprite.flip_h = false
		elif direction_to_target.x < 0 and not animated_sprite.flip_h:
			animated_sprite.flip_h = true
		
		# Rotar arco
		bow.rotation = direction_to_target.angle()
		
		# Flip vertical
		if bow.scale.y == 1 and direction_to_target.x < 0:
			bow.scale.y = -1 
		elif bow.scale.y == -1 and direction_to_target.x > 0:
			bow.scale.y = 1
	else:
		# Sin objetivo, apuntar en dirección del movimiento
		if mov_direction.length() > 0.1:
			bow.rotation = mov_direction.angle()
			
			if mov_direction.x > 0 and animated_sprite.flip_h:
				animated_sprite.flip_h = false
			elif mov_direction.x < 0 and not animated_sprite.flip_h:
				animated_sprite.flip_h = true

## Rotación de arco para jugador
func _process_player_bow_rotation() -> void:
	var mouse_direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	
	# Flip sprite
	if mouse_direction.x > 0 and animated_sprite.flip_h:
		animated_sprite.flip_h = false
	elif mouse_direction.x < 0 and not animated_sprite.flip_h:
		animated_sprite.flip_h = true
	
	# Rotar arco
	bow.rotation = mouse_direction.angle()
	
	# Flip vertical
	if bow.scale.y == 1 and mouse_direction.x < 0:
		bow.scale.y = -1 
	elif bow.scale.y == -1 and mouse_direction.x > 0:
		bow.scale.y = 1
	
	# Sistema de auto-ataque (solo para jugador)
	if auto_attack_enabled:
		_handle_auto_attack()

func _input(event: InputEvent) -> void:
	if not is_local_player:
		return
	
	# Toggle auto-ataque con clic derecho (solo si NO está forzado)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			# Solo permitir toggle si force_auto_attack está desactivado
			if not force_auto_attack:
				auto_attack_enabled = not auto_attack_enabled
				print("Archer Auto-attack: ", "ON" if auto_attack_enabled else "OFF")
			else:
				print("Archer Auto-attack is FORCED - Cannot toggle!")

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
	
	# Disparo manual
	if Input.is_action_just_pressed("move_attack") and can_shoot:
		var mouse_direction = (get_global_mouse_position() - global_position).normalized()
		shoot_arrow(mouse_direction)

func _get_ai_input() -> void:
	# Obtener dirección de movimiento de IA
	super._get_ai_input()
	
	#  IA también dispara
	if should_ai_attack() and can_shoot:
		var target = get_ai_attack_target()
		if is_instance_valid(target):
			var direction_to_target = (target.global_position - global_position).normalized()
			shoot_arrow(direction_to_target)
			print("AI Archer shooting at: ", target.name)

# ==================== AUTO-ATAQUE ====================

func _handle_auto_attack() -> void:
	# Si force_auto_attack está activo, asegurar que siempre esté enabled
	if force_auto_attack:
		auto_attack_enabled = true
	
	nearest_enemy = _find_nearest_enemy()
	
	if nearest_enemy and can_shoot:
		var distance = global_position.distance_to(nearest_enemy.global_position)
		
		if distance <= auto_attack_range:
			var direction_to_enemy = (nearest_enemy.global_position - global_position).normalized()
			bow.rotation = direction_to_enemy.angle()
			shoot_arrow(direction_to_enemy)

func _find_nearest_enemy() -> Enemy:
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	
	var closest: Enemy = null
	var min_distance = INF
	
	for enemy in enemies:
		if enemy is Enemy and is_instance_valid(enemy) and not enemy.is_dead:
			var distance = global_position.distance_to(enemy.global_position)
			if distance < min_distance:
				min_distance = distance
				closest = enemy
	
	return closest

# ==================== DISPARO ====================

## Disparo sincronizado
func shoot_arrow(direction: Vector2) -> void:
	#  En multiplayer, sincronizar disparo
	if multiplayer.has_multiplayer_peer():
		# Sincronizar con todos (reliable para no perder disparos)
		rpc("_sync_shoot_arrow", arrow_spawn_point.global_position, direction)
	else:
		# Modo solo: crear flecha localmente
		_create_arrow_local(arrow_spawn_point.global_position, direction)
	
	# Cooldown
	can_shoot = false
	await get_tree().create_timer(combat_stats.attack_cooldown).timeout
	can_shoot = true
	
	if is_ai_controlled:
		print("AI Archer shot arrow!")

#  RPC para sincronizar disparo
@rpc("any_peer", "call_local", "reliable")
func _sync_shoot_arrow(spawn_pos: Vector2, direction: Vector2) -> void:
	_create_arrow_local(spawn_pos, direction)

#  Crear flecha local (usado por ambos modos)
func _create_arrow_local(spawn_pos: Vector2, direction: Vector2) -> void:
	var arrow = ARROW_SCENE.instantiate()
	
	arrow.set_damage(combat_stats.base_damage)
	arrow.set_knockback(combat_stats.knockback_force)
	arrow.set_direction(direction)
	arrow.set_shooter(self)
	
	arrow.global_position = spawn_pos
	get_tree().root.add_child(arrow)
