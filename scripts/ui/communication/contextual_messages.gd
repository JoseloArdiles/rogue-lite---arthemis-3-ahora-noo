extends Node
class_name ContextualMessages

## Sistema de mensajes contextuales automáticos
## Envía mensajes basados en situaciones del juego

signal contextual_message_sent(message: String, context: String)

@export var config: CommunicationConfig

var last_low_hp_message_time: float = 0.0
var last_boss_message_time: float = 0.0
var last_enemy_swarm_message_time: float = 0.0

var monitored_character: Character = null

func _ready() -> void:
	if not config:
		push_warning("ContextualMessages: No config assigned")
		config = CommunicationConfig.new()
	
	add_to_group("contextual_messages")
	print("ContextualMessages initialized")

func set_monitored_character(character: Character) -> void:
	if monitored_character and is_instance_valid(monitored_character):
		# Desconectar señales anteriores
		if monitored_character.health_changed.is_connected(_on_health_changed):
			monitored_character.health_changed.disconnect(_on_health_changed)
	
	monitored_character = character
	
	if monitored_character:
		# Conectar señales
		if not monitored_character.health_changed.is_connected(_on_health_changed):
			monitored_character.health_changed.connect(_on_health_changed)
		
		print("ContextualMessages: Monitoring ", monitored_character.name)

func _process(_delta: float) -> void:
	if not config or not config.enable_contextual_messages:
		return
	
	if not monitored_character or not is_instance_valid(monitored_character):
		return
	
	# Verificar detección de boss
	if config.contextual_boss_detection:
		_check_boss_detection()
	
	# Verificar cantidad de enemigos
	_check_enemy_swarm()

func _on_health_changed(new_hp: int, max_hp: int) -> void:
	if not config or not config.enable_contextual_messages:
		return
	
	var hp_percent = float(new_hp) / float(max_hp)
	
	# HP bajo
	if hp_percent <= config.contextual_hp_threshold:
		var current_time = Time.get_ticks_msec() / 1000.0
		
		if current_time - last_low_hp_message_time >= config.contextual_cooldown:
			last_low_hp_message_time = current_time
			_send_contextual_message("¡Necesito curación!", "low_hp")

func _check_boss_detection() -> void:
	var bosses = get_tree().get_nodes_in_group("boss")
	
	if bosses.is_empty():
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	
	if current_time - last_boss_message_time >= config.contextual_cooldown:
		# Verificar si el boss está cerca
		for boss in bosses:
			if is_instance_valid(boss):
				var distance = monitored_character.global_position.distance_to(boss.global_position)
				
				if distance < 400:  # Rango de detección
					last_boss_message_time = current_time
					_send_contextual_message("¡Cuidado con el boss!", "boss_detected")
					break

func _check_enemy_swarm() -> void:
	var enemies = get_tree().get_nodes_in_group("enemies")
	
	var nearby_enemies = 0
	
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_dead:
			var distance = monitored_character.global_position.distance_to(enemy.global_position)
			if distance < 200:  # Radio de cercanía
				nearby_enemies += 1
	
	if nearby_enemies >= config.contextual_enemy_count_threshold:
		var current_time = Time.get_ticks_msec() / 1000.0
		
		if current_time - last_enemy_swarm_message_time >= config.contextual_cooldown:
			last_enemy_swarm_message_time = current_time
			_send_contextual_message("¡Muchos enemigos cerca!", "enemy_swarm")

func _send_contextual_message(message: String, context: String) -> void:
	if not monitored_character:
		return
	
	# Enviar mensaje a través del sistema de comunicación
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	if hud_manager and hud_manager.has_method("send_message"):
		var char_type = monitored_character.get_character_type()
		hud_manager.send_message(message, monitored_character.name, char_type, true)  # true = contextual
	
	# Emitir señal
	contextual_message_sent.emit(message, context)
	
	print("Contextual message sent: ", message, " (", context, ")")
