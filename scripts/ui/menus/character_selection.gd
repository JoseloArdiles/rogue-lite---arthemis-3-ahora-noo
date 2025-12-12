
extends BaseMenu

## 🎮 CHARACTER SELECTION - ACTUALIZADO
## ✅ Ahora consulta GameModeManager para decidir el flujo

# ==================== REFERENCIAS UI ====================

@onready var back_button: Button = $MainLayout/Header/MarginContainer/HeaderRow/BackButton
@onready var main_title: Label = $MainLayout/Header/MarginContainer/HeaderRow/TitleContainer/MainTitle
@onready var sub_title: Label = $MainLayout/Header/MarginContainer/HeaderRow/TitleContainer/SubTitle
@onready var char_list: VBoxContainer = $MainLayout/ContentSplit/Sidebar/CharList
@onready var file_panel: PanelContainer = $MainLayout/ContentSplit/FilePanel

# File panel elements
@onready var name_label: Label = $MainLayout/ContentSplit/FilePanel/VBox/FileHeader/HeaderContent/NameLabel
@onready var id_label: Label = $MainLayout/ContentSplit/FilePanel/VBox/FileHeader/HeaderContent/MetaInfo/IDLabel
@onready var dept_label: Label = $MainLayout/ContentSplit/FilePanel/VBox/FileHeader/HeaderContent/MetaInfo/DeptLabel
@onready var avatar_icon: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/LeftCol/AvatarPanel/AvatarIcon
@onready var title_value: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/LeftCol/InfoGrid/TitleValue
@onready var role_value: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/LeftCol/InfoGrid/RoleValue
@onready var years_value: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/LeftCol/InfoGrid/YearsValue
@onready var eval_value: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/LeftCol/InfoGrid/EvalValue
@onready var hp_bar: ProgressBar = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/StatsContainer/HPBar
@onready var atk_bar: ProgressBar = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/StatsContainer/AtkBar
@onready var def_bar: ProgressBar = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/StatsContainer/DefBar
@onready var spd_bar: ProgressBar = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/StatsContainer/SpdBar
@onready var skills_list: VBoxContainer = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/SkillsContainer/SkillsList
@onready var quote_label: Label = $MainLayout/ContentSplit/FilePanel/VBox/Footer/QuotePanel/QuoteLabel
@onready var hire_button: Button = $MainLayout/ContentSplit/FilePanel/VBox/Footer/HireButton

# Referencias a las etiquetas de estadísticas
@onready var hp_label: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/StatsContainer/LabelHP/Label
@onready var atk_label: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/StatsContainer/LabelAtk/Label
@onready var def_label: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/StatsContainer/LabelDef/Label
@onready var spd_label: Label = $MainLayout/ContentSplit/FilePanel/VBox/BodyContent/RightCol/StatsContainer/LabelSpd/Label

# ==================== DATOS DE PERSONAJES ====================

var characters_data = {
	PlayerManager.CharacterType.KNIGHT: {
		"name": "Reginald Stone",
		"id": "EMP-KNIGHT-001",
		"dept": "Seguridad Corporativa",
		"avatar": "🛡️",
		"title": "Ejecutor",
		"role": "Tank",
		"years": "10 años",
		"eval": "Excelente",
		"hp": 100,
		"atk": 60,
		"def": 90,
		"spd": 50,
		"skills": [
			"• Defensa Corporativa: Tiene una mayor vida",
			#"• Ataque Potenciado: Golpe devastador cada 3 hits",
			#"• Presencia Intimidante: Los enemigos prefieren atacar a otros"
		],
		"quote": "\"Mi honor es proteger a mis colegas. En el campo de batalla corporativo, la lealtad vale más que el oro.\""
	},
	PlayerManager.CharacterType.ARCHER: {
		"name": "Diana Fletcher",
		"id": "EMP-ARCHER-002",
		"dept": "Marketing Directo",
		"avatar": "🏹",
		"title": "Estratega",
		"role": "DPS",
		"years": "7 años",
		"eval": "Sobresaliente",
		"hp": 70,
		"atk": 95,
		"def": 40,
		"spd": 85,
		"skills": [
			"• Puntería Precisa: Ataques a distancia automáticos",
			#"• Triple Flecha: Dispara 3 flechas cada 3 hits",
			"• Movilidad Táctica: Velocidad superior para reposicionamiento"
		],
		"quote": "\"Cada objetivo es una oportunidad. No fallo, y no me disculpo por ser la mejor.\""
	},
	PlayerManager.CharacterType.CLERIC: {
		"name": "Bennet Cross",
		"id": "EMP-CLERIC-003",
		"dept": "Recursos Humanos",
		"avatar": "✨",
		"title": "Analista",
		"role": "Soporte",
		"years": "12 años",
		"eval": "Excepcional",
		"hp": 80,
		"atk": 50,
		"def": 60,
		"spd": 70,
		"skills": [
			"• Cafe Sanador: Lanza cafes que curan aliados",
			"• Bendición Corporativa: Buffea aliados cada 5 curaciones",
			#"• Sabiduría Divina: Experiencia aumenta efectividad del equipo"
		],
		"quote": "\"El bienestar del equipo es mi prioridad. Un empleado sano es un empleado productivo.\""
	}
}

