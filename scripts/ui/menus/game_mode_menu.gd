extends BaseMenu

## Menú de selección de modo de juego

# Referencias a botones
@onready var solo_button: Button = $MenuContainer/ButtonsContainer/SoloButton
@onready var multiplayer_button: Button = $MenuContainer/ButtonsContainer/MultiplayerButton
@onready var back_button: Button = $MenuContainer/ButtonsContainer/BackButton

func _on_menu_ready() -> void:
	print("═══════════════════════════════════════")
	print("Game Mode Menu loaded")
	print("  GameState mode: ", GameState._get_mode_name(GameState.get_mode()))
	print("  Has multiplayer peer: ", multiplayer.has_multiplayer_peer())
	print("═══════════════════════════════════════")
	
	#  VERIFICACIÓN EXTRA: Si hay desincronización, limpiar
	if multiplayer.has_multiplayer_peer() and GameState.get_mode() != GameState.GameMode.MULTIPLAYER:
		push_warning("⚠️ Found orphaned multiplayer peer! Cleaning up...")
		multiplayer.multiplayer_peer.close()
		await get_tree().process_frame
		multiplayer.multiplayer_peer = null
	
	# Resetear estado
	if has_node("/root/GameState"):
		GameState.reset()
	
	# Asegurar que no hay multiplayer
	if multiplayer.multiplayer_peer:
		print("⚠️ Found multiplayer peer in game mode menu, closing")
		multiplayer.multiplayer_peer.close()
		await get_tree().process_frame
		multiplayer.multiplayer_peer = null
	
	# Conectar señales
	solo_button.pressed.connect(_on_solo_pressed)
	multiplayer_button.pressed.connect(_on_multiplayer_pressed)
	back_button.pressed.connect(_on_back_pressed)
	
	print("  → Game Mode Menu ready (cleaned)")

func _on_solo_pressed() -> void:
	print("═══════════════════════════════════════")
	print("SOLO MODE selected")
	print("═══════════════════════════════════════")
	
	# Establecer modo SOLO
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.SOLO_PLAYER)
	
	# Asegurar que no hay conexión multiplayer
	if multiplayer.multiplayer_peer:
		print("  → Closing any existing multiplayer connection")
		multiplayer.multiplayer_peer.close()
	
	go_to_scene("character_selection")

func _on_multiplayer_pressed() -> void:
	print("═══════════════════════════════════════")
	print("MULTIPLAYER MODE selected")
	print("═══════════════════════════════════════")
	
	# Establecer modo MULTIPLAYER
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.MULTIPLAYER)
	
	go_to_scene("multiplayer_lobby")

func _on_back_pressed() -> void:
	print("Returning to main menu...")
	
	# Resetear estado
	if has_node("/root/GameState"):
		GameState.reset()
	
	go_to_scene("main_menu")
