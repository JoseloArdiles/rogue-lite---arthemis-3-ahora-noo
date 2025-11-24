extends FiniteStateMachine
class_name DeadlineFSM

## Finite State Machine para el boss Deadline

# Estados personalizados
enum BossState {
	IDLE,
	CHASE,
	RANGED_ATTACK,
	BODY_SLAM,
	HURT,
	DEAD
}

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
			# Mantener distancia mientras ataca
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
	
	# Si está muy cerca, retroceder para usar ataques a distancia
	if boss.distance_to_target < 150.0 and not boss.is_in_phase_2:
		# Retroceder
		boss.mov_direction = -boss.get_direction_to_target()
	elif boss.distance_to_target > boss.preferred_distance:
		# Acercarse
		boss.mov_direction = boss.get_direction_to_target()
	else:
		# Mantener distancia
		boss.mov_direction = Vector2.ZERO
	
	# Voltear sprite según dirección
	if boss.animated_sprite and boss.mov_direction.x != 0:
		boss.animated_sprite.flip_h = boss.mov_direction.x < 0

func _logic_maintain_distance() -> void:
	if not boss.target:
		return
	
	# Mantener distancia preferida
	if boss.distance_to_target < boss.preferred_distance * 0.7:
		boss.mov_direction = -boss.get_direction_to_target()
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
			
			# Si puede atacar y está en rango
			if boss.can_attack and not boss.is_attacking:
				# Body slam si está cerca
				if boss.is_target_in_melee_range():
					return states.body_slam
				# Ranged si está lejos
				elif boss.distance_to_target > 100.0:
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
			boss.perform_ranged_attack()
		
		states.body_slam:
			if animation_player:
				animation_player.play("attack")
			boss.perform_body_slam()
		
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
