extends Control
class_name LoadingScreen

## 🎮 LOADING SCREEN V3 - Pantalla de carga funcional
## Carga real del juego mientras se muestran los controles

# ==================== CONFIGURACIÓN ====================

@export_group("Timing")
@export var total_loading_time: float = 150.0  # Reducido para mejor experiencia
@export var minimum_display_time: float = 100.0
@export var message_rotation_speed: float = 0.8

@export_group("Visual")
@export var background_color: Color = Color(0.118, 0.227, 0.373)
@export var corporate_blue: Color = Color(0.118, 0.227, 0.373)
@export var accent_color: Color = Color(0.889, 0.752, 0.247)
@export var card_color: Color = Color(0.95, 0.93, 0.9)

@export_group("Messages")
@export var loading_messages: Array[String] = [
	"Generando mapa procedural...",
	"Creando enemigos...",
	"Configurando física...",
	"Preparando sistema de combate...",
	"Cargando assets gráficos...",
	"Inicializando IA...",
	"Preparando sistema de rondas...",
	"Configurando audio...",
	"Estableciendo spawn points...",
	"Cargando interfaz de usuario..."
]

# ==================== REFERENCIAS UI ====================

# Header
@onready var header_container: PanelContainer = $HeaderContainer
@onready var logo_icon: Label = $HeaderContainer/HBox/IconPanel/Icon
@onready var title_label: Label = $HeaderContainer/HBox/TextContainer/Title
@onready var version_label: Label = $HeaderContainer/HBox/TextContainer/Version

# Main Card
@onready var main_card: PanelContainer = $CenterContainer/MainCard
@onready var loading_icon: Label = $CenterContainer/MainCard/VBox/LoadingSection/HBox/SpinnerContainer/LoadingIcon
@onready var message_label: Label = $CenterContainer/MainCard/VBox/LoadingSection/HBox/MessageContainer/Message
@onready var dots_label: Label = $CenterContainer/MainCard/VBox/LoadingSection/HBox/MessageContainer/Dots

# Progress
@onready var progress_value: Label = $CenterContainer/MainCard/VBox/ProgressSection/ProgressHeader/Value
@onready var progress_bar: ProgressBar = $CenterContainer/MainCard/VBox/ProgressSection/ProgressBarContainer/Bar
@onready var progress_fill: ColorRect = $CenterContainer/MainCard/VBox/ProgressSection/ProgressBarContainer/Bar/Fill

# Status Indicators
@onready var server_indicator: ColorRect = $CenterContainer/MainCard/VBox/StatusSection/Status1/Indicator
@onready var data_indicator: ColorRect = $CenterContainer/MainCard/VBox/StatusSection/Status2/Indicator
@onready var resources_indicator: ColorRect = $CenterContainer/MainCard/VBox/StatusSection/Status3/Indicator

# Info Sections
@onready var employee_name: Label = $CenterContainer/MainCard/VBox/ContentHBox/LeftPanel/EmployeeSection/Content/VBox/HBox/Info/NameLabel
@onready var employee_role: Label = $CenterContainer/MainCard/VBox/ContentHBox/LeftPanel/EmployeeSection/Content/VBox/HBox/Info/RoleLabel
@onready var destination_name: Label = $CenterContainer/MainCard/VBox/ContentHBox/LeftPanel/DestinationSection/Content/VBox/LocationLabel
@onready var objective_label: Label = $CenterContainer/MainCard/VBox/ContentHBox/LeftPanel/DestinationSection/Content/VBox/ObjectiveLabel

# Demos
@onready var movement_demo: Control = $CenterContainer/MainCard/VBox/ContentHBox/RightPanel/ControlsSection/DemosContainer/MovementDemo
@onready var comm_demo: Control = $CenterContainer/MainCard/VBox/ContentHBox/RightPanel/ControlsSection/DemosContainer/CommDemo

# Floating Documents
@onready var floating_container: Control = $FloatingDocuments

# Tip
@onready var tip_label: Label = $CenterContainer/MainCard/VBox/TipSection/HBox/TipText

# Footer
@onready var footer_label: Label = $FooterLabel

# Progress percentage in header
@onready var header_percent: Label = $HeaderContainer/HBox/ProgressInfo/Percent

# Timers
@onready var skip_timer: Timer = $SkipTimer

# ==================== ESTADO ====================

