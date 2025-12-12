extends Control

## 🤖 ASIGNACIÓN DE PERSONAL IA - Estilo Corporativo Visual Mejorado

# ==================== REFERENCIAS UI ====================

@onready var background: Panel = $Background
@onready var wood_texture: ColorRect = $Background/WoodTexture

# Header
@onready var page_header: PanelContainer = $Header
@onready var back_button: Button = $Header/MarginContainer/HeaderRow/BackButton
@onready var page_title_label: Label = $Header/MarginContainer/HeaderRow/TitleContainer/TitleLabel
@onready var page_subtitle_label: Label = $Header/MarginContainer/HeaderRow/TitleContainer/SubtitleLabel

# Panel izquierdo - Lista de compañeros
@onready var companions_panel: PanelContainer = $MainContainer/ContentSplit/CompanionsPanel
@onready var companions_count_label: Label = $MainContainer/ContentSplit/CompanionsPanel/MarginContainer/VBoxContainer/HeaderRow/CountLabel
@onready var companions_grid: GridContainer = $MainContainer/ContentSplit/CompanionsPanel/MarginContainer/VBoxContainer/ScrollContainer/CompanionsGrid

# Panel derecho - Equipo actual
@onready var team_panel: PanelContainer = $MainContainer/ContentSplit/TeamPanel
@onready var player_card: PanelContainer = $MainContainer/ContentSplit/TeamPanel/MarginContainer/VBoxContainer/PlayerCard
@onready var player_avatar: Label = $MainContainer/ContentSplit/TeamPanel/MarginContainer/VBoxContainer/PlayerCard/MarginContainer/HBoxContainer/AvatarPanel/AvatarLabel
@onready var player_name_label: Label = $MainContainer/ContentSplit/TeamPanel/MarginContainer/VBoxContainer/PlayerCard/MarginContainer/HBoxContainer/InfoVBox/NameLabel
@onready var player_class_label: Label = $MainContainer/ContentSplit/TeamPanel/MarginContainer/VBoxContainer/PlayerCard/MarginContainer/HBoxContainer/InfoVBox/ClassLabel

@onready var slots_container: VBoxContainer = $MainContainer/ContentSplit/TeamPanel/MarginContainer/VBoxContainer/SlotsContainer
@onready var info_panel: PanelContainer = $MainContainer/ContentSplit/TeamPanel/MarginContainer/VBoxContainer/InfoPanel
@onready var confirm_button: Button = $MainContainer/ContentSplit/TeamPanel/MarginContainer/VBoxContainer/ConfirmButton

# Decoraciones
@onready var decoration_1: ColorRect = $DecorationLayer/Decoration1
@onready var decoration_2: ColorRect = $DecorationLayer/Decoration2

# ==================== ESTADO ====================

var player_character_type: PlayerManager.CharacterType
var selected_companions: Array[String] = []  # Array de type_keys
var companion_cards: Dictionary = {}  # { type_key: PanelContainer }
var slot_nodes: Array[PanelContainer] = []

var max_companions: int = 2  # Se obtiene de AIPartyManager

# ==================== SETUP ====================

func _ready() -> void:
	# Conectar señales
	back_button.pressed.connect(_on_back_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)
	
	# Obtener límite de compañeros
	max_companions = AIPartyManager.max_ai_characters_solo
	
	# Obtener personaje del jugador
	player_character_type = PlayerManager.get_selected_character()
	
	# Configurar UI
	_setup_player_card()
	_update_count_label()
	
	# Generar tarjetas de compañeros
	_generate_companion_cards()
	
	# Generar slots de equipo
	_generate_team_slots()
	
	# Iniciar animaciones
	_start_ambient_animations()
	_animate_entrance()
	
	print("🤖 AI Companion Select loaded")
	print("  Max companions: ", max_companions)

# ==================== PLAYER CARD ====================

func _setup_player_card() -> void:
	var char_name = PlayerManager.get_character_name()
	var char_data = _get_player_character_data()
	
	player_avatar.text = char_data.avatar
	player_name_label.text = "Tú (Líder)"
	player_class_label.text = char_name

func _get_player_character_data() -> Dictionary:
	match player_character_type:
		PlayerManager.CharacterType.KNIGHT:
			return {"avatar": "🛡️", "name": "Knight"}
		PlayerManager.CharacterType.ARCHER:
			return {"avatar": "🏹", "name": "Archer"}
		PlayerManager.CharacterType.CLERIC:
			return {"avatar": "✨", "name": "Cleric"}
		_:
			return {"avatar": "👤", "name": "Unknown"}

# ==================== GENERACIÓN DE TARJETAS ====================

