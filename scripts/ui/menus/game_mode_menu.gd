extends BaseMenu

## MENÚ DE SELECCIÓN DE MODO - MEJORADO V2

# ==================== REFERENCIAS UI ====================

@onready var background: Panel = $Background
@onready var page_header: PanelContainer = $Header
@onready var back_button: Button = $Header/MarginContainer/HeaderRow/BackButton
@onready var modes_container: HBoxContainer = $MainContainer/ScrollContainer/ModesContainer

# ==================== CONFIGURACIÓN ====================

# Mapeo de tarjetas a mode_ids (se configurará automáticamente)
var mode_card_mapping: Dictionary = {}

# ==================== SETUP ====================

func _on_menu_ready() -> void:
	print("╔═══════════════════════════════════════╗")
	print("║  Game Mode Menu V3 Ready             ║")
	print("╚═══════════════════════════════════════╝")
	
	# Conectar botón de volver
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	
	# Configurar tarjetas de modos
	_setup_mode_cards()
	
	# Iniciar animaciones de ambiente
	_start_ambient_animations()
	
	# Animación de entrada
	_animate_entrance()

# ==================== CONFIGURACIÓN DE TARJETAS ====================

func _setup_mode_cards() -> void:
	"""Configura las tarjetas de modo que ya existen en la escena"""
	if not modes_container:
		push_error("ModesContainer not found!")
		return
	
	# Iterar sobre todas las tarjetas en ModesContainer
	for card in modes_container.get_children():
		if card is PanelContainer:
			_setup_single_card(card)
	
	print("  ├─ Configured ", mode_card_mapping.size(), " mode cards")

func _setup_single_card(card: PanelContainer) -> void:
	"""Configura una tarjeta individual"""
	# Obtener el mode_id desde el nombre del nodo (ej: "SoloModeCard" -> "solo")
	var mode_id = _extract_mode_id_from_name(card.name)
	
	if mode_id.is_empty():
		push_warning("Could not extract mode_id from card: ", card.name)
		return
	
	# Verificar que el modo esté registrado
	if not GameModeManager.has_mode(mode_id):
		push_warning("Mode not registered: ", mode_id)
		_disable_card(card, "Modo no disponible")
		return
	
	# Obtener config del modo
	var config = GameModeManager.get_mode_config(mode_id)
	
	# Actualizar datos de la tarjeta con la config
	_update_card_data(card, config)
	
	# Guardar mapeo
	mode_card_mapping[card] = mode_id
	
	# Configurar interactividad
	_setup_card_interactivity(card, config)

func _extract_mode_id_from_name(card_name: String) -> String:
	"""Extrae el mode_id del nombre del nodo"""
	# Convenciones:
	# "SoloModeCard" -> "solo"
	# "TeamAIModeCard" -> "team-ai"
	# "PvPAIModeCard" -> "pvp-ai"
	# "InfiniteModeCard" -> "infinite"
	# NOTA: Multiplayer se ha removido, se accede desde el menú principal
	
	var name_lower = card_name.to_lower()
	
	if "solo" in name_lower:
		return "solo"
	elif "teamai" in name_lower or "team_ai" in name_lower:
		return "team-ai"
	elif "pvpai" in name_lower or "pvp_ai" in name_lower:
		return "pvp-ai"
	elif "infinite" in name_lower:
		return "infinite"
	# Multiplayer ha sido removido de este menú
	
	return ""

func _update_card_data(card: PanelContainer, config: GameModeConfig) -> void:
	"""Actualiza los datos visuales de la tarjeta con la config"""
	# Las tarjetas ya tienen los datos hardcodeados en la escena,
	# pero aquí puedes sobrescribir si quieres sincronizar con el config
	
	# Ejemplo: actualizar color del header
	var header = card.get_node_or_null("VBox/Header")
	if header:
		var header_bg = header.get_node_or_null("HeaderBG")
		if header_bg is ColorRect:
			header_bg.color = config.mode_color

