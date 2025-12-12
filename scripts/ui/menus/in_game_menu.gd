extends CanvasLayer
class_name InGameMenu

## 🎮 MENÚ IN-GAME MEJORADO - Estilo corporativo con estadísticas
## ✨ Diseño inspirado en interfaz de papel/documentos corporativos

# ==================== REFERENCIAS UI ====================

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var menu_panel: Panel = $MenuPanel

# Header
@onready var header_container: PanelContainer = $MenuPanel/MainContainer/HeaderContainer
@onready var pause_icon_label: Label = $MenuPanel/MainContainer/HeaderContainer/HeaderContent/IconContainer/PauseIcon
@onready var title_label: Label = $MenuPanel/MainContainer/HeaderContainer/HeaderContent/TitleContainer/TitleLabel
@onready var subtitle_label: Label = $MenuPanel/MainContainer/HeaderContainer/HeaderContent/TitleContainer/SubtitleLabel

# Stats
@onready var stats_container: PanelContainer = $MenuPanel/MainContainer/StatsContainer
@onready var floor_value: Label = $MenuPanel/MainContainer/StatsContainer/StatsGrid/FloorStat/ValueLabel
@onready var tasks_value: Label = $MenuPanel/MainContainer/StatsContainer/StatsGrid/TasksStat/ValueLabel

# Botones
@onready var resume_button: Button = $MenuPanel/MainContainer/ButtonsContainer/ResumeButton
@onready var options_button: Button = $MenuPanel/MainContainer/ButtonsContainer/OptionsButton
@onready var main_menu_button: Button = $MenuPanel/MainContainer/ButtonsContainer/MainMenuButton
@onready var quit_button: Button = $MenuPanel/MainContainer/ButtonsContainer/QuitButton

# Footer (opcionales)
@onready var volume_button: Button = get_node_or_null("MenuPanel/MainContainer/FooterContainer/FooterButtons/VolumeButton")
@onready var help_button: Button = get_node_or_null("MenuPanel/MainContainer/FooterContainer/FooterButtons/HelpButton")

# Sticky Note
@onready var sticky_note: StickyNote = $MenuPanel/StickyNote

# Opciones
@onready var options_panel: Panel = $OptionsPanel

# ==================== CONFIGURACIÓN ====================

@export var animation_duration: float = 0.2

# ==================== ESTADO ====================

var is_menu_open: bool = false
var is_options_open: bool = false
var should_pause_game: bool = true

# Referencias del juego
var round_manager: RoundManager = null
var enemy_manager: Node = null

# ==================== SETUP ====================

func _ready() -> void:
	# ✅ CRÍTICO: Procesar siempre, incluso cuando el juego está pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Ocultar por defecto
	visible = false
	
	# Conectar señales de botones
	_connect_button_signals()
	
	# Determinar si debemos pausar según el modo
	_determine_pause_behavior()
	
	# Obtener referencias del juego
	_setup_game_references()
	
	print("✅ InGameMenu V2 initialized (Pause enabled: ", should_pause_game, ")")

