extends CanvasLayer
class_name InGameMenu

## 🎮 MENÚ IN-GAME - Con pausa en single player, sin pausa en multiplayer

# ==================== REFERENCIAS UI ====================

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var menu_panel: Panel = $MenuPanel
@onready var paused_status_label: Label = $MenuPanel/MainContainer/PausedStatusLabel
@onready var resume_button: Button = $MenuPanel/MainContainer/ButtonsContainer/ResumeButton
@onready var options_button: Button = $MenuPanel/MainContainer/ButtonsContainer/OptionsButton
@onready var main_menu_button: Button = $MenuPanel/MainContainer/ButtonsContainer/MainMenuButton
@onready var options_panel: Panel = $OptionsPanel

# ==================== CONFIGURACIÓN ====================

@export var animation_duration: float = 0.2

# ==================== ESTADO ====================

var is_menu_open: bool = false
var is_options_open: bool = false
var should_pause_game: bool = true  # Se determina según el modo

# ==================== SETUP ====================

func _ready() -> void:
	# ✅ CRÍTICO: Procesar siempre, incluso cuando el juego está pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Ocultar por defecto
	visible = false
	
	# Conectar señales de botones
	resume_button.pressed.connect(_on_resume_pressed)
	options_button.pressed.connect(_on_options_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	
	# Determinar si debemos pausar según el modo de juego
	_determine_pause_behavior()
	
	print("✅ InGameMenu initialized (Pause enabled: ", should_pause_game, ")")

func _determine_pause_behavior() -> void:
	# 🎯 DECISIÓN: Pausar solo en modo single player
	if multiplayer.has_multiplayer_peer():
		should_pause_game = false
		paused_status_label.text = "Menu Abierto (Juego en curso)"
		print("  → Multiplayer mode: Pause DISABLED")
	else:
		should_pause_game = true
		paused_status_label.text = "Juego Pausado"
		print("  → Single player mode: Pause ENABLED")

# ==================== INPUT ====================

func _input(event: InputEvent) -> void:
	# Detectar ESC para abrir/cerrar menú
	if event.is_action_pressed("pause"):
		if is_options_open:
			# Si estamos en opciones, volver al menú principal
			close_options()
		elif is_menu_open:
			# Si el menú está abierto, cerrarlo (reanudar)
			close_menu()
		else:
			# Si está cerrado, abrirlo
			open_menu()
		
		# Consumir el evento para que no se propague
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
	
	# Animación de salida
	await animate_exit()
	
	visible = false
	
	# 🎯 Despausar solo si habíamos pausado
	if should_pause_game:
		get_tree().paused = false
		print("  ▶️ Game RESUMED")

# ==================== OPCIONES ====================

func open_options() -> void:
	if is_options_open:
		return
	
	print("⚙️ Opening options...")
	
	is_options_open = true
	menu_panel.visible = false
	options_panel.visible = true
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_click()

func close_options() -> void:
	if not is_options_open:
		return
	
	print("⚙️ Closing options...")
	
	is_options_open = false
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
		# Fallback
		get_tree().change_scene_to_file("res://scenes/ui/menus/main_menu.tscn")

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
	menu_panel.scale = Vector2(0.9, 0.9)
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Overlay
	tween.tween_property(dim_overlay, "modulate:a", 1.0, animation_duration)
	
	# Panel
	tween.tween_property(menu_panel, "modulate:a", 1.0, animation_duration)
	tween.tween_property(menu_panel, "scale", Vector2(1.0, 1.0), animation_duration) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)

func animate_exit() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Overlay
	tween.tween_property(dim_overlay, "modulate:a", 0.0, animation_duration)
	
	# Panel
	tween.tween_property(menu_panel, "modulate:a", 0.0, animation_duration)
	tween.tween_property(menu_panel, "scale", Vector2(0.9, 0.9), animation_duration)
	
	await tween.finished

# ==================== HELPERS ====================

## Método público para verificar si el menú está abierto
func is_open() -> bool:
	return is_menu_open

## Método público para forzar cierre (útil para eventos externos)
func force_close() -> void:
	if is_menu_open:
		close_menu()