func _setup_card_interactivity(card: PanelContainer, config: GameModeConfig) -> void:
	"""Configura la interactividad de la tarjeta"""
	# Buscar el botón invisible de la tarjeta
	var button = _find_card_button(card)
	
	if not button:
		push_warning("Card button not found for: ", card.name)
		return
	
	# Verificar si se puede jugar
	if not config.can_be_played():
		button.disabled = true
		return
	
	# Conectar señales
	var mode_id = mode_card_mapping[card]
	button.pressed.connect(func(): _on_mode_selected(mode_id))
	
	# Efectos hover solo si está disponible
	button.mouse_entered.connect(func(): _on_card_hover(card, true))
	button.mouse_exited.connect(func(): _on_card_hover(card, false))

func _find_card_button(card: PanelContainer) -> Button:
	"""Encuentra el botón de interacción de la tarjeta"""
	# El botón debería estar como hijo directo del card
	for child in card.get_children():
		if child is Button:
			return child
	return null

func _disable_card(card: PanelContainer, _reason: String) -> void:
	"""Deshabilita una tarjeta con un mensaje"""
	var button = _find_card_button(card)
	if button:
		button.disabled = true
	
	# Cambiar estilo visual
	card.modulate = Color(0.7, 0.7, 0.7, 1.0)

# ==================== EFECTOS HOVER ====================

func _on_card_hover(card: PanelContainer, is_hovering: bool) -> void:
	card.pivot_offset = card.size / 2
	
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(true)
	
	if is_hovering:
		tween.tween_property(card, "scale", Vector2(1.05, 1.05), 0.3)
		if AudioManager:
			AudioManager.play_ui_hover()
	else:
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.3)

# ==================== ANIMACIONES ====================

func _start_ambient_animations() -> void:
	# Animaciones de decoraciones (si existen)
	if has_node("DecorationLayer/Decoration1"):
		_animate_floating_decoration($DecorationLayer/Decoration1, 0.0, 6.0)
	
	if has_node("DecorationLayer/Decoration2"):
		_animate_floating_decoration($DecorationLayer/Decoration2, 1.0, 7.0)

func _animate_floating_decoration(node: Control, delay: float, amplitude: float) -> void:
	var start_y = node.position.y
	
	await get_tree().create_timer(delay).timeout
	
	var tween = create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	tween.tween_property(node, "position:y", start_y - amplitude, 3.0)
	tween.tween_property(node, "position:y", start_y, 3.0)

func _animate_entrance() -> void:
	modulate.a = 0
	var main_tween = create_tween()
	main_tween.tween_property(self, "modulate:a", 1.0, 0.5)
	
	# Animar tarjetas
	var delay = 0.0
	for card in mode_card_mapping.keys():
		card.modulate.a = 0
		card.scale = Vector2(0.9, 0.9)
		card.pivot_offset = card.size / 2
		
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		tween.tween_property(card, "modulate:a", 1.0, 0.5).set_delay(delay)
		tween.parallel().tween_property(card, "scale", Vector2(1.0, 1.0), 0.5).set_delay(delay)
		
		delay += 0.15

# ==================== NAVEGACIÓN ====================

func _on_mode_selected(mode_id: String) -> void:
	print("╔═══════════════════════════════════════╗")
	print("  MODE SELECTED: ", mode_id)
	print("╚═══════════════════════════════════════╝")
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_confirm()
	
	# Activar modo en GameModeManager
	var success = GameModeManager.activate_mode(mode_id)
	
	if not success:
		print("  ❌ Failed to activate mode")
		return
	
	# Obtener siguiente escena del modo
	var next_scene = GameModeManager.get_next_scene_for_mode()
	
	if next_scene.is_empty():
		push_error("No next scene defined for mode: ", mode_id)
		return
	
	print("  → Next scene: ", next_scene)
	
	# Navegar
	go_to_scene(next_scene)

func _on_back_pressed() -> void:
	print("Returning to main menu...")
	
	# Resetear GameModeManager
	GameModeManager.reset()
	
	# Reproducir sonido
	if AudioManager:
		AudioManager.play_ui_back()
	
	go_to_scene("main_menu")
