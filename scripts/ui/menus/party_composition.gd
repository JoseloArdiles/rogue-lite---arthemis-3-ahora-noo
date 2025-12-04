extends Control

## Pantalla de composición de equipo
## Permite agregar personajes IA antes de iniciar el juego

# Referencias UI
@onready var title_label: Label = $MenuContainer/TitleLabel
@onready var player_char_label: Label = $MenuContainer/PlayerCharacterContainer/PlayerCharLabel
@onready var ai_list_container: VBoxContainer = $MenuContainer/AICharactersContainer/AIList

# Botones de agregar IA
@onready var add_knight_button: Button = $MenuContainer/AddAIContainer/AddKnightButton
@onready var add_archer_button: Button = $MenuContainer/AddAIContainer/AddArcherButton
@onready var add_cleric_button: Button = $MenuContainer/AddAIContainer/AddClericButton

# Botones de acción
@onready var start_button: Button = $MenuContainer/ActionButtons/StartButton
@onready var back_button: Button = $MenuContainer/ActionButtons/BackButton

# Info
@onready var slots_label: Label = $MenuContainer/SlotsLabel

# Rutas de escenas (ya no se usan directamente, pero mantener por compatibilidad)
## Ruta a la escena principal del juego
@export var game_scene: String = "res://scenes/main.tscn"

## Ruta a la escena de selección de personajes
@export var character_selection_scene: String = "res://scenes/character_selection.tscn"

# Estado
var player_character_type: PlayerManager.CharacterType
var ai_slots: Dictionary = {
	"knight": 0,
	"archer": 0,
	"cleric": 0
}

func _ready() -> void:
	# Conectar señales
	if add_knight_button:
		add_knight_button.pressed.connect(_on_add_knight_pressed)
	if add_archer_button:
		add_archer_button.pressed.connect(_on_add_archer_pressed)
	if add_cleric_button:
		add_cleric_button.pressed.connect(_on_add_cleric_pressed)
	
	start_button.pressed.connect(_on_start_pressed)
	back_button.pressed.connect(_on_back_pressed)
	
	# Obtener personaje del jugador
	player_character_type = PlayerManager.get_selected_character()
	
	# Configurar UI
	setup_ui()
	update_slots_display()
	update_add_buttons()
	
	# Animación de entrada
	animate_entrance()
	_connect_button_sounds(add_knight_button)
	_connect_button_sounds(add_archer_button)
	_connect_button_sounds(add_cleric_button)
	_connect_button_sounds(start_button)
	_connect_button_sounds(back_button)	
	print("═══════════════════════════════════════")
	print("Party Composition Menu loaded")
	print("  Player character: ", PlayerManager.get_character_name())
	print("  GameState mode: ", GameState._get_mode_name(GameState.get_mode()))
	print("  Has multiplayer peer: ", multiplayer.has_multiplayer_peer())
	print("═══════════════════════════════════════")
func _connect_button_sounds(button: Button) -> void:
	if button:
		button.mouse_entered.connect(func():
			AudioManager.play_ui_hover()
		)
		button.pressed.connect(func():
			AudioManager.play_ui_click()
		)

func setup_ui() -> void:
	# Mostrar personaje del jugador
	if player_char_label:
		var char_name = PlayerManager.get_character_name()
		player_char_label.text = "Your Character: " + char_name
	
	# Título según modo usando GameState
	if title_label:
		if GameState.is_multiplayer_mode():
			title_label.text = "🌐 Configure Your AI Team"
		else:
			title_label.text = "⚔️ Choose Your Companions"

func _on_add_knight_pressed() -> void:
	try_add_ai_character(PlayerManager.CharacterType.KNIGHT, "Knight")

func _on_add_archer_pressed() -> void:
	try_add_ai_character(PlayerManager.CharacterType.ARCHER, "Archer")

func _on_add_cleric_pressed() -> void:
	try_add_ai_character(PlayerManager.CharacterType.CLERIC, "Cleric")

func try_add_ai_character(type: PlayerManager.CharacterType, type_name: String) -> void:
	# Verificar si se puede agregar
	if not AIPartyManager.can_add_ai_character():
		show_warning("Cannot add more AI characters!")
		return
	
	# En modo solo, no permitir el mismo tipo que el jugador
	if GameState.is_solo_mode():
		if type == player_character_type:
			show_warning("Cannot add AI of your own class in solo mode!")
			return
	
	# Agregar al manager
	if AIPartyManager.add_ai_character(type):
		# Actualizar UI local
		var type_str = type_name.to_lower()
		ai_slots[type_str] = ai_slots.get(type_str, 0) + 1
		
		add_ai_to_list(type_name)
		update_slots_display()
		update_add_buttons()
		
		print("Added AI ", type_name, " to party")
	else:
		show_warning("Failed to add AI character!")

