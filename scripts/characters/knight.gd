extends PlayerCharacter
class_name Knight

## Knight - Guerrero cuerpo a cuerpo
## Hereda toda la lógica común de PlayerCharacter

# Referencias específicas del Knight
@onready var sword: Node2D = get_node('sword')
@onready var sword_animation_player: AnimationPlayer = sword.get_node('SwordAnimationPlayer')
@onready var slash_sprite: Sprite2D = sword.get_node("SlashSprite2D")
@onready var sword_hitbox: Area2D = sword.get_node('Node2D/Sprite2D/Hitbox')

var can_attack: bool = true
var attack_cooldown_timer: float = 0.0

# ==================== ⚔️ SISTEMA DE AUTO-ATAQUE ====================
@export_group("Auto Attack")
## Habilitar ataque automático al enemigo más cercano
@export var auto_attack_enabled: bool = true

## Rango máximo para activar el auto-ataque en píxeles
@export var auto_attack_range: float = 150.0

## Si está marcado, el auto-ataque siempre está activo y NO se puede desactivar con clic derecho
@export var force_auto_attack: bool = false

# Variables internas
var nearest_enemy: Enemy = null

# ==================== SETUP ====================

func _on_player_ready() -> void:
	add_to_group("knight")
	
	if slash_sprite:
		slash_sprite.visible = false
	
	#  Configurar hitbox de espada
	if sword_hitbox:
		Constants.setup_collision(sword_hitbox, "player_hitbox")
		sword_hitbox.damage = combat_stats.base_damage
		sword_hitbox.knockback_force = combat_stats.knockback_force
		sword_hitbox.target_enemies = true
		sword_hitbox.target_players = false
		sword_hitbox.start_disabled = true
		
		#  CRÍTICO: Deshabilitar hitbox al inicio
		sword_hitbox.disable()
		
		print("Knight hitbox configured - Damage: ", sword_hitbox.damage)
	
	print("Knight initialized - Auto-attack: ", auto_attack_enabled, " | Force Auto: ", force_auto_attack, " | Local: ", is_local_player, " | AI: ", is_ai_controlled)

func get_character_type() -> String:
	return "knight"

# ==================== PROCESAMIENTO ====================

func _process(_delta: float) -> void:
	if is_dead:
		return
	
	#  Gestionar cooldown de ataque
	if not can_attack:
		attack_cooldown_timer -= _delta
		if attack_cooldown_timer <= 0:
			can_attack = true
	
	# Rotar espada según control
	if is_ai_controlled:
		_process_ai_sword_rotation()
	elif is_local_player:
		_process_player_sword_rotation()

## Rotación de espada para jugador
func _process_player_sword_rotation() -> void:
	var mouse_direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	
	# Flip del sprite
	if mouse_direction.x > 0 and animated_sprite.flip_h:
		animated_sprite.flip_h = false
	elif mouse_direction.x < 0 and not animated_sprite.flip_h:
		animated_sprite.flip_h = true
	
	# Rotación de la espada
	sword.rotation = mouse_direction.angle()
	
	# Actualizar hitbox
	if sword_hitbox:
		sword_hitbox.knockback_direction = mouse_direction
		sword_hitbox.damage = combat_stats.base_damage
		sword_hitbox.knockback_force = combat_stats.knockback_force
	
	# Flip vertical
	if sword.scale.y == 1 and mouse_direction.x < 0:
		sword.scale.y = -1 
	elif sword.scale.y == -1 and mouse_direction.x > 0:
		sword.scale.y = 1
	
	# ⚔️ Sistema de auto-ataque (solo para jugador)
	if auto_attack_enabled:
		_handle_auto_attack()

## Rotación de espada para IA
func _process_ai_sword_rotation() -> void:
	var target = get_ai_attack_target()
	
	if is_instance_valid(target):
		var direction_to_target = (target.global_position - global_position).normalized()
		
		# Flip sprite
		if direction_to_target.x > 0 and animated_sprite.flip_h:
			animated_sprite.flip_h = false
		elif direction_to_target.x < 0 and not animated_sprite.flip_h:
			animated_sprite.flip_h = true
		
		# Rotar espada
		sword.rotation = direction_to_target.angle()
		
		# Actualizar hitbox
		if sword_hitbox:
			sword_hitbox.knockback_direction = direction_to_target
			sword_hitbox.damage = combat_stats.base_damage
			sword_hitbox.knockback_force = combat_stats.knockback_force
		
		# Flip vertical
		if sword.scale.y == 1 and direction_to_target.x < 0:
			sword.scale.y = -1 
		elif sword.scale.y == -1 and direction_to_target.x > 0:
			sword.scale.y = 1
	else:
		# Sin objetivo, apuntar en dirección del movimiento
		if mov_direction.length() > 0.1:
			sword.rotation = mov_direction.angle()
			
			if mov_direction.x > 0 and animated_sprite.flip_h:
				animated_sprite.flip_h = false
			elif mov_direction.x < 0 and not animated_sprite.flip_h:
				animated_sprite.flip_h = true

