extends Control

## ❤️ CREDITS SCREEN - Estilo Visual Mejorado
## Replica el diseño de tarjetas de empleados con colores corporativos.

# ==================== COLORES (Paleta React) ====================

const COLOR_PRIMARY = Color("#0f172a")   # Slate 900 (Programador)
const COLOR_ACCENT = Color("#eab308")    # Yellow 500 (Designer)
const COLOR_SECONDARY = Color("#64748b") # Slate 500 (Artista)
const COLOR_PAPER = Color("#f8fafc")     # Slate 50

# ==================== REFERENCIAS ====================

@onready var cards_container: HBoxContainer = $MainContainer/ScrollContainer/CardsContainer
@onready var back_button: Button = $BackButton
@onready var header: Control = $MainContainer/HeaderPanel

# ==================== DATOS DEL EQUIPO ====================

var team_members = [
	{
		"role": "Programador",
		"name": "Jose Ardiles",
		"icon": "code", # Usaremos nombres para cargar texturas o iconos si tienes, o strings
		"icon_text": "</>", 
		"description": "Arquitecto de código y domador de bugs",
		"color": COLOR_PRIMARY,
		"badge": "⭐ Empleado del Mes"
	},
	{
		"role": "Game Designer",
		"name": "Fernanda Di Zoccolo",
		"icon": "gamepad",
		"icon_text": "🎮",
		"description": "Creadora de mundos y mecánicas",
		"color": COLOR_ACCENT,
		"badge": "⭐ Empleado del Mes"
	},
	{
		"role": "Ilustradora",
		"name": "Hugleidys Ortega",
		"icon": "palette",
		"icon_text": "🎨",
		"description": "Artista visual y maga de los píxeles",
		"color": COLOR_SECONDARY,
		"badge": "⭐ Empleado del Mes"
	}
]

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	_generate_cards()
	_animate_entrance()

func _generate_cards() -> void:
	# Limpiar
	for child in cards_container.get_children():
		child.queue_free()
	
	# Generar
	for i in range(team_members.size()):
		var member = team_members[i]
		var card = _create_card_node(member)
		cards_container.add_child(card)
		
		# Preparar para animación (invisible y desplazado abajo)
		card.modulate.a = 0.0
		card.position.y += 50 

func _create_card_node(data: Dictionary) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(280, 380)
	
	# Estilo Base (Papel)
	var style = StyleBoxFlat.new()
	style.bg_color = COLOR_PAPER
	style.set_corner_radius_all(8)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 4)
	style.shadow_color = Color(0,0,0,0.1)
	card.add_theme_stylebox_override("panel", style)
	
	# Estructura interna
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	
	# Margen interno
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	margin.add_child(vbox)
	card.add_child(margin)
	
	# 1. Icono con fondo de color
	var icon_container = CenterContainer.new()
	var icon_bg = Panel.new()
	icon_bg.custom_minimum_size = Vector2(64, 64)
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = data.color
	bg_style.set_corner_radius_all(8)
	icon_bg.add_theme_stylebox_override("panel", bg_style)
	
	var icon_lbl = Label.new()
	icon_lbl.text = data.icon_text
	icon_lbl.add_theme_font_size_override("font_size", 32)
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_bg.add_child(icon_lbl)
	icon_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	icon_container.add_child(icon_bg)
	vbox.add_child(icon_container)
	
	# 2. Rol (Tag pequeño)
	var role_lbl = Label.new()
	role_lbl.text = data.role.to_upper()
	role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_lbl.add_theme_font_size_override("font_size", 10)
	role_lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	vbox.add_child(role_lbl)
	
	# 3. Nombre
	var name_lbl = Label.new()
	name_lbl.text = data.name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", COLOR_PRIMARY)
	# Asumiendo que tienes una fuente "Display" o Bold cargada en el tema
	vbox.add_child(name_lbl)
	
	# 4. Descripción
	var desc_lbl = Label.new()
	desc_lbl.text = data.description
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_lbl.add_theme_font_size_override("font_size", 12)
	desc_lbl.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
	desc_lbl.custom_minimum_size.y = 40
	vbox.add_child(desc_lbl)
	
	# 5. Separador punteado (Badge area)
	var sep = HSeparator.new()
	vbox.add_child(sep)
	
	var badge_lbl = Label.new()
	badge_lbl.text = "★ " + data.badge + " ★" # Estrellas añadidas
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 11)
	badge_lbl.add_theme_color_override("font_color", data.color) 
	vbox.add_child(badge_lbl)
	
	return card

func _animate_entrance() -> void:
	# Animar Título
	header.modulate.a = 0
	var h_tween = create_tween()
	h_tween.tween_property(header, "modulate:a", 1.0, 0.5)
	
	# Animar Tarjetas en cascada (Staggered animation)
	var index = 0
	for card in cards_container.get_children():
		card.modulate.a = 0
		card.scale = Vector2(0.9, 0.9)
		card.pivot_offset = card.size / 2 # Pivote al centro
		
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		# Delay basado en índice (0.15s como en React)
		var delay = index * 0.15
		
		tween.tween_property(card, "modulate:a", 1.0, 0.5).set_delay(delay)
		tween.parallel().tween_property(card, "scale", Vector2(1.0, 1.0), 0.5).set_delay(delay)
		
		index += 1

func _on_back_pressed() -> void:
	# Fade out
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	await tween.finished
	
	if has_node("/root/SceneManager"):
		SceneManager.change_to("main_menu")
	else:
		# Fallback
		get_tree().change_scene_to_file("res://scenes/ui/menus/main_menu.tscn")