var current_progress: float = 0.0
var is_loading: bool = false
var can_skip: bool = false
var target_scene_path: String = ""
var loading_start_time: float = 0.0

var current_message_index: int = 0
var message_timer: float = 0.0
var dots_timer: float = 0.0
var current_dots: int = 0

var floating_docs: Array[Control] = []
var spinner_rotation: float = 0.0

# Variables para carga real
var loading_thread: Thread = null
var scene_to_load: PackedScene = null
var loading_complete: bool = false
var loading_started_flag: bool = false  # Cambiado de "loading_started" a "loading_started_flag"

# ==================== SEÑALES ====================

signal loading_begun()  # Cambiado de "loading_started" a "loading_begun"
signal loading_progress(progress: float)
signal loading_completed(scene: PackedScene)
signal loading_skipped()

# ==================== SETUP ====================

func _ready() -> void:
	hide()
	_setup_floating_documents()
	_apply_theme()
	
	# Configurar pivote del icono de carga para que gire correctamente
	if loading_icon:
		loading_icon.pivot_offset = loading_icon.size / 2
	
	if skip_timer:
		skip_timer.timeout.connect(_on_skip_timer_timeout)
	
	print("🎮 LoadingScreen V3 inicializado - Sistema de carga real activado")

func _setup_floating_documents() -> void:
	if not floating_container:
		return
	
	var doc_emojis = ["📄", "📋", "📊", "📈", "📉", "🗂️"]
	
	for i in range(6):
		var doc = Label.new()
		doc.text = doc_emojis[i % doc_emojis.size()]
		doc.add_theme_font_size_override("font_size", 32)
		doc.modulate.a = 0.2
		
		var x = 100 + i * 200
		var y = 100 + (i % 3) * 200
		doc.position = Vector2(x, y)
		
		floating_container.add_child(doc)
		floating_docs.append(doc)

func _apply_theme() -> void:
	if header_container:
		var style = StyleBoxFlat.new()
		style.bg_color = corporate_blue
		header_container.add_theme_stylebox_override("panel", style)
	
	if logo_icon:
		logo_icon.text = "☕"
		logo_icon.add_theme_color_override("font_color", accent_color)
	
	if title_label:
		title_label.text = "COFFEEBREAKERS"
		title_label.add_theme_color_override("font_color", Color.WHITE)
	
	if version_label:
		version_label.text = "Sistema de Gestión v0.9.0"
		version_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	
	if main_card:
		var style = StyleBoxFlat.new()
		style.bg_color = card_color
		style.corner_radius_top_left = 0
		style.corner_radius_top_right = 0
		style.corner_radius_bottom_left = 4
		style.corner_radius_bottom_right = 4
		main_card.add_theme_stylebox_override("panel", style)

# ==================== CARGA REAL ====================

func start_loading(scene_name: String) -> void:
	if is_loading:
		return
	
	# Obtener ruta de la escena
	var scene_path = _get_scene_path(scene_name)
	if scene_path == "":
		print("❌ Error: No se encontró la escena ", scene_name)
		return
	
	target_scene_path = scene_path
	is_loading = true
	loading_started_flag = false  # Usando el nuevo nombre
	loading_complete = false
	can_skip = false
	current_progress = 0.0
	loading_start_time = Time.get_ticks_msec() / 1000.0
	current_message_index = 0
	
	show()
	modulate.a = 1.0
	
	# Cargar contenido de la UI
	_load_content()
	set_process(true)
	
	# Iniciar carga en background
	_start_background_loading()
	
	loading_begun.emit()  # Emitiendo la señal con el nuevo nombre
	
	print("═══════════════════════════════════════")
	print("Loading Screen V3: Carga real iniciada")
	print("  Escena: ", scene_name)
	print("  Ruta: ", scene_path)
	print("═══════════════════════════════════════")

func _get_scene_path(scene_name: String) -> String:
	match scene_name:
		"game":
			return "res://scenes/main.tscn"
		"main_menu":
			return "res://scenes/ui/menus/main_menu.tscn"
		"game_mode_menu":
			return "res://scenes/ui/menus/game_mode_menu.tscn"
		"character_selection":
			return "res://scenes/character_selection.tscn"
		_:
			return ""

