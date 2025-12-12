extends Panel

## ⚙️ OPTIONS MENU V3 - CON SOPORTE GRÁFICO COMPLETO
## ✅ Integrado con GraphicsManager

# ==================== CONFIGURACIÓN ====================

const SETTINGS_PATH = "user://settings.cfg"

# ==================== REFERENCIAS UI ====================

# Header
@onready var title_label: Label = get_node_or_null("VBoxContainer/HeaderContainer/TitleLabel")
@onready var subtitle_label: Label = get_node_or_null("VBoxContainer/HeaderContainer/SubtitleLabel")

# Tabs
@onready var tab_system: TabSystem = get_node_or_null("VBoxContainer/TabsContainer")

# Content containers (uno por tab)
@onready var audio_content: Control = get_node_or_null("VBoxContainer/ContentContainer/AudioContent")
@onready var video_content: Control = get_node_or_null("VBoxContainer/ContentContainer/VideoContent")
@onready var gameplay_content: Control = get_node_or_null("VBoxContainer/ContentContainer/GameplayContent")
@onready var accessibility_content: Control = get_node_or_null("VBoxContainer/ContentContainer/AccessibilityContent")

# Footer buttons
@onready var reset_button: Button = get_node_or_null("VBoxContainer/FooterContainer/ResetButton")
@onready var save_button: Button = get_node_or_null("VBoxContainer/FooterContainer/SaveButton")
@onready var back_button: Button = get_node_or_null("VBoxContainer/FooterContainer/BackButton")

# Volume sliders (se buscan dinámicamente)
var master_slider: VolumeSlider
var music_slider: VolumeSlider
var sfx_slider: VolumeSlider

# Video options
@onready var resolution_option: OptionButton = get_node_or_null("VBoxContainer/ContentContainer/VideoContent/SectionPanel/MarginContainer/VBoxContainer/ResolutionRow/ResolutionOption")
@onready var quality_option: OptionButton = get_node_or_null("VBoxContainer/ContentContainer/VideoContent/SectionPanel/MarginContainer/VBoxContainer/QualityRow/QualityOption")
@onready var fullscreen_check: CheckBox = get_node_or_null("VBoxContainer/ContentContainer/VideoContent/SectionPanel/MarginContainer/VBoxContainer/FullscreenRow/FullscreenCheck")
@onready var vsync_check: CheckBox = get_node_or_null("VBoxContainer/ContentContainer/VideoContent/SectionPanel/MarginContainer/VBoxContainer/VsyncRow/VsyncCheck")

# Gameplay options
@onready var vibration_check: CheckBox = get_node_or_null("VBoxContainer/ContentContainer/GameplayContent/SectionPanel/MarginContainer/VBoxContainer/VibrationRow/VibrationCheck")
@onready var auto_aim_check: CheckBox = get_node_or_null("VBoxContainer/ContentContainer/GameplayContent/SectionPanel/MarginContainer/VBoxContainer/AutoAimRow/AutoAimCheck")
@onready var sensitivity_slider: HSlider = get_node_or_null("VBoxContainer/ContentContainer/GameplayContent/SectionPanel/MarginContainer/VBoxContainer/SensitivityContainer/SensitivitySlider")
@onready var sensitivity_value_label: Label = get_node_or_null("VBoxContainer/ContentContainer/GameplayContent/SectionPanel/MarginContainer/VBoxContainer/SensitivityContainer/SensitivityHeader/ValueLabel")

# Accessibility options
@onready var language_option: OptionButton = get_node_or_null("VBoxContainer/ContentContainer/AccessibilityContent/SectionPanel/MarginContainer/VBoxContainer/LanguageRow/LanguageOption")
@onready var subtitles_check: CheckBox = get_node_or_null("VBoxContainer/ContentContainer/AccessibilityContent/SectionPanel/MarginContainer/VBoxContainer/SubtitlesRow/SubtitlesCheck")

# ==================== ESTADO ====================

var current_tab: String = "audio"
var settings: Dictionary = {
	# Audio
	"master_volume": 80,
	"music_volume": 70,
	"sfx_volume": 90,
	
	# Video
	"fullscreen": false,
	"vsync": true,
	"resolution": "1920x1080",
	"quality": "high",
	
	# Gameplay
	"vibration": true,
	"auto_aim": false,
	"sensitivity": 50,
	
	# Accessibility
	"language": "es",
	"subtitles": true
}