func _generate_companion_cards() -> void:
	# Limpiar grid
	for child in companions_grid.get_children():
		child.queue_free()
	companion_cards.clear()
	
	# Obtener compañeros disponibles
	var companions = AIPartyManager.get_available_companions()
	
	for companion in companions:
		var card = _create_companion_card(companion)
		companions_grid.add_child(card)
		companion_cards[companion.type_key] = card

func _create_companion_card(data: Dictionary) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(280, 240)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	
	# Estilo de tarjeta
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color(0.98, 0.96, 0.94, 1)
	card_style.set_corner_radius_all(4)
	card_style.set_border_width_all(2)
	card_style.border_color = Color(0.75, 0.6, 0.3, 1)
	card_style.shadow_size = 2
	card_style.shadow_offset = Vector2(2, 2)
	card_style.shadow_color = Color(0, 0, 0, 0.15)
	card.add_theme_stylebox_override("panel", card_style)
	
	# Contenido
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	card.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)
	
	# Header (Avatar + Info)
	var header_hbox = HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(header_hbox)
	
	# Avatar con color
	var avatar_panel = Panel.new()
	avatar_panel.custom_minimum_size = Vector2(48, 48)
	var avatar_style = StyleBoxFlat.new()
	avatar_style.bg_color = data.color
	avatar_style.set_corner_radius_all(4)
	avatar_panel.add_theme_stylebox_override("panel", avatar_style)
	
	var avatar_label = Label.new()
	avatar_label.text = data.avatar
	avatar_label.add_theme_font_size_override("font_size", 28)
	avatar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	avatar_panel.add_child(avatar_label)
	header_hbox.add_child(avatar_panel)
	
	# Info (Nombre, Rol, Personalidad)
	var info_vbox = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", 2)
	header_hbox.add_child(info_vbox)
	
	var name_label = Label.new()
	name_label.text = data.name
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	name_label.clip_text = true
	info_vbox.add_child(name_label)
	
	var role_label = Label.new()
	role_label.text = data.role + " • " + data.personality
	role_label.add_theme_font_size_override("font_size", 10)
	role_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	info_vbox.add_child(role_label)
	
	# Descripción
	var desc_label = Label.new()
	desc_label.text = data.description
	desc_label.add_theme_font_size_override("font_size", 11)
	desc_label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_label.custom_minimum_size.y = 40
	vbox.add_child(desc_label)
	
	# Stats (3 barras)
	var stats_vbox = VBoxContainer.new()
	stats_vbox.add_theme_constant_override("separation", 4)
	vbox.add_child(stats_vbox)
	
	_create_stat_bar(stats_vbox, "🛡️", data.stats.defensa, Color(0.2, 0.6, 1.0))
	_create_stat_bar(stats_vbox, "⚔️", data.stats.ataque, Color(0.9, 0.2, 0.2))
	_create_stat_bar(stats_vbox, "💚", data.stats.soporte, Color(0.2, 0.8, 0.4))
	
	# Overlay para estado bloqueado
	if not data.unlocked:
		var locked_overlay = _create_locked_overlay()
		card.add_child(locked_overlay)
	
	# Badge de selección (inicialmente oculto)
	var selection_badge = _create_selection_badge()
	selection_badge.visible = false
	selection_badge.name = "SelectionBadge"
	card.add_child(selection_badge)
	
	# Botón invisible para click/hover
	var button = Button.new()
	button.flat = true
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	if data.unlocked:
		button.pressed.connect(func(): _on_companion_clicked(data.type_key))
		button.mouse_entered.connect(func(): _on_card_hover(card, true))
		button.mouse_exited.connect(func(): _on_card_hover(card, false))
	else:
		button.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	
	card.add_child(button)
	
	return card