func _start_background_loading() -> void:
	# Crear thread para carga en background
	loading_thread = Thread.new()
	var error = loading_thread.start(_load_scene_in_background)
	
	if error != OK:
		print("❌ Error al iniciar thread de carga: ", error)
		# Fallback: cargar en el thread principal
		call_deferred("_load_scene_sync")

func _load_scene_sync() -> void:
	# Carga síncrona en el thread principal (fallback)
	print("📦 Cargando escena de forma síncrona: ", target_scene_path)
	
	# Simular progreso de carga
	for i in range(10):
		await get_tree().create_timer(0.1).timeout
		current_progress = (i + 1) * 0.1
	
	# Cargar la escena
	scene_to_load = load(target_scene_path) as PackedScene
	
	if scene_to_load:
		print("✅ Escena cargada correctamente (síncrono)")
		loading_complete = true
	else:
		print("❌ Error al cargar la escena (síncrono)")

func _load_scene_in_background() -> void:
	# Carga en el thread de background
	print("📦 Cargando escena en background: ", target_scene_path)
	
	# Simular pasos de carga para mostrar progreso
	var steps = [
		{"name": "Preparando sistema", "weight": 0.1},
		{"name": "Cargando assets", "weight": 0.2},
		{"name": "Generando mapa", "weight": 0.25},
		{"name": "Creando enemigos", "weight": 0.15},
		{"name": "Configurando física", "weight": 0.1},
		{"name": "Inicializando IA", "weight": 0.1},
		{"name": "Preparando audio", "weight": 0.05},
		{"name": "Configurando UI", "weight": 0.05}
	]
	
	var total_progress = 0.0
	
	for i in range(steps.size()):
		# Pequeña pausa para simular trabajo
		OS.delay_msec(100)  # 100ms por paso
		
		total_progress += steps[i]["weight"]
		
		# Actualizar progreso (debe hacerse en el thread principal)
		call_deferred("_update_progress_from_thread", total_progress)
	
	# Cargar la escena real
	var loaded_resource = load(target_scene_path)
	
	if loaded_resource is PackedScene:
		scene_to_load = loaded_resource
		print("✅ Escena cargada correctamente en background")
		call_deferred("_mark_loading_complete")
	else:
		print("❌ Error al cargar la escena en background")

func _update_progress_from_thread(progress: float) -> void:
	current_progress = progress

func _mark_loading_complete() -> void:
	loading_complete = true

# ==================== CARGA DE CONTENIDO UI ====================

func _load_content() -> void:
	_load_employee_info()
	_load_destination_info()
	_load_random_tip()
	_start_demos()
	
	if skip_timer:
		skip_timer.start(minimum_display_time)

func _load_random_tip() -> void:
	if not tip_label:
		return
	
	var tips = [
		"💡 Consejo: Mantén distancia de los enemigos con aura roja.",
		"💡 Consejo: Usa la rueda de comunicación para coordinar ataques.",
		"💡 Consejo: Las curas son más efectivas en grupo.",
		"💡 Consejo: Explora los bordes del mapa para encontrar recursos.",
		"💡 Consejo: Cada personaje tiene habilidades únicas, ¡aprovéchalas!"
	]
	
	if tips.size() > 0:
		var random_tip = tips[randi() % tips.size()]
		tip_label.text = random_tip

func _load_employee_info() -> void:
	if not employee_name:
		return
	
	var char_name = "Sellador"
	var char_role = "DPS Melee"
	
	if has_node("/root/PlayerManager"):
		char_name = PlayerManager.get_character_name()
		var char_type = PlayerManager.get_selected_character()
		
		match char_type:
			"knight":
				char_role = "Tanque"
			"archer":
				char_role = "DPS Rango"
			"cleric":
				char_role = "Sanador"
			_:
				char_role = str(char_type).capitalize()
	
	employee_name.text = char_name
	employee_role.text = char_role

func _load_destination_info() -> void:
	if not destination_name:
		return
	
	destination_name.text = "Oficinas Corporativas"
	objective_label.text = "Objetivo: Sobrevivir a las rondas de trabajo"

func _start_demos() -> void:
	if movement_demo and movement_demo.has_method("start_demo"):
		movement_demo.start_demo()
	
	if comm_demo and comm_demo.has_method("start_demo"):
		comm_demo.start_demo()

# ==================== PROCESS ====================

