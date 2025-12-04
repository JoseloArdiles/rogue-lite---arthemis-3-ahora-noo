extends Panel

# Referencias a controles (con verificación de null)
@onready var master_volume_slider: HSlider = get_node_or_null("VBoxContainer/MasterVolume/VolumeSlider")
@onready var master_volume_label: Label = get_node_or_null("VBoxContainer/MasterVolume/ValueLabel")

@onready var music_volume_slider: HSlider = get_node_or_null("VBoxContainer/MusicVolume/VolumeSlider")
@onready var music_volume_label: Label = get_node_or_null("VBoxContainer/MusicVolume/ValueLabel")

@onready var sfx_volume_slider: HSlider = get_node_or_null("VBoxContainer/SFXVolume/VolumeSlider")
@onready var sfx_volume_label: Label = get_node_or_null("VBoxContainer/SFXVolume/ValueLabel")

@onready var fullscreen_check: CheckButton = get_node_or_null("VBoxContainer/FullscreenOption/CheckButton")
@onready var vsync_check: CheckButton = get_node_or_null("VBoxContainer/VsyncOption/CheckButton")

@onready var back_button: Button = get_node_or_null("VBoxContainer/BackButton")

# Audio buses
const MASTER_BUS = "Master"
const MUSIC_BUS = "Music"
const SFX_BUS = "SFX"

# 🆕 Settings file path
const SETTINGS_PATH = "user://settings.cfg"

func _ready() -> void:
	# Conectar señales solo si los nodos existen
	if master_volume_slider:
		master_volume_slider.value_changed.connect(_on_master_volume_changed)
	if music_volume_slider:
		music_volume_slider.value_changed.connect(_on_music_volume_changed)
	if sfx_volume_slider:
		sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	
	# 🆕 Conectar señales de pantalla completa y vsync
	if fullscreen_check:
		fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	if vsync_check:
		vsync_check.toggled.connect(_on_vsync_toggled)
	
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	
	# Cargar configuración guardada
	load_settings()
	
	print("Options Menu initialized")

# ==================== 💾 LOAD/SAVE SETTINGS ====================

func load_settings() -> void:
	print("📂 Loading settings...")
	
	# Intentar cargar desde archivo de configuración
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_PATH)
	
	if err == OK:
		print("  ✅ Settings file found")
		
		# Cargar volúmenes
		var master_vol = config.get_value("audio", "master_volume", 0.0)
		var music_vol = config.get_value("audio", "music_volume", 0.0)
		var sfx_vol = config.get_value("audio", "sfx_volume", 0.0)
		
		# Aplicar volúmenes a los buses
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MASTER_BUS), master_vol)
		
		var music_bus = AudioServer.get_bus_index(MUSIC_BUS)
		if music_bus != -1:
			AudioServer.set_bus_volume_db(music_bus, music_vol)
		
		var sfx_bus = AudioServer.get_bus_index(SFX_BUS)
		if sfx_bus != -1:
			AudioServer.set_bus_volume_db(sfx_bus, sfx_vol)
		
		# Actualizar sliders
		if master_volume_slider:
			master_volume_slider.value = db_to_linear(master_vol) * 100
		if music_volume_slider:
			music_volume_slider.value = db_to_linear(music_vol) * 100
		if sfx_volume_slider:
			sfx_volume_slider.value = db_to_linear(sfx_vol) * 100
		
		# 🆕 Cargar configuración de pantalla
		var is_fullscreen = config.get_value("display", "fullscreen", false)
		var is_vsync_enabled = config.get_value("display", "vsync", true)
		
		# Aplicar configuración de pantalla
		_apply_fullscreen(is_fullscreen)
		_apply_vsync(is_vsync_enabled)
		
		# Actualizar checkboxes
		if fullscreen_check:
			fullscreen_check.button_pressed = is_fullscreen
		if vsync_check:
			vsync_check.button_pressed = is_vsync_enabled
		
		print("  → Settings loaded from file")
	else:
		print("  ℹ️ No settings file found, using defaults")
		
		# Cargar valores actuales del sistema
		var master_volume = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(MASTER_BUS))
		var music_bus = AudioServer.get_bus_index(MUSIC_BUS)
		var music_volume = -10.0
		if music_bus != -1:
			music_volume = AudioServer.get_bus_volume_db(music_bus)
		
		var sfx_bus = AudioServer.get_bus_index(SFX_BUS)
		var sfx_volume = -10.0
		if sfx_bus != -1:
			sfx_volume = AudioServer.get_bus_volume_db(sfx_bus)
		
		# Convertir de dB a porcentaje (0-100) solo si los sliders existen
		if master_volume_slider:
			master_volume_slider.value = db_to_linear(master_volume) * 100
		if music_volume_slider:
			music_volume_slider.value = db_to_linear(music_volume) * 100
		if sfx_volume_slider:
			sfx_volume_slider.value = db_to_linear(sfx_volume) * 100
		
		# 🆕 Cargar estado actual de pantalla
		if fullscreen_check:
			fullscreen_check.button_pressed = _is_fullscreen()
		if vsync_check:
			vsync_check.button_pressed = _is_vsync_enabled()
	
	# Actualizar labels
	update_volume_labels()