func add_ai_to_list(type_name: String) -> void:
	if not ai_list_container:
		return
	
	# Crear entrada en la lista
	var entry = HBoxContainer.new()
	entry.custom_minimum_size = Vector2(300, 40)
	
	# Label con nombre
	var label = Label.new()
	label.text = "AI " + type_name
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_child(label)
	
	# Botón de remover
	var remove_button = Button.new()
	remove_button.text = "Remove"
	remove_button.custom_minimum_size = Vector2(80, 0)
	
	# Guardar tipo en metadata
	remove_button.set_meta("character_type", type_name)
	remove_button.pressed.connect(func(): _on_remove_ai_pressed(remove_button))
	
	entry.add_child(remove_button)
	
	# Agregar a la lista
	ai_list_container.add_child(entry)

func _on_remove_ai_pressed(button: Button) -> void:
	var type_name = button.get_meta("character_type") as String
	var type = PlayerManager.string_to_character_type(type_name)
	
	# Remover del manager
	if AIPartyManager.remove_ai_character(type):
		# Actualizar UI local
		var type_str = type_name.to_lower()
		ai_slots[type_str] = max(0, ai_slots.get(type_str, 0) - 1)
		
		# Remover de la lista UI
		var entry = button.get_parent()
		if entry:
			entry.queue_free()
		
		update_slots_display()
		update_add_buttons()
		
		print("Removed AI ", type_name, " from party")

func update_slots_display() -> void:
	if not slots_label:
		return
	
	var total_ai = AIPartyManager.get_total_ai_count()
	var max_ai = AIPartyManager.max_ai_characters_solo
	
	#   Usar GameState en lugar de multiplayer.has_multiplayer_peer()
	if GameState.is_multiplayer_mode():
		var human_players = 1  # Por defecto
		if multiplayer.has_multiplayer_peer():
			human_players = multiplayer.get_peers().size() + 1
		
		var max_total = AIPartyManager.max_total_characters_multiplayer
		slots_label.text = "Party: %d/%d (Humans: %d, AI: %d)" % [
			human_players + total_ai,
			max_total,
			human_players,
			total_ai
		]
	else:
		slots_label.text = "AI Companions: %d/%d" % [total_ai, max_ai]

func update_add_buttons() -> void:
	var can_add = AIPartyManager.can_add_ai_character()
	
	# Habilitar/deshabilitar botones según disponibilidad
	if add_knight_button:
		add_knight_button.disabled = not can_add
		
		# En modo solo, deshabilitar si es el mismo tipo que el jugador
		if GameState.is_solo_mode():
			if player_character_type == PlayerManager.CharacterType.KNIGHT:
				add_knight_button.disabled = true
				add_knight_button.text = "Knight (Your Class)"
	
	if add_archer_button:
		add_archer_button.disabled = not can_add
		
		if GameState.is_solo_mode():
			if player_character_type == PlayerManager.CharacterType.ARCHER:
				add_archer_button.disabled = true
				add_archer_button.text = "Archer (Your Class)"
	
	if add_cleric_button:
		add_cleric_button.disabled = not can_add
		
		if GameState.is_solo_mode():
			if player_character_type == PlayerManager.CharacterType.CLERIC:
				add_cleric_button.disabled = true
				add_cleric_button.text = "Cleric (Your Class)"

func _on_start_pressed() -> void:
	print("═══════════════════════════════════════")
	print("Starting game with party composition:")
	print("  Player: ", PlayerManager.get_character_name())
	print("  AI: ", AIPartyManager.get_composition())
	print("  Mode: ", GameState._get_mode_name(GameState.get_mode()))
	print("═══════════════════════════════════════")
	
	# Animación de salida
	animate_exit()
	
	await get_tree().create_timer(0.3).timeout
	
	# ✅ CORREGIDO: Usar SceneManager en lugar de cambio directo
	SceneManager.change_to("game")

func _on_back_pressed() -> void:
	print("═══════════════════════════════════════")
	print("Going back from party composition...")
	print("  GameState mode: ", GameState._get_mode_name(GameState.get_mode()))
	print("═══════════════════════════════════════")
	
	# Resetear composición
	AIPartyManager.reset_composition()
	
	# Animación de salida
	animate_exit()
	
	await get_tree().create_timer(0.3).timeout
	
	# ✅ CORREGIDO: Usar SceneManager
	SceneManager.change_to("character_selection")

func show_warning(message: String) -> void:
	print("WARNING: ", message)
	
	# Opcional: Crear un popup o label temporal
	if title_label:
		var original_text = title_label.text
		var original_color = title_label.modulate
		
		title_label.text = "⚠️ " + message
		title_label.modulate = Color.ORANGE_RED
		
		await get_tree().create_timer(2.0).timeout
		
		title_label.text = original_text
		title_label.modulate = original_color

func animate_entrance() -> void:
	modulate.a = 0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.5)

func animate_exit() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