func _process(delta: float) -> void:
	if not is_loading:
		return
	# Calcular tiempo transcurrido
	var elapsed = (Time.get_ticks_msec() / 1000.0) - loading_start_time
	
	# Si la carga real terminó pero no ha pasado el tiempo mínimo, esperar
	if loading_complete and elapsed < minimum_display_time:
		# Mantener progreso al máximo hasta que pase el tiempo mínimo
		current_progress = min(0.99, elapsed / minimum_display_time)
	# Si ya pasó el tiempo mínimo y la carga está completa, ir a 100%
	elif loading_complete and elapsed >= minimum_display_time:
		current_progress = 1.0
	
	# Actualizar UI
	_update_progress_display()
	_update_status_indicators()
	_update_messages(delta)
	_update_dots(delta)
	_update_spinner(delta)
	_animate_floating_docs(delta)
	
	# Verificar si la carga ha terminado
	if current_progress >= 1.0 and loading_complete and scene_to_load != null:
		complete_loading()

func _update_progress_display() -> void:
	var percent = int(current_progress * 100)
	
	if progress_value:
		progress_value.text = str(percent) + "%"
	
	if header_percent:
		header_percent.text = str(percent) + "%"
	
	if progress_bar:
		progress_bar.value = percent
	
	if progress_fill:
		progress_fill.size.x = progress_bar.size.x * current_progress

func _update_status_indicators() -> void:
	var active_color = Color(0.35, 0.8, 0.35)  # Verde
	var inactive_color = Color(0.5, 0.5, 0.5)  # Gris
	
	if server_indicator:
		server_indicator.color = active_color if current_progress > 0.2 else inactive_color
	
	if data_indicator:
		data_indicator.color = active_color if current_progress > 0.5 else inactive_color
	
	if resources_indicator:
		resources_indicator.color = active_color if current_progress > 0.8 else inactive_color

func _update_messages(delta: float) -> void:
	message_timer += delta
	
	if message_timer >= message_rotation_speed:
		message_timer = 0.0
		current_message_index = (current_message_index + 1) % loading_messages.size()
		
		if message_label:
			message_label.text = loading_messages[current_message_index]

func _update_dots(delta: float) -> void:
	dots_timer += delta
	
	if dots_timer >= 0.4:
		dots_timer = 0.0
		current_dots = (current_dots + 1) % 4
		
		if dots_label:
			var dots_text = ""
			for i in range(current_dots):
				dots_text += "."
			dots_label.text = dots_text

func _update_spinner(delta: float) -> void:
	if not loading_icon:
		return
	
	spinner_rotation += delta * 2.0
	loading_icon.rotation = spinner_rotation

func _animate_floating_docs(delta: float) -> void:
	for i in range(floating_docs.size()):
		var doc = floating_docs[i]
		if not is_instance_valid(doc):
			continue
		
		var speed = 30.0 + i * 10.0
		var amplitude = 20.0
		var offset = i * 0.5
		
		doc.position.y += sin(Time.get_ticks_msec() / 1000.0 * speed + offset) * amplitude * delta

func _input(event: InputEvent) -> void:
	if not is_loading or not can_skip:
		return
	
	if event.is_action_pressed("ui_accept"):  # SPACE
		skip_loading()

func skip_loading() -> void:
	if not can_skip or not is_loading:
		return
	
	print("Loading Screen: Saltado por el jugador")
	loading_skipped.emit()
	
	# Forzar finalización
	current_progress = 1.0
	loading_complete = true
	complete_loading()

func complete_loading() -> void:
	if not is_loading:
		return
	
	# Esperar a que termine el thread de carga si existe
	if loading_thread and loading_thread.is_started():
		loading_thread.wait_to_finish()
	
	is_loading = false
	set_process(false)
	
	print("Loading Screen V3: Carga completada")
	
	# Detener demos
	if movement_demo and movement_demo.has_method("stop_demo"):
		movement_demo.stop_demo()
	
	if comm_demo and comm_demo.has_method("stop_demo"):
		comm_demo.stop_demo()
	
	# Fade out
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	await tween.finished
	
	hide()
	loading_completed.emit(scene_to_load)

func _on_skip_timer_timeout() -> void:
	can_skip = true
	
	if footer_label:
		footer_label.text = "Presiona ESPACIO para saltar"
		footer_label.add_theme_color_override("font_color", accent_color)