var selected_character: PlayerManager.CharacterType = PlayerManager.CharacterType.KNIGHT
var character_buttons: Array[Button] = []

# ==================== SETUP ====================

func _on_menu_ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	hire_button.pressed.connect(_on_hire_pressed)
	
	# Estilizar botón de volver
	_style_button(back_button, Color(0.0862745, 0.164706, 0.305882, 1), Color(0.12, 0.22, 0.4, 1))
	
	_create_character_buttons()
	_update_character_display(selected_character)
	
	print("🎮 Character Selection Menu loaded (GameModeManager integration)")

# ==================== ESTILOS DE BOTONES ====================

func _style_button(button: Button, normal_color: Color, hover_color: Color) -> void:
	# Crear estilos programáticamente
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = normal_color
	normal_style.border_width_left = 2
	normal_style.border_width_top = 2
	normal_style.border_width_right = 2
	normal_style.border_width_bottom = 2
	normal_style.border_color = Color(0.1, 0.1, 0.1, 0.5)
	normal_style.corner_radius_top_left = 4
	normal_style.corner_radius_top_right = 4
	normal_style.corner_radius_bottom_right = 4
	normal_style.corner_radius_bottom_left = 4
	normal_style.content_margin_left = 16
	normal_style.content_margin_top = 8
	normal_style.content_margin_right = 16
	normal_style.content_margin_bottom = 8
	
	var hover_style = StyleBoxFlat.new()
	hover_style.bg_color = hover_color
	hover_style.border_width_left = 2
	hover_style.border_width_top = 2
	hover_style.border_width_right = 2
	hover_style.border_width_bottom = 2
	hover_style.border_color = Color(0.89, 0.75, 0.25, 1)
	hover_style.corner_radius_top_left = 4
	hover_style.corner_radius_top_right = 4
	hover_style.corner_radius_bottom_right = 4
	hover_style.corner_radius_bottom_left = 4
	hover_style.content_margin_left = 16
	hover_style.content_margin_top = 8
	hover_style.content_margin_right = 16
	hover_style.content_margin_bottom = 8
	
	var pressed_style = StyleBoxFlat.new()
	pressed_style.bg_color = normal_color.darkened(0.2)
	pressed_style.border_width_left = 2
	pressed_style.border_width_top = 2
	pressed_style.border_width_right = 2
	pressed_style.border_width_bottom = 2
	pressed_style.border_color = Color(0.89, 0.75, 0.25, 1)
	pressed_style.corner_radius_top_left = 4
	pressed_style.corner_radius_top_right = 4
	pressed_style.corner_radius_bottom_right = 4
	pressed_style.corner_radius_bottom_left = 4
	pressed_style.content_margin_left = 16
	pressed_style.content_margin_top = 8
	pressed_style.content_margin_right = 16
	pressed_style.content_margin_bottom = 8
	
	# Aplicar estilos
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("focus", hover_style)
	
	# Color de texto
	button.add_theme_color_override("font_color", Color(1, 1, 1))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	button.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	button.add_theme_color_override("font_focus_color", Color(1, 1, 1))
	
	# Tamaño de fuente
	button.add_theme_font_size_override("font_size", 14)

