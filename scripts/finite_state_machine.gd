extends FiniteStateMachine

func _init() -> void:
	_add_state("Idle")
	_add_state("Move")
	_add_state("attack") 
	_add_state("hurt")
	_add_state("dead")

func _ready() -> void:
	set_state(states.Idle)

func _state_logic(_delta: float) -> void:
	# ✨ MODIFICADO: No procesar input/movimiento durante ataque
	if state == states.attack:
		return
		
	if state == states.Idle or state == states.Move:
		parent.get_input()
		parent.move()

func _get_transition() -> int:
	match state:
		states.Idle:
			if parent.velocity.length() > 10:
				return states.Move
		states.Move:
			if parent.velocity.length() < 10:
				return states.Idle
		states.attack:
			pass
		states.hurt:
			if not animation_player.is_playing():
				return states.Idle  
	return -1

func _enter_state(_previous_state: int, _new_state: int) -> void:
	match _new_state:
		states.Idle:
			animation_player.play("Idle")
		states.Move:
			animation_player.play("move")
		states.attack:
			pass
		states.hurt:
			animation_player.play("hurt")
		states.dead:
			animation_player.play("dead")
func _play_animation(anim_name: String) -> void:
	if animation_player:
		animation_player.play(anim_name)
