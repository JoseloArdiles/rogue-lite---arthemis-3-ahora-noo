extends Node
class_name EmoteSystem

## Sistema de emotes visuales para personajes
## Reproduce animaciones basadas en mensajes específicos

signal emote_played(emote_name: String)

@export var config: CommunicationConfig

var controlled_character: Character = null
var last_emote_time: float = 0.0

func _ready() -> void:
	if not config:
		push_warning("EmoteSystem: No config assigned")
		config = CommunicationConfig.new()
	
	add_to_group("emote_system")
	print("EmoteSystem initialized")

func set_controlled_character(character: Character) -> void:
	controlled_character = character
	print("EmoteSystem: Controlling ", character.name)

func try_play_emote(message: String) -> bool:
	if not config or not config.enable_emotes:
		return false
	
	if not controlled_character or not is_instance_valid(controlled_character):
		return false
	
	# Verificar cooldown
	var current_time = Time.get_ticks_msec() / 1000.0
	if current_time - last_emote_time < config.emote_cooldown:
		return false
	
	# Buscar emote correspondiente al mensaje
	if not config.emote_messages.has(message):
		return false
	
	var emote_name = config.emote_messages[message]
	play_emote(emote_name)
	
	last_emote_time = current_time
	return true

func play_emote(emote_name: String) -> void:
	if not controlled_character:
		return
	
	print("Playing emote: ", emote_name, " on ", controlled_character.name)
	
	match emote_name:
		"bow":
			_play_bow_emote()
		"celebrate":
			_play_celebrate_emote()
		"alert":
			_play_alert_emote()
		_:
			push_warning("Unknown emote: ", emote_name)
	
	emote_played.emit(emote_name)

func _play_bow_emote() -> void:
	# Animación de reverencia (inclinación hacia adelante)
	var original_rotation = controlled_character.rotation
	
	var tween = create_tween()
	tween.tween_property(controlled_character, "rotation", original_rotation + deg_to_rad(15), 0.3)
	tween.tween_property(controlled_character, "rotation", original_rotation, 0.3)

func _play_celebrate_emote() -> void:
	# Animación de celebración (pequeño salto)
	var original_pos = controlled_character.position
	
	var tween = create_tween()
	tween.tween_property(controlled_character, "position:y", original_pos.y - 20, 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(controlled_character, "position:y", original_pos.y, 0.2).set_ease(Tween.EASE_IN)

func _play_alert_emote() -> void:
	# Animación de alerta (shake horizontal)
	var original_pos = controlled_character.position
	
	var tween = create_tween()
	tween.tween_property(controlled_character, "position:x", original_pos.x + 5, 0.05)
	tween.tween_property(controlled_character, "position:x", original_pos.x - 5, 0.05)
	tween.tween_property(controlled_character, "position:x", original_pos.x + 5, 0.05)
	tween.tween_property(controlled_character, "position:x", original_pos.x, 0.05)
