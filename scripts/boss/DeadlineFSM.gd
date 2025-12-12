extends FiniteStateMachine
class_name DeadlineFSM

## Finite State Machine para el boss Deadline
## ✅ MEJORADO: Mejor gestión de estados y transiciones

@onready var boss: DeadlineBoss = parent as DeadlineBoss

func _init() -> void:
	_add_state("idle")
	_add_state("chase")
	_add_state("ranged_attack")
	_add_state("body_slam")
	_add_state("hurt")
	_add_state("dead")

func _ready() -> void:
	super._ready()
	set_state(states.idle)

func _state_logic(_delta: float) -> void:
	match state:
		states.idle:
			boss.mov_direction = Vector2.ZERO
		
		states.chase:
			_logic_chase()
		
		states.ranged_attack:
			_logic_maintain_distance()
		
		states.body_slam:
			# Detenerse durante body slam
			boss.mov_direction = Vector2.ZERO
		
		states.hurt:
			# Aplicar knockback
			boss.mov_direction = Vector2.ZERO
		
		states.dead:
			boss.mov_direction = Vector2.ZERO

func _logic_chase() -> void:
	if not boss.target:
		boss.mov_direction = Vector2.ZERO
		return
	
	# 🆕 Lógica mejorada de movimiento
	var distance = boss.distance_to_target
	
	# Fase 2: más agresivo, se acerca más
	var min_distance = 100.0 if boss.is_in_phase_2 else 150.0
	var max_distance = boss.preferred_distance
	
	if distance < min_distance:
		# Retroceder si está muy cerca
		boss.mov_direction = -boss.get_direction_to_target()
	elif distance > max_distance * 1.2:
		# Acercarse si está muy lejos
		boss.mov_direction = boss.get_direction_to_target()
	elif distance > max_distance:
		# Acercarse suavemente
		boss.mov_direction = boss.get_direction_to_target() * 0.7
	else:
		# 🆕 Movimiento lateral para esquivar (fase 2)
		if boss.is_in_phase_2 and randf() < 0.3:
			var perpendicular = boss.get_direction_to_target().rotated(PI / 2)
			boss.mov_direction = perpendicular * (1 if randf() < 0.5 else -1)
		else:
			boss.mov_direction = Vector2.ZERO
	
	# Voltear sprite según dirección
	if boss.animated_sprite and boss.mov_direction.x != 0:
		boss.animated_sprite.flip_h = boss.mov_direction.x < 0

func _logic_maintain_distance() -> void:
	if not boss.target:
		return
	
	var distance = boss.distance_to_target
	var preferred = boss.preferred_distance
	
	# Mantener distancia preferida durante ataques a distancia
	if distance < preferred * 0.7:
		boss.mov_direction = -boss.get_direction_to_target() * 0.5
	elif distance > preferred * 1.3:
		boss.mov_direction = boss.get_direction_to_target() * 0.3
	else:
		boss.mov_direction = Vector2.ZERO

func _get_transition() -> int:
	match state:
		states.idle:
			if boss.target:
				return states.chase
		
		states.chase:
			if not boss.target or boss.is_dead:
				return states.idle
			
			# 🆕 Priorizar attacks solo si puede atacar
			if boss.can_attack and not boss.is_attacking:
				# Body slam tiene prioridad si está cerca Y puede usarlo
				if boss.is_target_in_melee_range() and boss.can_use_body_slam():
					return states.body_slam
				
				# Ataque a distancia si puede usarlo
				if boss.distance_to_target > 100.0 and boss.can_use_ranged_attack():
					return states.ranged_attack
		
		states.ranged_attack:
			if not boss.is_attacking:
				return states.chase
		
		states.body_slam:
			if not boss.is_body_slamming:
				return states.chase
		
		states.hurt:
			if not animation_player.is_playing():
				return states.chase
		
		states.dead:
			# Estado final
			return -1
	
	return -1

func _enter_state(_previous_state: int, new_state: int) -> void:
	match new_state:
		states.idle:
			if animation_player:
				animation_player.play("idle")
		
		states.chase:
			if animation_player:
				animation_player.play("move")
		
		states.ranged_attack:
			if animation_player:
				animation_player.play("attack")
			boss.try_attack()
		
		states.body_slam:
			if animation_player:
				animation_player.play("attack")
			# ✅ No llamar try_attack aquí, el boss ya lo maneja
		
		states.hurt:
			if animation_player:
				animation_player.play("hurt")
		
		states.dead:
			if animation_player:
				animation_player.play("dead")

func _exit_state(state_exited: int) -> void:
	match state_exited:
		states.ranged_attack:
			pass
		states.body_slam:
			pass
