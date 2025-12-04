extends BaseMenu

## Menú de selección de personaje

# Referencias
@onready var knight_button: Button = $"MenuContainer/CharactersContainer/Knight ⚔️"
@onready var archer_button: Button = $"MenuContainer/CharactersContainer/Archer 🏹"
@onready var cleric_button: Button = $"MenuContainer/CharactersContainer/Cleric ☕"

@onready var character_description: Label = $MenuContainer/InfoPanel/DescriptionLabel
@onready var confirm_button: Button = $MenuContainer/ActionButtons/ConfirmButton
@onready var back_button: Button = $MenuContainer/ActionButtons/BackButton

# Estado
var selected_character: int = -1

# Información de personajes
const CHARACTER_INFO = {
	PlayerManager.CharacterType.KNIGHT: {
		"name": "Knight",
		"description": "⚔️ Guerrero cuerpo a cuerpo\n\nAtaque: Alto\nVelocidad: Media\nRango: Corto\n\nIdeal para combate directo."
	},
	PlayerManager.CharacterType.ARCHER: {
		"name": "Archer",
		"description": "🏹 Atacante a distancia\n\nAtaque: Medio\nVelocidad: Alta\nRango: Largo\n\nIdeal para eliminar desde lejos."
	},
	PlayerManager.CharacterType.CLERIC: {
		"name": "Cleric",
		"description": "☕ Sanador del equipo\n\nAtaque: Bajo\nVelocidad: Media\nRango: Medio\n\nIdeal para mantener vivo al equipo."
	}
}

func _on_menu_ready() -> void:
	# Conectar señales
	knight_button.pressed.connect(func(): _select_character(PlayerManager.CharacterType.KNIGHT))
	archer_button.pressed.connect(func(): _select_character(PlayerManager.CharacterType.ARCHER))
	cleric_button.pressed.connect(func(): _select_character(PlayerManager.CharacterType.CLERIC))
	
	confirm_button.pressed.connect(_on_confirm_pressed)
	back_button.pressed.connect(_on_back_pressed)
	
	# Deshabilitar confirm hasta seleccionar
	confirm_button.disabled = true
	
	# Detectar modo usando GameState
	var mode = "SOLO"
	if GameState.is_multiplayer_mode():
		mode = "MULTIPLAYER"
	
	print("═══════════════════════════════════════")
	print("Character Selection loaded")
	print("  Mode: ", mode)
	print("  GameState mode: ", GameState._get_mode_name(GameState.get_mode()))
	print("  Has multiplayer peer: ", multiplayer.has_multiplayer_peer())
	print("═══════════════════════════════════════")

func _select_character(character_type: int) -> void:
	selected_character = character_type
	
	# Actualizar info
	var info = CHARACTER_INFO[character_type]
	if character_description:
		character_description.text = info["description"]
	
	# Habilitar confirm
	confirm_button.disabled = false
	
	# Highlight
	_reset_button_styles()
	_highlight_button(character_type)
	
	print("Character selected: ", info["name"])

func _reset_button_styles() -> void:
	knight_button.modulate = Color.WHITE
	archer_button.modulate = Color.WHITE
	cleric_button.modulate = Color.WHITE

func _highlight_button(character_type: int) -> void:
	var button: Button = null
	
	match character_type:
		PlayerManager.CharacterType.KNIGHT:
			button = knight_button
		PlayerManager.CharacterType.ARCHER:
			button = archer_button
		PlayerManager.CharacterType.CLERIC:
			button = cleric_button
	AudioManager.play_sfx("ui/character_select", -2.0)
	if button:
		button.modulate = Color(1.5, 1.5, 0.5)

func _on_confirm_pressed() -> void:
	if selected_character == -1:
		return
	AudioManager.play_ui_confirm()
	print("Confirming character selection...")
	
	# Guardar en PlayerManager
	if has_node("/root/PlayerManager"):
		PlayerManager.select_character(selected_character)
		print("Character saved: ", PlayerManager.get_character_name())
	else:
		push_error("PlayerManager not found!")
		return
	
	go_to_scene("party_composition")

func _on_back_pressed() -> void:
	print("═══════════════════════════════════════")
	print("Going back from character selection...")
	print("  GameState mode: ", GameState._get_mode_name(GameState.get_mode()))
	print("═══════════════════════════════════════")
	
	#  CORREGIDO: Usar GameState en lugar de multiplayer.has_multiplayer_peer()
	if GameState.is_multiplayer_mode():
		# En multiplayer, cerrar conexión y volver al lobby
		print("  → Returning to multiplayer lobby")
		
		if multiplayer.multiplayer_peer:
			print("  → Closing multiplayer peer")
			multiplayer.multiplayer_peer.close()
		
		go_to_scene("multiplayer_lobby")
	else:
		# En modo solo, volver al menú de modo de juego
		print("  → Returning to game mode menu")
		go_to_scene("game_mode_menu")