func _create_stat_bar(parent: VBoxContainer, icon: String, value: int, bar_color: Color) -> void:
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	parent.add_child(hbox)
	
	# Icono
	var icon_label = Label.new()
	icon_label.text = icon
	icon_label.add_theme_font_size_override("font_size", 12)
	hbox.add_child(icon_label)
	
	# Barra
	var bar_container = Control.new()
	bar_container.custom_minimum_size = Vector2(0, 6)
	bar_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(bar_container)
	
	# Fondo de barra
	var bar_bg = ColorRect.new()
	bar_bg.color = Color(0.85, 0.85, 0.85)
	bar_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_container.add_child(bar_bg)
	
	# Progreso
	var bar_fill = ColorRect.new()
	bar_fill.color = bar_color
	bar_fill.size = Vector2(bar_container.size.x * (value / 100.0), 6)
	bar_fill.anchor_top = 0
	bar_fill.anchor_bottom = 1
	bar_container.add_child(bar_fill)
	
	# Animar al cargar
	bar_fill.scale.x = 0
	bar_fill.pivot_offset = Vector2(0, 3)
	var tween = create_tween()
	tween.tween_property(bar_fill, "scale:x", 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _create_locked_overlay() -> ColorRect:
	var overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Icono de candado
	var lock_label = Label.new()
	lock_label.text = "🔒"
	lock_label.add_theme_font_size_override("font_size", 32)
	lock_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lock_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(lock_label)
	
	# Texto "BLOQUEADO"
	var locked_text = Label.new()
	locked_text.text = "BLOQUEADO"
	locked_text.add_theme_font_size_override("font_size", 12)
	locked_text.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	locked_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locked_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	locked_text.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	locked_text.offset_top = -20
	overlay.add_child(locked_text)
	
	return overlay

func _create_selection_badge() -> Panel:
	var badge = Panel.new()
	badge.custom_minimum_size = Vector2(24, 24)
	badge.position = Vector2(250, 8)  # Esquina superior derecha
	
	var badge_style = StyleBoxFlat.new()
	badge_style.bg_color = Color(0.118, 0.227, 0.373)
	badge_style.set_corner_radius_all(12)
	badge.add_theme_stylebox_override("panel", badge_style)
	
	var number_label = Label.new()
	number_label.name = "NumberLabel"
	number_label.add_theme_font_size_override("font_size", 12)
	number_label.add_theme_color_override("font_color", Color(1, 1, 1))
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	badge.add_child(number_label)
	
	return badge

# ==================== TEAM SLOTS ====================

func _generate_team_slots() -> void:
	# Limpiar slots existentes
	for child in slots_container.get_children():
		child.queue_free()
	slot_nodes.clear()
	
	# Crear slots según max_companions
	for i in range(max_companions):
		var slot = _create_team_slot(i)
		slots_container.add_child(slot)
		slot_nodes.append(slot)

func _create_team_slot(slot_index: int) -> PanelContainer:
	var slot = PanelContainer.new()
	slot.custom_minimum_size = Vector2(0, 60)
	
	var slot_style = StyleBoxFlat.new()
	slot_style.bg_color = Color(0.9, 0.9, 0.9, 0.3)
	slot_style.set_corner_radius_all(4)
	slot_style.set_border_width_all(2)
	slot_style.border_color = Color(0.7, 0.7, 0.7, 0.5)
	slot_style.set_border_width_all(2)
	slot_style.draw_center = true
	slot.add_theme_stylebox_override("panel", slot_style)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	slot.add_child(margin)
	
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	margin.add_child(hbox)
	
	# Placeholder (icono +)
	var placeholder_icon = Label.new()
	placeholder_icon.name = "PlaceholderIcon"
	placeholder_icon.text = "+"
	placeholder_icon.add_theme_font_size_override("font_size", 24)
	placeholder_icon.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	hbox.add_child(placeholder_icon)
	
	var placeholder_label = Label.new()
	placeholder_label.name = "PlaceholderLabel"
	placeholder_label.text = "Compañero IA #" + str(slot_index + 1)
	placeholder_label.add_theme_font_size_override("font_size", 12)
	placeholder_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	placeholder_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(placeholder_label)
	
	return slot

func _update_team_slot(slot_index: int, companion_data: Dictionary) -> void:
	if slot_index >= slot_nodes.size():
		return
	
	var slot = slot_nodes[slot_index]
	
	# Actualizar estilo (lleno)
	var filled_style = StyleBoxFlat.new()
	filled_style.bg_color = Color(0.89, 0.75, 0.25, 0.15)
	filled_style.set_corner_radius_all(4)
	filled_style.set_border_width_all(2)
	filled_style.border_color = Color(0.89, 0.75, 0.25, 1)
	slot.add_theme_stylebox_override("panel", filled_style)
	
	# Limpiar contenido anterior
	var margin = slot.get_child(0) as MarginContainer
	var hbox = margin.get_child(0) as HBoxContainer
	
	for child in hbox.get_children():
		child.queue_free()
	
	# Avatar
	var avatar_panel = Panel.new()
	avatar_panel.custom_minimum_size = Vector2(36, 36)
	var avatar_style = StyleBoxFlat.new()
	avatar_style.bg_color = companion_data.color
	avatar_style.set_corner_radius_all(4)
	avatar_panel.add_theme_stylebox_override("panel", avatar_style)
	
	var avatar_label = Label.new()
	avatar_label.text = companion_data.avatar
	avatar_label.add_theme_font_size_override("font_size", 20)
	avatar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	avatar_panel.add_child(avatar_label)
	hbox.add_child(avatar_panel)
	
	# Info
	var info_vbox = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(info_vbox)
	
	var name_label = Label.new()
	name_label.text = companion_data.name
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	info_vbox.add_child(name_label)
	
	var role_label = Label.new()
	role_label.text = companion_data.role
	role_label.add_theme_font_size_override("font_size", 10)
	role_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	info_vbox.add_child(role_label)
	
	# Botón X para remover
	var remove_button = Button.new()
	remove_button.custom_minimum_size = Vector2(24, 24)
	remove_button.text = "×"
	remove_button.add_theme_font_size_override("font_size", 20)
	remove_button.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2))
	remove_button.pressed.connect(func(): _on_remove_companion(companion_data.type_key))
	hbox.add_child(remove_button)

