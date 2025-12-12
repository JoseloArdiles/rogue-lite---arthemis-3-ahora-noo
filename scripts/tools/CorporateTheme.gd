@tool
extends EditorScript

## 🎨 CORPORATE THEME GENERATOR
## Ejecuta este script en el editor (File > Run) para generar el theme corporativo
## Se guardará en res://themes/corporate_theme.tres

const THEME_PATH = "res://themes/corporate_theme.tres"

# Paleta de colores corporativa
const COLOR_PRIMARY = Color(0.89, 0.75, 0.25)  # Dorado #E3BF40
const COLOR_SECONDARY = Color(0.96, 0.87, 0.70)  # Beige claro #F5DDBB
const COLOR_BACKGROUND = Color(0.95, 0.93, 0.90)  # Papel #F2EDE5
const COLOR_CARD = Color(1.0, 1.0, 1.0, 0.95)  # Blanco papel
const COLOR_BORDER = Color(0.75, 0.60, 0.30)  # Marrón dorado
const COLOR_TEXT = Color(0.1, 0.1, 0.1)  # Casi negro
const COLOR_TEXT_MUTED = Color(0.4, 0.4, 0.4)  # Gris

func _run() -> void:
	print("🎨 Generando Corporate Theme...")
	
	var theme = Theme.new()
	
	# ===== COLORES GLOBALES =====
	theme.set_color("font_color", "Label", COLOR_TEXT)
	theme.set_color("font_color", "Button", COLOR_TEXT)
	
	# ===== LABELS =====
	_setup_labels(theme)
	
	# ===== BUTTONS =====
	_setup_buttons(theme)
	
	# ===== PANELS =====
	_setup_panels(theme)
	
	# ===== SLIDERS =====
	_setup_sliders(theme)
	
	# ===== CHECKBOXES =====
	_setup_checkboxes(theme)
	
	# Guardar
	var err = ResourceSaver.save(theme, THEME_PATH)
	
	if err == OK:
		print("✅ Theme guardado en: ", THEME_PATH)
	else:
		push_error("❌ Error al guardar theme: ", err)

# ==================== LABELS ====================

func _setup_labels(theme: Theme) -> void:
	# Label normal
	theme.set_color("font_color", "Label", COLOR_TEXT)
	theme.set_constant("line_spacing", "Label", 2)
	
	# Label título
	theme.set_font_size("font_size", "TitleLabel", 32)
	theme.set_color("font_color", "TitleLabel", COLOR_PRIMARY)
	
	# Label subtítulo
	theme.set_font_size("font_size", "SubtitleLabel", 14)
	theme.set_color("font_color", "SubtitleLabel", COLOR_TEXT_MUTED)

# ==================== BUTTONS ====================

func _setup_buttons(theme: Theme) -> void:
	# Button normal
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = COLOR_CARD
	normal_style.border_color = COLOR_BORDER
	normal_style.set_border_width_all(2)
	normal_style.set_corner_radius_all(4)
	normal_style.content_margin_left = 16
	normal_style.content_margin_right = 16
	normal_style.content_margin_top = 12
	normal_style.content_margin_bottom = 12
	theme.set_stylebox("normal", "Button", normal_style)
	
	# Button hover
	var hover_style = normal_style.duplicate()
	hover_style.bg_color = COLOR_SECONDARY
	hover_style.border_color = COLOR_PRIMARY
	theme.set_stylebox("hover", "Button", hover_style)
	
	# Button pressed
	var pressed_style = normal_style.duplicate()
	pressed_style.bg_color = COLOR_PRIMARY
	pressed_style.border_color = COLOR_PRIMARY
	theme.set_stylebox("pressed", "Button", pressed_style)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	
	# Button disabled
	var disabled_style = normal_style.duplicate()
	disabled_style.bg_color = Color(0.5, 0.5, 0.5, 0.3)
	disabled_style.border_color = Color(0.5, 0.5, 0.5, 0.5)
	theme.set_stylebox("disabled", "Button", disabled_style)
	
	# Tab Button (tipo carpeta)
	var tab_normal = StyleBoxFlat.new()
	tab_normal.bg_color = COLOR_BACKGROUND
	tab_normal.border_color = COLOR_BORDER
	tab_normal.set_border_width_all(2)
	tab_normal.border_width_bottom = 0
	tab_normal.corner_radius_top_left = 8
	tab_normal.corner_radius_top_right = 8
	tab_normal.content_margin_left = 20
	tab_normal.content_margin_right = 20
	tab_normal.content_margin_top = 12
	tab_normal.content_margin_bottom = 12
	theme.set_stylebox("normal", "TabButton", tab_normal)
	
	var tab_active = tab_normal.duplicate()
	tab_active.bg_color = COLOR_CARD
	tab_active.border_color = COLOR_PRIMARY
	tab_active.border_width_bottom = 2
	theme.set_stylebox("pressed", "TabButton", tab_active)
	theme.set_color("font_pressed_color", "TabButton", COLOR_PRIMARY)

# ==================== PANELS ====================

func _setup_panels(theme: Theme) -> void:
	# Panel principal (papel)
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = COLOR_CARD
	panel_style.border_color = COLOR_BORDER
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 16
	panel_style.content_margin_right = 16
	panel_style.content_margin_top = 16
	panel_style.content_margin_bottom = 16
	theme.set_stylebox("panel", "Panel", panel_style)
	
	# Panel section (secciones internas)
	var section_style = StyleBoxFlat.new()
	section_style.bg_color = COLOR_BACKGROUND
	section_style.border_color = COLOR_BORDER
	section_style.set_border_width_all(1)
	section_style.set_corner_radius_all(4)
	section_style.content_margin_left = 12
	section_style.content_margin_right = 12
	section_style.content_margin_top = 12
	section_style.content_margin_bottom = 12
	theme.set_stylebox("panel", "SectionPanel", section_style)

# ==================== SLIDERS ====================

func _setup_sliders(theme: Theme) -> void:
	# Slider grabber
	var grabber_style = StyleBoxFlat.new()
	grabber_style.bg_color = COLOR_PRIMARY
	grabber_style.set_corner_radius_all(8)
	theme.set_stylebox("grabber_area", "HSlider", grabber_style)
	
	var grabber_highlight = grabber_style.duplicate()
	grabber_highlight.bg_color = COLOR_PRIMARY.lightened(0.2)
	theme.set_stylebox("grabber_area_highlight", "HSlider", grabber_highlight)
	
	# Slider background
	var slider_bg = StyleBoxFlat.new()
	slider_bg.bg_color = COLOR_BACKGROUND
	slider_bg.border_color = COLOR_BORDER
	slider_bg.set_border_width_all(1)
	slider_bg.set_corner_radius_all(4)
	theme.set_stylebox("slider", "HSlider", slider_bg)

# ==================== CHECKBOXES ====================

func _setup_checkboxes(theme: Theme) -> void:
	# CheckBox/CheckButton
	var check_off = StyleBoxFlat.new()
	check_off.bg_color = COLOR_CARD
	check_off.border_color = COLOR_BORDER
	check_off.set_border_width_all(2)
	check_off.set_corner_radius_all(4)
	theme.set_stylebox("normal", "CheckBox", check_off)
	
	var check_on = check_off.duplicate()
	check_on.bg_color = COLOR_PRIMARY
	check_on.border_color = COLOR_PRIMARY
	theme.set_stylebox("pressed", "CheckBox", check_on)
	
	
	