func _connect_button_signals() -> void:
	resume_button.pressed.connect(_on_resume_pressed)
	options_button.pressed.connect(_on_options_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
	# Botones opcionales del footer
	if volume_button:
		volume_button.pressed.connect(_on_volume_pressed)
	if help_button:
		help_button.pressed.connect(_on_help_pressed)

func _determine_pause_behavior() -> void:
	# 🎯 DECISIÓN: Pausar solo en modo single player
	if multiplayer.has_multiplayer_peer():
		should_pause_game = false
		if subtitle_label:
			subtitle_label.text = "Menú Abierto (Juego en curso)"
		print("  → Multiplayer mode: Pause DISABLED")
	else:
		should_pause_game = true
		if subtitle_label:
			subtitle_label.text = "El tiempo no espera a nadie... excepto ahora"
		print("  → Single player mode: Pause ENABLED")

func _setup_game_references() -> void:
	# Esperar un frame para asegurar que el árbol esté completamente cargado
	await get_tree().process_frame
	
	# Buscar RoundManager
	round_manager = get_tree().get_first_node_in_group("round_manager")
	if not round_manager:
		# Buscar en la escena principal
		var main_scene = get_tree().current_scene
		if main_scene:
			round_manager = main_scene.get_node_or_null("RoundManager")
	
	if round_manager:
		print("  ✅ RoundManager found")
	else:
		push_warning("  ⚠️ RoundManager not found")
	
	# Buscar EnemyManager o sistema de enemigos
	enemy_manager = get_tree().get_first_node_in_group("enemy_manager")
	if enemy_manager:
		print("  ✅ EnemyManager found")
	else:
		print("  ℹ️ EnemyManager not found (will count enemies manually)")

# ==================== INPUT ====================

func _input(event: InputEvent) -> void:
	# Detectar ESC para abrir/cerrar menú
	if event.is_action_pressed("pause"):
		if is_options_open:
			close_options()
		elif is_menu_open:
			close_menu()
		else:
			open_menu()
		
		# Consumir el evento
		get_viewport().set_input_as_handled()

# ==================== ABRIR/CERRAR MENÚ ====================

func open_menu() -> void:
	if is_menu_open:
		return
	
	print("═══════════════════════════════════════")
	print("📂 Opening In-Game Menu")
	print("  Pause enabled: ", should_pause_game)
	print("═══════════════════════════════════════")
	
	is_menu_open = true
	visible = true
	
	# Actualizar estadísticas
	_update_stats()
	
	# 🎯 Pausar solo si estamos en single player
	if should_pause_game:
		get_tree().paused = true
		print("  ⏸️ Game PAUSED")
	else:
		print("  ▶️ Game RUNNING (multiplayer)")
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_click()
	
	# Enfocar primer botón
	resume_button.grab_focus()
	
	# Animación de entrada
	animate_entrance()
	
	# Mostrar sticky note con animación
	if sticky_note:
		sticky_note.show_animated(0.4)

func close_menu() -> void:
	if not is_menu_open:
		return
	
	print("═══════════════════════════════════════")
	print("📁 Closing In-Game Menu")
	print("═══════════════════════════════════════")
	
	is_menu_open = false
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_back()
	
	# Ocultar sticky note
	if sticky_note:
		sticky_note.hide_animated(0.2)
	
	# Animación de salida
	await animate_exit()
	
	visible = false
	
	# 🎯 Despausar solo si habíamos pausado
	if should_pause_game:
		get_tree().paused = false
		print("  ▶️ Game RESUMED")

# ==================== ESTADÍSTICAS ====================

func _update_stats() -> void:
	# Actualizar PISO (ronda actual)
	if round_manager:
		var current_round = round_manager.current_round
		if floor_value:
			floor_value.text = str(current_round)
	else:
		if floor_value:
			floor_value.text = "?"
	
	# Actualizar TAREAS COMPLETADAS (enemigos eliminados)
	var enemies_killed = _get_enemies_killed()
	if tasks_value:
		tasks_value.text = str(enemies_killed)

func _get_enemies_killed() -> int:
	# Opción 1: Si hay un EnemyManager con contador
	if enemy_manager and enemy_manager.has_method("get_enemies_killed"):
		return enemy_manager.get_enemies_killed()
	
	# Opción 2: Si hay un RoundManager con contador
	if round_manager and round_manager.has_method("get_total_enemies_killed"):
		return round_manager.get_total_enemies_killed()
	
	# Opción 3: Contar manualmente enemigos muertos
	var killed_count = 0
	var enemies = get_tree().get_nodes_in_group("enemy")
	
	for enemy in enemies:
		if enemy.has_method("is_alive") and not enemy.is_alive():
			killed_count += 1
	
	return killed_count

# ==================== OPCIONES ====================

func open_options() -> void:
	if is_options_open:
		return
	
	print("⚙️ Opening options...")
	
	is_options_open = true
	menu_panel.visible = false
	if options_panel:
		options_panel.visible = true
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_click()

func close_options() -> void:
	if not is_options_open:
		return
	
	print("⚙️ Closing options...")
	
	is_options_open = false
	if options_panel:
		options_panel.visible = false
	menu_panel.visible = true
	
	# Enfocar botón de opciones
	resume_button.grab_focus()
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_back()

# ==================== CALLBACKS DE BOTONES ====================

func _on_resume_pressed() -> void:
	print("▶️ Resume button pressed")
	close_menu()

func _on_options_pressed() -> void:
	print("⚙️ Options button pressed")
	open_options()

func _on_main_menu_pressed() -> void:
	print("🏠 Main menu button pressed")
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_confirm()
	
	# Animación de salida
	await animate_exit()
	
	# 🔴 IMPORTANTE: Despausar antes de cambiar de escena
	get_tree().paused = false
	
	# Limpiar estado del juego
	_cleanup_game_state()
	
	# Cambiar al menú principal usando SceneManager
	if has_node("/root/SceneManager"):
		SceneManager.return_to_main_menu()
	else:
		get_tree().change_scene_to_file("res://scenes/ui/menus/main_menu.tscn")

func _on_quit_pressed() -> void:
	print("🚪 Quit button pressed")
	
	# Confirmación (opcional)
	# TODO: Añadir diálogo de confirmación
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_confirm()
	
	# Animación de salida
	await animate_exit()
	
	# Despausar
	get_tree().paused = false
	
	# Limpiar
	_cleanup_game_state()
	
	# Salir del juego
	get_tree().quit()

func _on_volume_pressed() -> void:
	print("🔊 Volume button pressed")
	
	# TODO: Toggle mute o abrir submenu de volumen
	var is_muted = AudioServer.is_bus_mute(AudioServer.get_bus_index("Master"))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not is_muted)
	
	# Cambiar ícono del botón
	if volume_button:
		volume_button.text = "🔇" if not is_muted else "🔊"
	
	if AudioManager:
		AudioManager.play_ui_click()

