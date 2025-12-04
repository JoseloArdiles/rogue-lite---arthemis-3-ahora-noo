extends BaseMenu

## Menú principal del juego

# Referencias a botones
@onready var play_button: Button = $MenuContainer/ButtonsContainer/PlayButton
@onready var options_button: Button = $MenuContainer/ButtonsContainer/OptionsButton
@onready var quit_button: Button = $MenuContainer/ButtonsContainer/QuitButton

# Paneles
@onready var main_panel: VBoxContainer = $MenuContainer
@onready var options_panel: Panel = $OptionsPanel

func _on_menu_ready() -> void:
	# Conectar señales de botones
	play_button.pressed.connect(_on_play_pressed)
	options_button.pressed.connect(_on_options_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
	# Ocultar opciones
	if options_panel:
		options_panel.visible = false
	
	# Limpiar multiplayer residual
	_cleanup_multiplayer()
	AudioManager.play_music("menu_theme")
	print("Main Menu ready")

func _cleanup_multiplayer() -> void:
	if multiplayer.multiplayer_peer:
		print("⚠️ Cleaning up residual multiplayer connection")
		multiplayer.multiplayer_peer.close()
		await get_tree().process_frame

func _on_play_pressed() -> void:
	print("Opening game mode selection...")
	
	# Asegurar que no hay conexión multiplayer
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	
	go_to_scene("game_mode_menu")

func _on_options_pressed() -> void:
	print("Opening options...")
	main_panel.visible = false
	if options_panel:
		options_panel.visible = true

func _on_quit_pressed() -> void:
	print("Quitting game...")
	
	# Limpiar multiplayer
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	
	if enable_exit_animation:
		await animate_exit()
	
	get_tree().quit()

func show_main_menu() -> void:
	main_panel.visible = true
	if options_panel:
		options_panel.visible = false
	if play_button:
		play_button.grab_focus()