# ==================== SETUP ====================

func _ready() -> void:
	print("⚙️ Options Menu V3 - Initializing...")
	
	# ✅ Validar que los nodos principales existan
	if not _validate_essential_nodes():
		push_error("OptionsMenu: Missing essential nodes!")
		return
	
	_setup_connections()
	
	# ✅ CRÍTICO: Buscar sliders DESPUÉS de que todo esté en el árbol
	await get_tree().process_frame
	_find_volume_sliders()
	
	_populate_video_options()
	_load_settings()
	_apply_settings_to_ui()
	
	# Conectar tab system si existe
	if tab_system:
		tab_system.tab_changed.connect(_on_tab_changed)
		_on_tab_changed("audio", 0)  # Activar tab inicial
	
	print("✅ Options Menu V3 initialized (with GraphicsManager)")

func _validate_essential_nodes() -> bool:
	"""✅ Validar que los nodos críticos existan"""
	var missing_nodes: Array[String] = []
	
	if not back_button:
		missing_nodes.append("BackButton")
	
	if missing_nodes.size() > 0:
		push_error("OptionsMenu: Missing nodes: ", missing_nodes)
		return false
	
	return true

func _setup_connections() -> void:
	# Footer buttons (validación individual)
	if reset_button:
		reset_button.pressed.connect(_on_reset_pressed)
	if save_button:
		save_button.pressed.connect(_on_save_pressed)
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	
	# Video options
	if resolution_option:
		resolution_option.item_selected.connect(_on_resolution_changed)
	if quality_option:
		quality_option.item_selected.connect(_on_quality_changed)
	if fullscreen_check:
		fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	if vsync_check:
		vsync_check.toggled.connect(_on_vsync_toggled)
	
	# Gameplay options
	if vibration_check:
		vibration_check.toggled.connect(_on_vibration_toggled)
	if auto_aim_check:
		auto_aim_check.toggled.connect(_on_auto_aim_toggled)
	if sensitivity_slider:
		sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	
	# Accessibility options
	if language_option:
		language_option.item_selected.connect(_on_language_changed)
	if subtitles_check:
		subtitles_check.toggled.connect(_on_subtitles_toggled)

func _find_volume_sliders() -> void:
	"""✅ CORREGIDO: Buscar VolumeSliders recursivamente"""
	print("🔍 Searching for VolumeSliders...")
	
	# Buscar en AudioContent
	if audio_content:
		master_slider = _find_slider_recursive(audio_content, "MasterVolumeSlider")
		music_slider = _find_slider_recursive(audio_content, "MusicVolumeSlider")
		sfx_slider = _find_slider_recursive(audio_content, "SFXVolumeSlider")
	
	if master_slider:
		print("  ✅ Master slider found")
	else:
		push_warning("  ⚠️ Master slider not found")
	
	if music_slider:
		print("  ✅ Music slider found")
	else:
		push_warning("  ⚠️ Music slider not found")
	
	if sfx_slider:
		print("  ✅ SFX slider found")
	else:
		push_warning("  ⚠️ SFX slider not found")

func _find_slider_recursive(node: Node, slider_name: String) -> VolumeSlider:
	"""Buscar VolumeSlider recursivamente en el árbol"""
	if node.name == slider_name and node is VolumeSlider:
		return node as VolumeSlider
	
	for child in node.get_children():
		var result = _find_slider_recursive(child, slider_name)
		if result:
			return result
	
	return null

# ==================== ✅ NUEVO: POBLAR OPCIONES DE VIDEO ====================

func _populate_video_options() -> void:
	"""Llenar los OptionButtons con las opciones de GraphicsManager"""
	
	if resolution_option:
		resolution_option.clear()
		var resolutions = GraphicsManager.get_resolution_list()
		for res in resolutions:
			resolution_option.add_item(res)
		print("  ✅ Populated ", resolutions.size(), " resolutions")
	
	if quality_option:
		quality_option.clear()
		var qualities = GraphicsManager.get_quality_list()
		for quality in qualities:
			quality_option.add_item(quality)
		print("  ✅ Populated ", qualities.size(), " quality presets")

