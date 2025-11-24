extends CanvasLayer
class_name HUDManager

## Manager central del HUD y sistemas de comunicación
## Orquesta todos los subsistemas: overhead, chat, pings, emotes, etc.

# ==================== CONFIGURACIÓN ====================

@export var comm_config: CommunicationConfig

# ==================== REFERENCIAS A NODOS ====================

@onready var health_bar: HealthBar = $HealthBar
@onready var round_ui: Control = $RoundUI
@onready var communication_wheel: CommunicationWheel = $CommunicationWheel
@onready var message_display: MessageDisplay = $MessageDisplay

# ==================== SISTEMAS DE COMUNICACIÓN ====================

var chat_log: ChatLog
var ping_system: PingSystem
var contextual_messages: ContextualMessages
var emote_system: EmoteSystem

var active_character: Character = null
var quick_response_scene: PackedScene = preload("res://scenes/ui/communication/quick_response.tscn")

# ✨ NUEVO: Sistema de derribado
var downed_system: DownedSystem = null
var downed_indicator_label: Label = null

# ==================== SETUP ====================

func _ready() -> void:
	# Cargar configuración si no está asignada
	if not comm_config:
		var config_path = "res://resources/default_communication_config.tres"
		if ResourceLoader.exists(config_path):
			comm_config = load(config_path)
		else:
			comm_config = CommunicationConfig.new()
			push_warning("HUDManager: Using default CommunicationConfig")
	
	# Agregar al grupo para fácil acceso
	add_to_group("hud_manager")
	add_to_group("ui_layer")
	
	# Inicializar sistemas de comunicación
	_setup_communication_systems()
	
	#  NUEVO: Conectar a señal del main para recibir personaje spawneado
	var main_scene = get_tree().current_scene
	if main_scene and main_scene.has_signal("character_spawned"):
		main_scene.character_spawned.connect(_on_character_spawned)
		print("HUDManager: Listening for character spawn...")
	else:
		# Fallback: buscar inmediatamente
		call_deferred("_find_active_character")
	
	print("HUDManager initialized with config")
	
	# ✨ NUEVO: Buscar sistema de derribado
	downed_system = get_tree().get_first_node_in_group("downed_system")
	
	if downed_system:
		# Conectar señales
		downed_system.character_downed.connect(_on_character_downed)
		downed_system.character_revived.connect(_on_character_revived)
		downed_system.all_players_downed.connect(_on_all_players_downed)
		
		# Crear indicador de derribados en HUD
		if downed_system.config.show_downed_count_in_hud:
			_create_downed_indicator()
		
		print("HUDManager connected to DownedSystem")

func _setup_communication_systems() -> void:
	# Chat Log
	if comm_config.enable_chat_log:
		_create_chat_log()
	
	# Ping System
	if comm_config.enable_ping_system:
		_create_ping_system()
	
	# Contextual Messages
	if comm_config.enable_contextual_messages:
		_create_contextual_messages()
	
	# Emote System
	if comm_config.enable_emotes:
		_create_emote_system()

func _create_chat_log() -> void:
	chat_log = ChatLog.new()
	chat_log.config = comm_config
	add_child(chat_log)
	
	# Posicionar en esquina inferior izquierda
	chat_log.position = Vector2(10, get_viewport().get_visible_rect().size.y - 210)
	
	print("ChatLog created")

func _create_ping_system() -> void:
	ping_system = PingSystem.new()
	ping_system.config = comm_config
	add_child(ping_system)
	
	ping_system.ping_created.connect(_on_ping_created)
	
	print("PingSystem created")

func _create_contextual_messages() -> void:
	contextual_messages = ContextualMessages.new()
	contextual_messages.config = comm_config
	add_child(contextual_messages)
	
	contextual_messages.contextual_message_sent.connect(_on_contextual_message)
	
	print("ContextualMessages created")

func _create_emote_system() -> void:
	emote_system = EmoteSystem.new()
	emote_system.config = comm_config
	add_child(emote_system)
	
	emote_system.emote_played.connect(_on_emote_played)
	
	print("EmoteSystem created")

# ==================== CHARACTER SETUP ====================

##  NUEVO: Callback cuando spawne un personaje
func _on_character_spawned(character: Character) -> void:
	# Solo tomar el primer personaje local/controlable
	if active_character:
		return  # Ya tenemos uno
	
	# Verificar si es el personaje del jugador local
	if multiplayer.has_multiplayer_peer():
		var local_id = multiplayer.get_unique_id()
		if character.name == str(local_id):
			_set_active_character(character)
	else:
		# Single player: tomar el primer personaje que NO sea IA
		if not character.is_in_group("ai_character"):
			_set_active_character(character)