func _on_help_pressed() -> void:
	print("❓ Help button pressed")
	
	# TODO: Mostrar pantalla de ayuda/controles
	if AudioManager:
		AudioManager.play_ui_click()

# ==================== LIMPIEZA ====================

func _cleanup_game_state() -> void:
	print("🧹 Cleaning up game state...")
	
	# Limpiar conexión multiplayer
	if multiplayer.multiplayer_peer:
		print("  → Closing multiplayer connection")
		multiplayer.multiplayer_peer.close()
	
	# Resetear GameState
	if has_node("/root/GameState"):
		GameState.reset()
	
	# Resetear AIPartyManager
	if has_node("/root/AIPartyManager"):
		AIPartyManager.reset_composition()
	
	print("  ✅ Cleanup complete")

# ==================== ANIMACIONES ====================

func animate_entrance() -> void:
	# Fade in del overlay
	dim_overlay.modulate.a = 0
	menu_panel.modulate.a = 0
	menu_panel.scale = Vector2(0.95, 0.95)
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Overlay
	tween.tween_property(dim_overlay, "modulate:a", 1.0, animation_duration)
	
	# Panel
	tween.tween_property(menu_panel, "modulate:a", 1.0, animation_duration)
	tween.tween_property(menu_panel, "scale", Vector2(1.0, 1.0), animation_duration * 1.5) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)

func animate_exit() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Overlay
	tween.tween_property(dim_overlay, "modulate:a", 0.0, animation_duration)
	
	# Panel
	tween.tween_property(menu_panel, "modulate:a", 0.0, animation_duration)
	tween.tween_property(menu_panel, "scale", Vector2(0.95, 0.95), animation_duration)
	
	await tween.finished

# ==================== HELPERS ====================

## Método público para verificar si el menú está abierto
func is_open() -> bool:
	return is_menu_open

## Método público para forzar cierre (útil para eventos externos)
func force_close() -> void:
	if is_menu_open:
		close_menu()
