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

func _ready() -> void:
	# Conectar señales solo si los nodos existen
	if master_volume_slider:
		master_volume_slider.value_changed.connect(_on_master_volume_changed)
	if music_volume_slider:
		music_volume_slider.value_changed.connect(_on_music_volume_changed)
	if sfx_volume_slider:
		sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	
	if fullscreen_check:
		fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	if vsync_check:
		vsync_check.toggled.connect(_on_vsync_toggled)
	
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	
	# Cargar configuración guardada
	load_settings()
	
	print("Options Menu initialized")

func load_settings() -> void:
	# Cargar volumen
	var master_volume = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(MASTER_BUS))
	# Se usa -10.0 (float) en lugar de -10 (int) para que el valor de reserva sea compatible (float)
	# con el valor devuelto por AudioServer.get_bus_volume_db(), eliminando el warning de tipos.
	var music_volume = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS)) if AudioServer.get_bus_index(MUSIC_BUS) != -1 else -10.0
	# Se usa -10.0 (float) en lugar de -10 (int) para que el valor de reserva sea compatible (float)
	# con el valor devuelto por AudioServer.get_bus_volume_db(), eliminando el warning de tipos.
	var sfx_volume = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(SFX_BUS)) if AudioServer.get_bus_index(SFX_BUS) != -1 else -10.0
	
	# Convertir de dB a porcentaje (0-100) solo si los sliders existen
	if master_volume_slider:
		master_volume_slider.value = db_to_linear(master_volume) * 100
	if music_volume_slider:
		music_volume_slider.value = db_to_linear(music_volume) * 100
	if sfx_volume_slider:
		sfx_volume_slider.value = db_to_linear(sfx_volume) * 100
	
	# Actualizar labels
	update_volume_labels()
	
	# Cargar configuración de pantalla
	if fullscreen_check:
		fullscreen_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if vsync_check:
		vsync_check.button_pressed = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED

func _on_master_volume_changed(value: float) -> void:
	var db = linear_to_db(value / 100.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MASTER_BUS), db)
	if master_volume_label:
		master_volume_label.text = "%d%%" % int(value)

func _on_music_volume_changed(value: float) -> void:
	var bus_idx = AudioServer.get_bus_index(MUSIC_BUS)
	if bus_idx != -1:
		var db = linear_to_db(value / 100.0)
		AudioServer.set_bus_volume_db(bus_idx, db)
	if music_volume_label:
		music_volume_label.text = "%d%%" % int(value)

func _on_sfx_volume_changed(value: float) -> void:
	var bus_idx = AudioServer.get_bus_index(SFX_BUS)
	if bus_idx != -1:
		var db = linear_to_db(value / 100.0)
		AudioServer.set_bus_volume_db(bus_idx, db)
	if sfx_volume_label:
		sfx_volume_label.text = "%d%%" % int(value)

func update_volume_labels() -> void:
	if master_volume_label and master_volume_slider:
		master_volume_label.text = "%d%%" % int(master_volume_slider.value)
	if music_volume_label and music_volume_slider:
		music_volume_label.text = "%d%%" % int(music_volume_slider.value)
	if sfx_volume_label and sfx_volume_slider:
		sfx_volume_label.text = "%d%%" % int(sfx_volume_slider.value)

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _on_vsync_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

func _on_back_pressed() -> void:
	# Volver al menú principal
	var main_menu = get_parent()
	if main_menu.has_method("show_main_menu"):
		main_menu.show_main_menu()

# Helpers para conversión de volumen
func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)

func linear_to_db(linear: float) -> float:
	if linear <= 0:
		return -80.0
	return 20.0 * log(linear) / log(10)