##  NUEVO: Configurar personaje activo
func _set_active_character(character: Character) -> void:
	active_character = character
	
	# Configurar todos los sistemas del personaje
	_setup_character_systems()
	
	print(" HUDManager: Active character set to ", active_character.name)

## Fallback: buscar personaje si no se recibió señal
func _find_active_character() -> void:
	# Si ya tenemos personaje, no buscar
	if active_character:
		return
	
	await get_tree().create_timer(0.5).timeout
	
	# CAMBIADO: Usar PlayerManager si está disponible
	if has_node("/root/PlayerManager"):
		var player_manager = get_node("/root/PlayerManager")
		active_character = player_manager.get_active_character()
	
	# Fallback: buscar manualmente
	if not active_character:
		if multiplayer.has_multiplayer_peer():
			var local_id = multiplayer.get_unique_id()
			active_character = get_node_or_null("/root/main/" + str(local_id))
			
			if not active_character:
				var characters = get_tree().get_nodes_in_group("playable_character")
				for c in characters:
					if c.name == str(local_id):
						active_character = c
						break
		else:
			# Modo single player - buscar cualquier personaje jugable NO IA
			var characters = get_tree().get_nodes_in_group("playable_character")
			for c in characters:
				if not c.is_in_group("ai_character"):
					active_character = c
					break
	
	if active_character:
		_set_active_character(active_character)
	else:
		push_error("HUDManager: No active character found")

func _setup_character_systems() -> void:
	# Health Bar
	if health_bar:
		health_bar.initialize(active_character)
		print("  → Health bar initialized for: ", active_character.name)
	
	# Communication Wheel
	_setup_communication_wheel()
	
	# Contextual Messages
	if contextual_messages:
		contextual_messages.set_monitored_character(active_character)
	
	# Emote System
	if emote_system:
		emote_system.set_controlled_character(active_character)

func _setup_communication_wheel() -> void:
	if not communication_wheel:
		print("Warning: CommunicationWheel not found")
		return
	
	if not active_character:
		print("Warning: No active character")
		return
	
	# Detectar tipo de personaje
	var char_type = "common"
	
	if active_character.has_method("get_character_type"):
		char_type = active_character.get_character_type()
	else:
		var char_name = active_character.name.to_lower()
		
		if active_character is Knight or char_name.contains("knight"):
			char_type = "player"
		elif active_character is Archer or char_name.contains("archer"):
			char_type = "archer"
		elif active_character is Cleric or char_name.contains("cleric"):
			char_type = "cleric"
	
	communication_wheel.set_character_type(char_type)
	print("  → Communication wheel set to type: ", char_type)
	
	# Conectar señal
	if communication_wheel.has_signal("message_sent"):
		if not communication_wheel.message_sent.is_connected(_on_message_sent):
			communication_wheel.message_sent.connect(_on_message_sent)

# ==================== PROCESS ====================

func _process(_delta: float) -> void:
	# ✨ NUEVO: Actualizar contador de derribados
	if downed_system and downed_indicator_label:
		_update_downed_indicator()

# ==================== MESSAGE HANDLING ====================

func _on_message_sent(message: String, character_type: String) -> void:
	if not active_character:
		return
	
	send_message(message, active_character.name, character_type, false)

func send_message(message: String, sender_name: String, character_type: String, is_contextual: bool = false) -> void:
	# 1. Mostrar en MessageDisplay (arriba)
	if message_display and message_display.has_method("display_message"):
		message_display.display_message(message, sender_name, character_type)
	
	# 2. Agregar al ChatLog (abajo izquierda)
	if chat_log and comm_config.enable_chat_log:
		chat_log.add_message(sender_name, message, character_type)
	
	# 3. Mostrar overhead indicator
	if active_character and comm_config.enable_overhead_messages and not is_contextual:
		var emoji = _get_emoji_for_message(message)
		active_character.show_overhead_message(emoji, character_type)
		
		# Sincronizar overhead con otros jugadores
		if multiplayer.has_multiplayer_peer():
			active_character.rpc("sync_overhead_message", emoji, character_type)
	
	# 4. Intentar reproducir emote
	if emote_system and comm_config.enable_emotes and not is_contextual:
		emote_system.try_play_emote(message)
	
	# 5. Sincronizar mensaje con otros jugadores
	if multiplayer.has_multiplayer_peer() and active_character:
		if active_character.has_method("sync_message"):
			active_character.rpc("sync_message", message, character_type, sender_name)
	
	print("Message sent: ", message, " by ", sender_name)

