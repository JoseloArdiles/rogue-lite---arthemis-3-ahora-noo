extends Node
class_name FootstepSystem

## 🚶 SISTEMA DE PASOS ESPACIALES
## Audio de pasos con atenuación basada en distancia

# ==================== 📊 CONFIGURACIÓN ====================

@export_group("Footstep Settings")
## Habilitar sistema de pasos
@export var enabled: bool = true

## Volumen base de los pasos (dB)
@export_range(-20, 10) var base_volume: float = -8.0

## Distancia máxima para escuchar pasos de otros (px)
@export var max_distance_others: float = 300.0

## Intervalo mínimo entre pasos (segundos)
@export var min_step_interval: float = 0.3

# ==================== 📡 REFERENCIAS ====================

var character: Character = null
var animated_sprite: AnimatedSprite2D = null

# ==================== 💾 ESTADO ====================

var last_step_time: float = 0.0
var is_moving: bool = false
var last_frame: int = -1

# Frames específicos donde suenan los pasos (por animación)
var step_frames: Dictionary = {
	"move": [1, 4],  # Frames 1 y 4 de la animación de correr
	"run": [1, 4]
}

# ==================== ⚙️ SETUP ====================

func initialize(target_character: Character) -> void:
	character = target_character
	
	if not character:
		push_error("FootstepSystem: No character provided!")
		queue_free()
		return
	
	animated_sprite = character.get_node_or_null("AnimatedSprite2D")
	
	if not animated_sprite:
		push_warning("FootstepSystem: No AnimatedSprite2D found on ", character.name)
		enabled = false
		return
	
	print("FootstepSystem initialized for: ", character.name)

# ==================== 📄 PROCESS ====================

func _process(_delta: float) -> void:
	if not enabled or not character or not animated_sprite:
		return
	
	# Verificar si está en movimiento
	var current_animation = animated_sprite.animation
	is_moving = (current_animation == "move" or current_animation == "run")
	
	if not is_moving:
		return
	
	# Detectar frame de paso
	var current_frame = animated_sprite.frame
	
	if current_frame != last_frame:
		_check_step_frame(current_animation, current_frame)
		last_frame = current_frame

# ==================== 🎯 DETECCIÓN DE PASOS ====================

func _check_step_frame(animation: String, frame: int) -> void:
	# Verificar si este frame tiene sonido de paso
	if not step_frames.has(animation):
		return
	
	if frame not in step_frames[animation]:
		return
	
	# Verificar intervalo mínimo
	var current_time = Time.get_ticks_msec() / 1000.0
	if current_time - last_step_time < min_step_interval:
		return
	
	last_step_time = current_time
	
	# Reproducir sonido
	_play_footstep()

# ==================== 🔊 REPRODUCCIÓN DE SONIDO ====================

func _play_footstep() -> void:
	var is_local = false
	
	
	if "is_local_player" in character:
		is_local = character.is_local_player
	
	#  PRIORIDAD LOCAL: Jugador local escucha sus propios pasos
	if is_local:
		# Sonido normal (sin atenuación espacial)
		AudioManager.play_sfx_random([
			"combat/shared/footstep_1",
			"combat/shared/footstep_2",
			"combat/shared/footstep_3"
		], base_volume)
	else:
		# Sonido espacial atenuado para otros jugadores
		AudioManager.play_sfx_at_position(
			_get_random_footstep(),
			character.global_position,
			base_volume - 3.0,  # Más bajo para otros
			"ally_attack",
			max_distance_others
		)

func _get_random_footstep() -> String:
	var footsteps = [
		"combat/shared/footstep_1",
		"combat/shared/footstep_2",
		"combat/shared/footstep_3"
	]
	return footsteps[randi() % footsteps.size()]

# ==================== 🛠️ API PÚBLICA ====================

func set_enabled(value: bool) -> void:
	enabled = value

func set_volume(volume_db: float) -> void:
	base_volume = volume_db

## Configurar frames custom de pasos
func set_step_frames(animation_name: String, frames: Array) -> void:
	step_frames[animation_name] = frames