# ==================== TAB SYSTEM ====================

func _on_tab_changed(tab_id: String, _tab_index: int) -> void:
	current_tab = tab_id
	
	# Ocultar todos los contenidos
	_hide_all_contents()
	
	# Mostrar solo el contenido activo
	match tab_id:
		"audio":
			if audio_content:
				audio_content.visible = true
		"video":
			if video_content:
				video_content.visible = true
		"gameplay":
			if gameplay_content:
				gameplay_content.visible = true
		"accessibility":
			if accessibility_content:
				accessibility_content.visible = true

func _hide_all_contents() -> void:
	if audio_content:
		audio_content.visible = false
	if video_content:
		video_content.visible = false
	if gameplay_content:
		gameplay_content.visible = false
	if accessibility_content:
		accessibility_content.visible = false

# ==================== SETTINGS MANAGEMENT ====================

func _load_settings() -> void:
	print("📂 Loading settings...")
	
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_PATH)
	
	if err == OK:
		# Cargar audio
		settings.master_volume = config.get_value("audio", "master_volume", 80)
		settings.music_volume = config.get_value("audio", "music_volume", 70)
		settings.sfx_volume = config.get_value("audio", "sfx_volume", 90)
		
		# ✅ NUEVO: Cargar desde GraphicsManager
		GraphicsManager.load_settings(config)
		
		# Sincronizar settings locales con GraphicsManager
		var gfx_settings = GraphicsManager.get_current_settings()
		settings.fullscreen = gfx_settings.fullscreen
		settings.vsync = gfx_settings.vsync
		settings.resolution = gfx_settings.resolution
		settings.quality = gfx_settings.quality
		
		# Cargar gameplay
		settings.vibration = config.get_value("gameplay", "vibration", true)
		settings.auto_aim = config.get_value("gameplay", "auto_aim", false)
		settings.sensitivity = config.get_value("gameplay", "sensitivity", 50)
		
		# Cargar accessibility
		settings.language = config.get_value("accessibility", "language", "es")
		settings.subtitles = config.get_value("accessibility", "subtitles", true)
		
		print("  ✅ Settings loaded")
	else:
		print("  ℹ️ No settings file, using defaults")

func _save_settings() -> void:
	print("💾 Saving settings...")
	
	var config = ConfigFile.new()
	
	# Audio
	config.set_value("audio", "master_volume", settings.master_volume)
	config.set_value("audio", "music_volume", settings.music_volume)
	config.set_value("audio", "sfx_volume", settings.sfx_volume)
	
	# ✅ NUEVO: Guardar desde GraphicsManager
	GraphicsManager.save_settings(config)
	
	# Gameplay
	config.set_value("gameplay", "vibration", settings.vibration)
	config.set_value("gameplay", "auto_aim", settings.auto_aim)
	config.set_value("gameplay", "sensitivity", settings.sensitivity)
	
	# Accessibility
	config.set_value("accessibility", "language", settings.language)
	config.set_value("accessibility", "subtitles", settings.subtitles)
	
	var err = config.save(SETTINGS_PATH)
	
	if err == OK:
		print("  ✅ Settings saved")
	else:
		push_error("  ❌ Failed to save settings: ", err)

func _apply_settings_to_ui() -> void:
	# ✅ Volume sliders - Cargar desde AudioServer directamente
	# NO usar settings guardados, usar valores actuales del AudioServer
	if master_slider:
		master_slider.load_from_audio_bus()
	if music_slider:
		music_slider.load_from_audio_bus()
	if sfx_slider:
		sfx_slider.load_from_audio_bus()
	
	# ✅ Video desde GraphicsManager
	if resolution_option:
		var res_index = GraphicsManager.get_resolution_index()
		resolution_option.selected = res_index
	
	if quality_option:
		var quality_index = GraphicsManager.get_quality_index()
		quality_option.selected = quality_index
	
	if fullscreen_check:
		fullscreen_check.button_pressed = settings.fullscreen
	if vsync_check:
		vsync_check.button_pressed = settings.vsync
	
	# Gameplay
	if vibration_check:
		vibration_check.button_pressed = settings.vibration
	if auto_aim_check:
		auto_aim_check.button_pressed = settings.auto_aim
	if sensitivity_slider:
		sensitivity_slider.value = settings.sensitivity
	
	# Accessibility
	if subtitles_check:
		subtitles_check.button_pressed = settings.subtitles