func _clear_team_slot(slot_index: int) -> void:
	if slot_index >= slot_nodes.size():
		return
	
	var slot = slot_nodes[slot_index]
	
	# Volver a estilo vacío
	var empty_style = StyleBoxFlat.new()
	empty_style.bg_color = Color(0.9, 0.9, 0.9, 0.3)
	empty_style.set_corner_radius_all(4)
	empty_style.set_border_width_all(2)
	empty_style.border_color = Color(0.7, 0.7, 0.7, 0.5)
	slot.add_theme_stylebox_override("panel", empty_style)
	
	# Restaurar placeholder
	var margin = slot.get_child(0) as MarginContainer
	var hbox = margin.get_child(0) as HBoxContainer
	
	for child in hbox.get_children():
		child.queue_free()
	
	var placeholder_icon = Label.new()
	placeholder_icon.text = "+"
	placeholder_icon.add_theme_font_size_override("font_size", 24)
	placeholder_icon.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	hbox.add_child(placeholder_icon)
	
	var placeholder_label = Label.new()
	placeholder_label.text = "Compañero IA #" + str(slot_index + 1)
	placeholder_label.add_theme_font_size_override("font_size", 12)
	placeholder_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	placeholder_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(placeholder_label)

# ==================== EVENTOS ====================

func _on_companion_clicked(type_key: String) -> void:
	var index = selected_companions.find(type_key)
	
	if index != -1:
		# Ya está seleccionado -> Deseleccionar
		_deselect_companion(type_key)
	else:
		# No está seleccionado -> Seleccionar
		if selected_companions.size() < max_companions:
			_select_companion(type_key)
		else:
			# Límite alcanzado
			print("⚠️ Max companions reached")
			if AudioManager:
				AudioManager.play_ui_back()

func _select_companion(type_key: String) -> void:
	selected_companions.append(type_key)
	
	# Actualizar tarjeta (mostrar badge)
	_update_companion_card_selection(type_key)
	
	# Actualizar slot
	var slot_index = selected_companions.size() - 1
	var companion_data = AIPartyManager.get_companion_data(type_key)
	_update_team_slot(slot_index, companion_data)
	
	# Actualizar contador y botón
	_update_count_label()
	_update_confirm_button()
	
	# Sonido
	if AudioManager:
		AudioManager.play_ui_click()
	
	print("✅ Selected: ", companion_data.name)

func _deselect_companion(type_key: String) -> void:
	var _old_index = selected_companions.find(type_key)
	selected_companions.erase(type_key)
	
	# Actualizar tarjeta (ocultar badge)
	_update_companion_card_selection(type_key)
	
	# Reordenar slots
	_refresh_all_slots()
	
	# Actualizar badges de todas las tarjetas
	for i in range(selected_companions.size()):
		_update_companion_card_selection(selected_companions[i])
	
	# Actualizar contador y botón
	_update_count_label()
	_update_confirm_button()
	
	# Sonido
	if AudioManager:
		AudioManager.play_ui_back()
	
	print("❌ Deselected: ", type_key)

func _on_remove_companion(type_key: String) -> void:
	_deselect_companion(type_key)

func _refresh_all_slots() -> void:
	# Limpiar todos los slots
	for i in range(max_companions):
		_clear_team_slot(i)
	
	# Rellenar con seleccionados
	for i in range(selected_companions.size()):
		var companion_data = AIPartyManager.get_companion_data(selected_companions[i])
		_update_team_slot(i, companion_data)