# ==================== INPUT ====================

func _input(event: InputEvent) -> void:
	if not is_local_player:
		return
	
	# Toggle auto-ataque con clic derecho (solo si NO está forzado)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			# Solo permitir toggle si force_auto_attack está desactivado
			if not force_auto_attack:
				auto_attack_enabled = not auto_attack_enabled
				print("Knight Auto-attack: ", "ON" if auto_attack_enabled else "OFF")
			else:
				print("Knight Auto-attack is FORCED - Cannot toggle!")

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
	
	# Ataque manual
	if Input.is_action_just_pressed("move_attack") and can_attack:
		if not sword_animation_player.is_playing():
			_perform_attack()

func _get_ai_input() -> void:
	# Obtener dirección de movimiento de IA
	super._get_ai_input()
	
	#  IA también ataca
	if should_ai_attack() and can_attack:
		if not sword_animation_player.is_playing():
			_perform_attack()

# ==================== ⚔️ AUTO-ATAQUE ====================

func _handle_auto_attack() -> void:
	# Si force_auto_attack está activo, asegurar que siempre esté enabled
	if force_auto_attack:
		auto_attack_enabled = true
	
	nearest_enemy = _find_nearest_enemy()
	
	if nearest_enemy and can_attack:
		var distance = global_position.distance_to(nearest_enemy.global_position)
		
		if distance <= auto_attack_range:
			# Rotar espada hacia el enemigo
			var direction_to_enemy = (nearest_enemy.global_position - global_position).normalized()
			sword.rotation = direction_to_enemy.angle()
			
			# Actualizar dirección de knockback
			if sword_hitbox:
				sword_hitbox.knockback_direction = direction_to_enemy
			
			# Atacar
			if not sword_animation_player.is_playing():
				_perform_attack()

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

# ==================== 🗡️ ATAQUE ====================

## Realizar ataque - SINCRONIZADO
func _perform_attack() -> void:
	sword_animation_player.play('attack')
	
	#  ACTIVAR HITBOX AL INICIO DEL ATAQUE
	if sword_hitbox:
		sword_hitbox.enable()
		print("🗡️ Knight hitbox ENABLED for attack")
	
	# Activar cooldown
	can_attack = false
	attack_cooldown_timer = combat_stats.attack_cooldown
	
	#  Sincronizar rotación y ataque en multiplayer
	if multiplayer.has_multiplayer_peer():
		var sword_rot = sword.rotation
		rpc("_sync_attack", sword_rot)
	
	#  DESACTIVAR HITBOX AL TERMINAR LA ANIMACIÓN
	if sword_animation_player.current_animation_length > 0:
		await get_tree().create_timer(sword_animation_player.current_animation_length).timeout
		if is_instance_valid(sword_hitbox):
			sword_hitbox.disable()
			print("🗡️ Knight hitbox DISABLED after attack")
	
	print("Knight attacking! (AI: ", is_ai_controlled, ")")

#  RPC para sincronizar ataque completo
@rpc("any_peer", "call_local", "reliable")
func _sync_attack(sword_rotation: float) -> void:
	# Solo ejecutar en clientes remotos
	if is_local_player or is_ai_controlled:
		return
	
	# Aplicar rotación de espada
	if sword:
		sword.rotation = sword_rotation
	
	# Reproducir animación
	if sword_animation_player and not sword_animation_player.is_playing():
		sword_animation_player.play('attack')
	
	#  ACTIVAR/DESACTIVAR HITBOX TAMBIÉN EN CLIENTES
	if sword_hitbox:
		sword_hitbox.enable()
		if sword_animation_player.current_animation_length > 0:
			await get_tree().create_timer(sword_animation_player.current_animation_length).timeout
			if is_instance_valid(sword_hitbox):
				sword_hitbox.disable()
	
	print("Remote Knight attack synced: ", name)