# ==================== CREAR BOTONES ====================

func _create_character_buttons() -> void:
	for child in char_list.get_children():
		child.queue_free()
	
	character_buttons.clear()
	
	var char_types = [
		PlayerManager.CharacterType.KNIGHT,
		PlayerManager.CharacterType.ARCHER,
		PlayerManager.CharacterType.CLERIC
	]
	
	for i in range(char_types.size()):
		var char_type = char_types[i]
		var data = characters_data[char_type]
		var button = _create_character_button(char_type, data, i)
		char_list.add_child(button)
		character_buttons.append(button)
	
	# Seleccionar el primer botón por defecto
	if not character_buttons.is_empty():
		_highlight_selected_button(0)

func _create_character_button(char_type: PlayerManager.CharacterType, data: Dictionary, index: int) -> Button:
	var button = Button.new()
	button.custom_minimum_size = Vector2(0, 70)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	# Estilo del botón de personaje
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.95, 0.95, 0.95, 1)
	normal_style.border_width_left = 2
	normal_style.border_width_top = 2
	normal_style.border_width_right = 2
	normal_style.border_width_bottom = 2
	normal_style.border_color = Color(0.85, 0.85, 0.85, 1)
	normal_style.corner_radius_top_left = 6
	normal_style.corner_radius_top_right = 6
	normal_style.corner_radius_bottom_right = 6
	normal_style.corner_radius_bottom_left = 6
	normal_style.content_margin_left = 12
	normal_style.content_margin_top = 8
	normal_style.content_margin_right = 12
	normal_style.content_margin_bottom = 8
	
	var hover_style = StyleBoxFlat.new()
	hover_style.bg_color = Color(0.9, 0.9, 0.9, 1)
	hover_style.border_width_left = 2
	hover_style.border_width_top = 2
	hover_style.border_width_right = 2
	hover_style.border_width_bottom = 2
	hover_style.border_color = Color(0.7, 0.7, 0.7, 1)
	hover_style.corner_radius_top_left = 6
	hover_style.corner_radius_top_right = 6
	hover_style.corner_radius_bottom_right = 6
	hover_style.corner_radius_bottom_left = 6
	hover_style.content_margin_left = 12
	hover_style.content_margin_top = 8
	hover_style.content_margin_right = 12
	hover_style.content_margin_bottom = 8
	
	var selected_style = StyleBoxFlat.new()
	selected_style.bg_color = Color(0.0862745, 0.164706, 0.305882, 1)
	selected_style.border_width_left = 3
	selected_style.border_width_top = 3
	selected_style.border_width_right = 3
	selected_style.border_width_bottom = 3
	selected_style.border_color = Color(0.89, 0.75, 0.25, 1)
	selected_style.corner_radius_top_left = 6
	selected_style.corner_radius_top_right = 6
	selected_style.corner_radius_bottom_right = 6
	selected_style.corner_radius_bottom_left = 6
	selected_style.content_margin_left = 12
	selected_style.content_margin_top = 8
	selected_style.content_margin_right = 12
	selected_style.content_margin_bottom = 8
	
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", hover_style)
	
	# Store custom style for selection highlighting
	button.set_meta("selected_style", selected_style)
	button.set_meta("normal_style", normal_style)
	
	# Contenido del botón
	var hbox = HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 12)
	button.add_child(hbox)
	
	var avatar_label = Label.new()
	avatar_label.text = data.avatar
	avatar_label.add_theme_font_size_override("font_size", 24)
	hbox.add_child(avatar_label)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(vbox)
	
	var name_lbl = Label.new()
	name_lbl.text = data.name
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1))
	vbox.add_child(name_lbl)
	
	var role_lbl = Label.new()
	role_lbl.text = data.role
	role_lbl.add_theme_font_size_override("font_size", 11)
	role_lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5, 1))
	vbox.add_child(role_lbl)
	
	# Conectar señal con el índice del botón
	button.pressed.connect(func(): _on_character_button_pressed(char_type, index))
	
	return button

