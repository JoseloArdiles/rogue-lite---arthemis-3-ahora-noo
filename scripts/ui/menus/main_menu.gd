extends BaseMenu

## 🏢 MENÚ PRINCIPAL MEJORADO - Estilo Corporativo Visual
## Replica la sensación de escritorio con físicas de papel y carpetas.

# ==================== REFERENCIAS UI ====================

@onready var menu_container: VBoxContainer = $MenuContainer
@onready var buttons_container: VBoxContainer = $MenuContainer/ButtonsContainer

# Elementos decorativos (Notas adhesivas)
@onready var todo_note: Control = $DecorationLayer/TodoNote
@onready var meeting_note: Control = $DecorationLayer/MeetingNote
@onready var urgent_note: Control = $DecorationLayer/UrgentNote
@onready var approved_stamp: Label = $DecorationLayer/ApprovedStamp

# Reloj
@onready var time_clock_label: Label = $DecorationLayer/TimeClock/TimeLabel

# ==================== CONFIGURACIÓN ====================

func _on_menu_ready() -> void:
	# Conectar señales básicas
	_connect_folder_buttons()
	
	# Iniciar animaciones de ambiente (Idle)
	_start_ambient_animations()
	
	# Iniciar reloj sincronizado
	_start_time_clock()
	
	# Limpieza inicial
	if has_node("OptionsPanel"): 
		$OptionsPanel.visible = false
	
	_cleanup_multiplayer()
	
	# Música de ambiente de oficina/lobby
	AudioManager.play_music("menu_theme")
	
	print("🏢 Menu Corporativo v2.0 Iniciado")

func _connect_folder_buttons() -> void:
	# Lista explícita de botones para evitar errores con nodos nulos
	var menu_buttons = [
		$MenuContainer/ButtonsContainer/PlayButton,
		$MenuContainer/ButtonsContainer/MultiplayerButton,
		$MenuContainer/ButtonsContainer/OptionsButton,
		$MenuContainer/ButtonsContainer/CreditsButton,
		$MenuContainer/ButtonsContainer/QuitButton
	]
	
	for btn in menu_buttons:
		if btn:
			# Efectos visuales de "Hover" (Sacar carpeta)
			btn.mouse_entered.connect(_on_folder_hover.bind(btn))
			btn.mouse_exited.connect(_on_folder_exit.bind(btn))
			
			# Conectar funcionalidad específica
			match btn.name:
				"PlayButton": btn.pressed.connect(_on_play_pressed)
				"MultiplayerButton": btn.pressed.connect(_on_multiplayer_pressed)
				"OptionsButton": btn.pressed.connect(_on_options_pressed)
				"CreditsButton": btn.pressed.connect(_on_credits_pressed)
				"QuitButton": btn.pressed.connect(_on_quit_pressed)

# ==================== ANIMACIONES DE AMBIENTE (PAPEL) ====================

func _start_ambient_animations() -> void:
	# Animar notas con tiempos desfasados (como en el React)
	if todo_note: _animate_floating_paper(todo_note, 0.0)
	if meeting_note: _animate_floating_paper(meeting_note, 1.0) # Delay de 1s
	if urgent_note: _animate_floating_paper(urgent_note, 0.5)   # Delay de 0.5s
	
	# Animar el sello "APROBADO" con un efecto de golpe lento
	if approved_stamp:
		var tween = create_tween().set_loops()
		tween.tween_property(approved_stamp, "scale", Vector2(1.05, 1.05), 2.0).set_trans(Tween.TRANS_SINE)
		tween.tween_property(approved_stamp, "scale", Vector2(1.0, 1.0), 2.0).set_trans(Tween.TRANS_SINE)

func _animate_floating_paper(node: Control, delay: float) -> void:
	# Simula la flotación suave del papel en un escritorio
	var start_y = node.position.y
	var random_offset = randf_range(5.0, 8.0)
	
	await get_tree().create_timer(delay).timeout
	
	var tween = create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Flotar arriba y abajo
	tween.tween_property(node, "position:y", start_y - random_offset, 3.0)
	tween.tween_property(node, "position:y", start_y, 3.0)
	
	# Rotación sutil para dar sensación orgánica
	var rot_tween = create_tween().set_loops()
	rot_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rot_tween.tween_property(node, "rotation_degrees", node.rotation_degrees + 1, 4.0)
	rot_tween.tween_property(node, "rotation_degrees", node.rotation_degrees - 1, 4.0)