# ==================== CALLBACKS ====================

func _on_reset_pressed() -> void:
	print("🔄 Resetting to defaults...")
	
	# Valores por defecto
	settings = {
		"master_volume": 80,
		"music_volume": 70,
		"sfx_volume": 90,
		"fullscreen": false,
		"vsync": true,
		"resolution": "1920x1080",
		"quality": "high",
		"vibration": true,
		"auto_aim": false,
		"sensitivity": 50,
		"language": "es",
		"subtitles": true
	}
	
	# Resetear GraphicsManager
	GraphicsManager.set_resolution("1920x1080")
	GraphicsManager.set_quality("high")
	GraphicsManager.set_fullscreen(false)
	GraphicsManager.set_vsync(true)
	
	_apply_settings_to_ui()
	
	if AudioManager:
		AudioManager.play_ui_click()

func _on_save_pressed() -> void:
	_save_settings()
	
	if AudioManager:
		AudioManager.play_ui_confirm()

func _on_back_pressed() -> void:
	# ✅ CORREGIDO: Detectar parent correctamente
	var parent = get_parent()
	
	print("🔙 Back button pressed, parent: ", parent.name if parent else "null")
	
	# Caso 1: Estamos en InGameMenu
	if parent is InGameMenu:
		print("  → Closing options in InGameMenu")
		parent.close_options()
	
	# Caso 2: Estamos en MainMenu
	elif parent and parent.has_method("show_main_menu"):
		print("  → Returning to main menu")
		parent.show_main_menu()
	
	# Caso 3: Fallback - solo ocultar
	else:
		print("  → Fallback: hiding options panel")
		visible = false
	
	if AudioManager:
		AudioManager.play_ui_back()

# ==================== ✅ VIDEO CALLBACKS (AHORA FUNCIONALES) ====================

func _on_resolution_changed(index: int) -> void:
	print("🖥️ Resolution changed to index: ", index)
	
	var resolutions = GraphicsManager.get_resolution_list()
	if index >= 0 and index < resolutions.size():
		var selected_resolution = resolutions[index]
		GraphicsManager.set_resolution(selected_resolution)
		settings.resolution = selected_resolution
		
		print("  ✅ Applied: ", selected_resolution)
		
		if AudioManager:
			AudioManager.play_ui_click()

func _on_quality_changed(index: int) -> void:
	print("🎨 Quality changed to index: ", index)
	
	var quality_key = GraphicsManager.get_quality_key_from_index(index)
	GraphicsManager.set_quality(quality_key)
	settings.quality = quality_key
	
	print("  ✅ Applied: ", quality_key)
	
	if AudioManager:
		AudioManager.play_ui_click()

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	print("🖥️ Fullscreen toggled: ", toggled_on)
	
	settings.fullscreen = toggled_on
	GraphicsManager.set_fullscreen(toggled_on)
	
	if AudioManager:
		AudioManager.play_ui_click()

func _on_vsync_toggled(toggled_on: bool) -> void:
	print("🔄 VSync toggled: ", toggled_on)
	
	settings.vsync = toggled_on
	GraphicsManager.set_vsync(toggled_on)
	
	if AudioManager:
		AudioManager.play_ui_click()

# ==================== GAMEPLAY CALLBACKS ====================

func _on_vibration_toggled(toggled_on: bool) -> void:
	settings.vibration = toggled_on

func _on_auto_aim_toggled(toggled_on: bool) -> void:
	settings.auto_aim = toggled_on

func _on_sensitivity_changed(value: float) -> void:
	settings.sensitivity = value
	
	# Actualizar label de valor
	if sensitivity_value_label:
		sensitivity_value_label.text = str(int(value))

# ==================== ACCESSIBILITY CALLBACKS ====================

func _on_language_changed(_index: int) -> void:
	# Implementar según tu sistema de localización
	pass

func _on_subtitles_toggled(toggled_on: bool) -> void:
	settings.subtitles = toggled_on