func receive_message(message: String, sender_name: String, character_type: String) -> void:
	# Mostrar en MessageDisplay
	if message_display and message_display.has_method("display_message"):
		message_display.display_message(message, sender_name, character_type)
	
	# Agregar al ChatLog
	if chat_log and comm_config.enable_chat_log:
		chat_log.add_message(sender_name, message, character_type)
	
	# Mostrar Quick Response
	if comm_config.enable_quick_responses:
		_show_quick_response(sender_name)

func _show_quick_response(responding_to: String) -> void:
	var quick_response = quick_response_scene.instantiate()
	quick_response.config = comm_config
	add_child(quick_response)
	
	# Posicionar en centro-inferior
	quick_response.position = Vector2(
		get_viewport().get_visible_rect().size.x / 2 - 50,
		get_viewport().get_visible_rect().size.y - 100
	)
	
	quick_response.set_responding_to(responding_to)
	quick_response.response_sent.connect(_on_quick_response_sent)

func _on_quick_response_sent(response: String) -> void:
	if not active_character:
		return
	
	var char_type = active_character.get_character_type()
	send_message(response, active_character.name, char_type, false)

# ==================== CALLBACKS ====================

func _on_ping_created(position: Vector2, player_name: String) -> void:
	print("Ping created by ", player_name, " at ", position)
	
	# Opcional: Mostrar mensaje en chat
	if chat_log:
		chat_log.add_message(player_name, "📍 Ping!", "common")

func _on_contextual_message(message: String, context: String) -> void:
	print("Contextual message: ", message, " (", context, ")")

func _on_emote_played(emote_name: String) -> void:
	print("Emote played: ", emote_name)

# ==================== HELPERS ====================

func _get_emoji_for_message(message: String) -> String:
	# Mapear mensajes a emojis
	if "Gracias" in message:
		return "🙏"
	elif "Buen trabajo" in message:
		return "👏"
	elif "Cuidado" in message:
		return "⚠️"
	elif "Sígueme" in message:
		return "👉"
	elif "cafecito" in message or "café" in message:
		return "☕"
	elif "Cubriendo" in message:
		return "🎯"
	elif "Enemigos" in message:
		return "⚔️"
	elif "Despejando" in message:
		return "🏹"
	elif "resuelvo" in message:
		return "🛡️"
	elif "Protejan" in message:
		return "💚"
	elif "Aguanten" in message:
		return "⚔️"
	elif "Vamos juntos" in message:
		return "🤝"
	elif "cargado" in message:
		return "☕"
	elif "sin café" in message:
		return "💔"
	elif "cobertura" in message:
		return "🆘"
	elif "cerca" in message:
		return "💚"
	else:
		return "💬"

func get_active_character() -> Character:
	return active_character

# ==================== ✨ SISTEMA DE DERRIBADO ====================

# ✨ NUEVO: Crear indicador de aliados derribados
func _create_downed_indicator() -> void:
	downed_indicator_label = Label.new()
	add_child(downed_indicator_label)
	
	# Posicionar en esquina superior derecha
	downed_indicator_label.position = Vector2(
		get_viewport().get_visible_rect().size.x - 250,
		10
	)
	downed_indicator_label.custom_minimum_size = Vector2(240, 40)
	
	# Estilo
	downed_indicator_label.add_theme_font_size_override("font_size", 18)
	downed_indicator_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	downed_indicator_label.add_theme_color_override("font_outline_color", Color.BLACK)
	downed_indicator_label.add_theme_constant_override("outline_size", 2)
	
	# Inicialmente oculto
	downed_indicator_label.visible = false

func _update_downed_indicator() -> void:
	if not downed_indicator_label:
		return
	
	var downed_count = downed_system.get_downed_count()
	
	if downed_count > 0:
		downed_indicator_label.visible = true
		downed_indicator_label.text = "💀 Aliados derribados: " + str(downed_count)
		
		# Parpadeo si está configurado
		if downed_system.config.blink_downed_healthbars:
			var blink = sin(Time.get_ticks_msec() / 1000.0 * downed_system.config.blink_speed * PI)
			downed_indicator_label.modulate.a = 0.5 + (blink * 0.5)
	else:
		downed_indicator_label.visible = false

# ✨ NUEVO: Callbacks de señales
func _on_character_downed(character: Character) -> void:
	print("HUD: ", character.name, " has been downed!")
	
	# Efecto visual/sonido (opcional)
	# Si tienes sistema de audio, reproducir sonido aquí

func _on_character_revived(character: Character) -> void:
	print("HUD: ", character.name, " has been revived!")
	
	# Efecto visual/sonido (opcional)

func _on_all_players_downed() -> void:
	print("HUD: All players downed!")
	
	# Mostrar mensaje de advertencia
	if message_display and message_display.has_method("display_message"):
		message_display.display_message(
			"¡TODO EL EQUIPO DERRIBADO!",
			"SISTEMA",
			"common"
		)