func _highlight_selected_button(index: int) -> void:
	for i in range(character_buttons.size()):
		var button = character_buttons[i]
		
		if i == index:
			# Aplicar estilo seleccionado
			var selected_style = button.get_meta("selected_style")
			button.add_theme_stylebox_override("normal", selected_style)
			
			# Cambiar colores de texto a blanco
			for child in button.get_children():
				if child is HBoxContainer:
					for label in child.get_children():
						if label is Label:
							label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
						elif label is VBoxContainer:
							for lbl in label.get_children():
								if lbl is Label:
									lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		else:
			# Restaurar estilo normal
			var normal_style = button.get_meta("normal_style")
			button.add_theme_stylebox_override("normal", normal_style)
			
			# Restaurar colores de texto
			for child in button.get_children():
				if child is HBoxContainer:
					for j in range(child.get_child_count()):
						var child_node = child.get_child(j)
						if child_node is Label:
							# Avatar label
							child_node.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1))
						elif child_node is VBoxContainer:
							for k in range(child_node.get_child_count()):
								var label = child_node.get_child(k)
								if label is Label:
									if k == 0:  # Nombre
										label.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1))
									else:  # Rol
										label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5, 1))

# ==================== ACTUALIZAR DISPLAY ====================

func _update_character_display(char_type: PlayerManager.CharacterType) -> void:
	var data = characters_data[char_type]
	
	name_label.text = data.name
	id_label.text = "ID: " + data.id
	dept_label.text = data.dept
	avatar_icon.text = data.avatar
	title_value.text = data.title
	role_value.text = data.role
	years_value.text = data.years
	eval_value.text = data.eval
	
	hp_bar.value = data.hp
	atk_bar.value = data.atk
	def_bar.value = data.def
	spd_bar.value = data.spd
	
	# Actualizar etiquetas de las estadísticas usando las referencias directas
	if hp_label:
		hp_label.text = "VIDA: %d" % data.hp
	if atk_label:
		atk_label.text = "ATAQUE: %d" % data.atk
	if def_label:
		def_label.text = "DEFENSA: %d" % data.def
	if spd_label:
		spd_label.text = "VELOCIDAD: %d" % data.spd
	
	# Limpiar skills existentes
	for child in skills_list.get_children():
		child.queue_free()
	
	# Crear nuevas skills con mejor visibilidad
	for skill in data.skills:
		var skill_container = HBoxContainer.new()
		skill_container.add_theme_constant_override("separation", 8)
		
		var bullet = Label.new()
		bullet.text = "•"
		bullet.add_theme_font_size_override("font_size", 14)
		bullet.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5, 1))
		skill_container.add_child(bullet)
		
		var skill_label = Label.new()
		skill_label.text = skill
		skill_label.add_theme_font_size_override("font_size", 12)
		skill_label.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1))  # Texto oscuro
		skill_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		skill_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		skill_container.add_child(skill_label)
		
		skills_list.add_child(skill_container)
	
	quote_label.text = data.quote

func _on_character_button_pressed(char_type: PlayerManager.CharacterType, button_index: int) -> void:
	selected_character = char_type
	_update_character_display(char_type)
	_highlight_selected_button(button_index)
	
	if AudioManager:
		AudioManager.play_ui_hover()

# ==================== ✅ NAVEGACIÓN CON GAME MODE MANAGER ====================

func _on_hire_pressed() -> void:
	print("═══════════════════════════════════════")
	print("CHARACTER HIRED: ", PlayerManager.CHARACTER_NAMES[selected_character])
	print("═══════════════════════════════════════")
	
	# Guardar selección
	PlayerManager.select_character(selected_character)
	
	if AudioManager:
		AudioManager.play_ui_confirm()
	
	# ✅ CONSULTAR GAME MODE MANAGER PARA DECIDIR NAVEGACIÓN
	var should_show_party = GameModeManager.should_show_party_composition()
	
	if should_show_party:
		print("  → Next: PARTY_COMPOSITION (mode allows AI)")
		go_to_scene("party_composition")
	else:
		print("  → Next: GAME (mode is solo)")
		go_to_scene("game")

func _on_back_pressed() -> void:
	print("Returning to game mode menu...")
	
	if AudioManager:
		AudioManager.play_ui_back()
	
	# Volver al menú de modos
	go_to_scene("game_mode_menu")