func save_settings() -> void:
	print("💾 Saving settings...")
	
	var config = ConfigFile.new()
	
	# Guardar volúmenes
	config.set_value("audio", "master_volume", AudioServer.get_bus_volume_db(AudioServer.get_bus_index(MASTER_BUS)))
	
	var music_bus = AudioServer.get_bus_index(MUSIC_BUS)
	if music_bus != -1:
		config.set_value("audio", "music_volume", AudioServer.get_bus_volume_db(music_bus))
	
	var sfx_bus = AudioServer.get_bus_index(SFX_BUS)
	if sfx_bus != -1:
		config.set_value("audio", "sfx_volume", AudioServer.get_bus_volume_db(sfx_bus))
	
	# 🆕 Guardar configuración de pantalla
	config.set_value("display", "fullscreen", _is_fullscreen())
	config.set_value("display", "vsync", _is_vsync_enabled())
	
	# Guardar al archivo
	var err = config.save(SETTINGS_PATH)
	
	if err == OK:
		print("  ✅ Settings saved successfully")
	else:
		push_error("  ❌ Failed to save settings: " + str(err))

# ==================== 🔊 AUDIO CALLBACKS ====================

func _on_master_volume_changed(value: float) -> void:
	var db = linear_to_db(value / 100.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MASTER_BUS), db)
	if master_volume_label:
		master_volume_label.text = "%d%%" % int(value)
	save_settings()

func _on_music_volume_changed(value: float) -> void:
	var bus_idx = AudioServer.get_bus_index(MUSIC_BUS)
	if bus_idx != -1:
		var db = linear_to_db(value / 100.0)
		AudioServer.set_bus_volume_db(bus_idx, db)
	if music_volume_label:
		music_volume_label.text = "%d%%" % int(value)
	save_settings()

func _on_sfx_volume_changed(value: float) -> void:
	var bus_idx = AudioServer.get_bus_index(SFX_BUS)
	if bus_idx != -1:
		var db = linear_to_db(value / 100.0)
		AudioServer.set_bus_volume_db(bus_idx, db)
	if sfx_volume_label:
		sfx_volume_label.text = "%d%%" % int(value)
	save_settings()

func update_volume_labels() -> void:
	if master_volume_label and master_volume_slider:
		master_volume_label.text = "%d%%" % int(master_volume_slider.value)
	if music_volume_label and music_volume_slider:
		music_volume_label.text = "%d%%" % int(music_volume_slider.value)
	if sfx_volume_label and sfx_volume_slider:
		sfx_volume_label.text = "%d%%" % int(sfx_volume_slider.value)

# ==================== 🖥️ DISPLAY CALLBACKS ====================

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	print("🖥️ Fullscreen toggled: ", toggled_on)
	_apply_fullscreen(toggled_on)
	save_settings()

func _on_vsync_toggled(toggled_on: bool) -> void:
	print("🔄 VSync toggled: ", toggled_on)
	_apply_vsync(toggled_on)
	save_settings()

# ==================== 🖥️ DISPLAY HELPERS ====================

func _apply_fullscreen(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		print("  ✅ Fullscreen enabled")
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		print("  ✅ Windowed mode enabled")

func _apply_vsync(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		print("  ✅ VSync enabled")
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		print("  ✅ VSync disabled")

func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func _is_vsync_enabled() -> bool:
	return DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED

# ==================== 🔙 BACK BUTTON ====================

func _on_back_pressed() -> void:
	# Detectar si estamos en el menú in-game o en el menú principal
	var parent = get_parent()
	
	# Si el padre es InGameMenu
	if parent is InGameMenu:
		parent.close_options()
	# Si el padre tiene el método show_main_menu (MainMenu)
	elif parent.has_method("show_main_menu"):
		parent.show_main_menu()
	else:
		# Fallback: simplemente ocultar
		visible = false
	
	if AudioManager:
		AudioManager.play_ui_back()

# ==================== 🛠️ AUDIO CONVERSION HELPERS ====================

func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)

func linear_to_db(linear: float) -> float:
	if linear <= 0:
		return -80.0
	return 20.0 * log(linear) / log(10)