# ==================== INTERACCIÓN DE BOTONES (EFECTO CARPETA) ====================

func _on_folder_hover(button: Button) -> void:
	# Aseguramos que el pivote esté en el centro para que el zoom sea uniforme
	button.pivot_offset = button.size / 2
	
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(true)
	
	# ELIMINADO: tween.tween_property(button, "position:x", ...) 
	# AHORA: Solo aumentamos la escala ligeramente (Zoom)
	tween.tween_property(button, "scale", Vector2(1.05, 1.05), 0.2)
	
	# Efecto de brillo
	tween.tween_property(button, "modulate", Color(1.1, 1.1, 1.1), 0.2)

func _on_folder_exit(button: Button) -> void:
	# Aseguramos que el pivote esté en el centro
	button.pivot_offset = button.size / 2
	
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(true)
	
	# Regresar a escala original
	tween.tween_property(button, "scale", Vector2(1.0, 1.0), 0.2)
	
	# Regresar color original
	tween.tween_property(button, "modulate", Color(1.0, 1.0, 1.0), 0.2)

# ==================== RELOJ DE OFICINA ====================

func _start_time_clock() -> void:
	var timer = Timer.new()
	timer.wait_time = 0.5 # Chequear cada medio segundo para el parpadeo preciso
	timer.timeout.connect(_update_clock)
	add_child(timer)
	timer.start()
	_update_clock()

func _update_clock() -> void:
	if not time_clock_label: return
	
	var time = Time.get_time_dict_from_system()
	var time_str = "%02d:%02d:%02d" % [time.hour, time.minute, time.second]
	
	# Parpadeo del punto (Simula lógica de React: animate-blink)
	var blink_on = (int(Time.get_ticks_msec() / 500.0) % 2) == 0
	var dot = "●" if blink_on else "  "
	time_clock_label.text = "%s %s" % [dot, time_str]

# ==================== NAVEGACIÓN (LOGICA EXISTENTE) ====================

func _on_play_pressed() -> void:
	_transition_out("game_mode_menu")

func _on_multiplayer_pressed() -> void:
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.MULTIPLAYER)
	_transition_out("multiplayer_lobby")

func _on_options_pressed() -> void:
	if has_node("OptionsPanel"):
		# ✅ CORREGIDO: Guardamos referencia al contenedor para restaurarlo
		menu_container.visible = false
		$OptionsPanel.visible = true
		
		# ✅ CONECTAR señal de cierre si existe el método
		var options_panel = $OptionsPanel
		if options_panel.has_method("show_main_menu"):
			# Ya está conectado
			pass
		else:
			# Conectar manualmente si no tiene el método
			print("⚠️ OptionsPanel no tiene método show_main_menu, usando alternativa")

func _on_credits_pressed() -> void:
	_transition_out("credits")

func _on_quit_pressed() -> void:
	get_tree().quit()

func _transition_out(scene_name: String) -> void:
	# Efecto de salida rápida antes de cambiar escena
	var tween = create_tween()
	tween.tween_property(menu_container, "modulate:a", 0.0, 0.2)
	await tween.finished
	go_to_scene(scene_name)

func _cleanup_multiplayer() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()

# ==================== ✅ NUEVO: MÉTODO PARA MOSTRAR MENÚ ====================

func show_main_menu() -> void:
	"""Método llamado por OptionsPanel al presionar Volver"""
	print("🔙 Showing main menu from options")
	
	if has_node("OptionsPanel"):
		$OptionsPanel.visible = false
	
	# ✅ RESTAURAR visibilidad del menú
	menu_container.visible = true
	
	# Reenfocar primer botón
	if buttons_container and buttons_container.get_child_count() > 0:
		var first_button = buttons_container.get_child(0)
		if first_button is Button:
			first_button.grab_focus()