func _update_companion_card_selection(type_key: String) -> void:
	if not companion_cards.has(type_key):
		return
	
	var card = companion_cards[type_key]
	var badge = card.get_node_or_null("SelectionBadge")
	
	if not badge:
		return
	
	var is_selected = type_key in selected_companions
	badge.visible = is_selected
	
	if is_selected:
		var number_label = badge.get_node("NumberLabel") as Label
		var order = selected_companions.find(type_key) + 1
		number_label.text = str(order)
		
		# Actualizar estilo de tarjeta (borde azul)
		var selected_style = StyleBoxFlat.new()
		selected_style.bg_color = Color(0.98, 0.96, 0.94, 1)
		selected_style.set_corner_radius_all(4)
		selected_style.set_border_width_all(3)
		selected_style.border_color = Color(0.118, 0.227, 0.373, 1)
		selected_style.shadow_size = 4
		selected_style.shadow_offset = Vector2(2, 2)
		selected_style.shadow_color = Color(0.118, 0.227, 0.373, 0.3)
		card.add_theme_stylebox_override("panel", selected_style)
	else:
		# Restaurar estilo normal
		var normal_style = StyleBoxFlat.new()
		normal_style.bg_color = Color(0.98, 0.96, 0.94, 1)
		normal_style.set_corner_radius_all(4)
		normal_style.set_border_width_all(2)
		normal_style.border_color = Color(0.75, 0.6, 0.3, 1)
		normal_style.shadow_size = 2
		normal_style.shadow_offset = Vector2(2, 2)
		normal_style.shadow_color = Color(0, 0, 0, 0.15)
		card.add_theme_stylebox_override("panel", normal_style)

func _update_count_label() -> void:
	companions_count_label.text = "%d/%d seleccionados" % [selected_companions.size(), max_companions]

func _update_confirm_button() -> void:
	if selected_companions.size() == 0:
		confirm_button.text = "👤 CONTINUAR SOLO"
	else:
		confirm_button.text = "👥 FORMAR EQUIPO"

# ==================== HOVER EFFECTS ====================

func _on_card_hover(card: PanelContainer, is_hovering: bool) -> void:
	card.pivot_offset = card.size / 2
	
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(true)
	
	if is_hovering:
		tween.tween_property(card, "scale", Vector2(1.03, 1.03), 0.2)
		if AudioManager:
			AudioManager.play_ui_hover()
	else:
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.2)

# ==================== NAVEGACIÓN ====================

func _on_confirm_pressed() -> void:
	print("═══════════════════════════════════════")
	print("CONFIRMING PARTY COMPOSITION")
	print("  Player: ", PlayerManager.get_character_name())
	print("  AI Companions: ", selected_companions)
	print("═══════════════════════════════════════")
	
	# Limpiar composición anterior
	AIPartyManager.reset_composition()
	
	# Agregar compañeros seleccionados
	for type_key in selected_companions:
		AIPartyManager.add_ai_by_key(type_key)
	
	# Sonido
	if AudioManager:
		AudioManager.play_ui_confirm()
	
	# Animación de salida
	_animate_exit()
	
	await get_tree().create_timer(0.3).timeout
	
	# Ir al juego
	SceneManager.change_to("game")

func _on_back_pressed() -> void:
	print("Going back to character selection...")
	
	# Resetear composición
	AIPartyManager.reset_composition()
	
	# Sonido
	if AudioManager:
		AudioManager.play_ui_back()
	
	# Animación de salida
	_animate_exit()
	
	await get_tree().create_timer(0.3).timeout
	
	# Volver
	SceneManager.change_to("character_selection")

# ==================== ANIMACIONES ====================

func _start_ambient_animations() -> void:
	# Animar decoraciones flotantes
	if decoration_1:
		_animate_floating_decoration(decoration_1, 0.0, 6.0)
	if decoration_2:
		_animate_floating_decoration(decoration_2, 1.0, 7.0)

func _animate_floating_decoration(node: Control, delay: float, amplitude: float) -> void:
	var start_y = node.position.y
	
	await get_tree().create_timer(delay).timeout
	
	var tween = create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	tween.tween_property(node, "position:y", start_y - amplitude, 3.0)
	tween.tween_property(node, "position:y", start_y, 3.0)

func _animate_entrance() -> void:
	# Fade in general
	modulate.a = 0
	var main_tween = create_tween()
	main_tween.tween_property(self, "modulate:a", 1.0, 0.5)
	
	# Animar tarjetas en cascada
	var delay = 0.0
	for card in companion_cards.values():
		card.modulate.a = 0
		card.scale = Vector2(0.9, 0.9)
		card.pivot_offset = card.size / 2
		
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		tween.tween_property(card, "modulate:a", 1.0, 0.5).set_delay(delay)
		tween.parallel().tween_property(card, "scale", Vector2(1.0, 1.0), 0.5).set_delay(delay)
		
		delay += 0.1

func _animate_exit() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
