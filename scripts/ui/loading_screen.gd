extends Control
class_name LoadingScreen

## Sistema de pantalla de carga configurable
## Muestra controles, party info y progreso de carga

# ==================== CONFIGURACIÓN ====================

@export_group("Timing")
## Tiempo total de la pantalla de carga (segundos)
@export var total_loading_time: float = 4.0

## Tiempo mínimo antes de permitir skip (segundos)
@export var minimum_display_time: float = 2.0

## Velocidad de actualización de la barra (veces por segundo)
@export var update_rate: float = 30.0

@export_group("Visual")
## Color del fondo
@export var background_color: Color = Color.BLACK

## Color primario (dorado por defecto)
@export var primary_color: Color = Color(0.889, 0.752, 0.247, 1.0)

## Color secundario (blanco por defecto)
@export var secondary_color: Color = Color.WHITE

## Texto del logo/header
@export var header_text: String = "⚔️ LOADING ⚔️"

@export_group("Content")
## Mostrar sección de controles
@export var show_controls: bool = true

## Mostrar sección de party
@export var show_party_info: bool = true

## Mostrar información de rounds
@export var show_round_info: bool = true

## Permitir skip con SPACE
@export var allow_skip: bool = true

# ==================== REFERENCIAS ====================

# UI Principal
@onready var background: ColorRect = $Background
@onready var logo_label: Label = $Container/MainVBox/Header/Logo

# Paneles
@onready var left_panel: PanelContainer = $Container/MainVBox/ContentHBox/LeftPanel
@onready var right_panel: PanelContainer = $Container/MainVBox/ContentHBox/RightPanel

# Demos
@onready var wasd_demo: Control = $Container/MainVBox/ContentHBox/LeftPanel/ControlsVBox/MovementSection/WASDDemo
@onready var comm_demo: Control = $Container/MainVBox/ContentHBox/LeftPanel/ControlsVBox/CommSection/CommWheelDemo

# Party Info
@onready var party_list: VBoxContainer = $Container/MainVBox/ContentHBox/RightPanel/InfoVBox/PartySection/PartyList

# Round Info
@onready var round_number_label: Label = $Container/MainVBox/ContentHBox/RightPanel/InfoVBox/RoundSection/RoundNumber
@onready var round_duration_label: Label = $Container/MainVBox/ContentHBox/RightPanel/InfoVBox/RoundSection/RoundDuration
@onready var round_objective_label: Label = $Container/MainVBox/ContentHBox/RightPanel/InfoVBox/RoundSection/RoundObjective

# Progress
@onready var progress_bar: ProgressBar = $Container/MainVBox/ProgressSection/ProgressBar
@onready var progress_label: Label = $Container/MainVBox/ProgressSection/ProgressLabel
@onready var skip_hint: Label = $Container/MainVBox/SkipHint

# Timers
@onready var skip_timer: Timer = $SkipTimer

# ==================== ESTADO ====================

var current_progress: float = 0.0
var is_loading: bool = false
var can_skip: bool = false
var target_scene: String = ""
var loading_start_time: float = 0.0

# ==================== SEÑALES ====================

signal loading_started()
# Si necesitas rastrear progreso en el futuro, descomenta la siguiente línea:
# signal loading_progress_updated(progress: float)
signal loading_completed()
signal loading_skipped()

# ==================== SETUP ====================

func _ready() -> void:
	# Ocultar por defecto
	hide()
	
	# Configurar colores
	apply_colors()
	
	# Configurar visibilidad de secciones
	apply_visibility()
	
	# Conectar señales
	if skip_timer:
		skip_timer.timeout.connect(_on_skip_timer_timeout)

func apply_colors() -> void:
	if background:
		background.color = background_color
	
	if logo_label:
		logo_label.text = header_text
		logo_label.add_theme_color_override("font_color", primary_color)
	
	if progress_bar:
		progress_bar.add_theme_color_override("font_color", primary_color)

func apply_visibility() -> void:
	if left_panel:
		left_panel.visible = show_controls
	
	if right_panel:
		right_panel.visible = show_party_info or show_round_info

# ==================== LOADING CONTROL ====================

## Iniciar pantalla de carga
func start_loading(scene_name: String) -> void:
	print("🔴 LoadingScreen.start_loading() CALLED!")
	print("  Scene: ", scene_name)
	print("  Already loading: ", is_loading)
	
	if is_loading:
		print("  ⚠️ Already loading, returning")
		return
	
	target_scene = scene_name
	is_loading = true
	can_skip = false
	current_progress = 0.0
	loading_start_time = Time.get_ticks_msec() / 1000.0
	
	show()
	modulate.a = 1.0  # Sin fade - ya viene del fade_out del SceneManager
	
	print("╔═══════════════════════════════════════╗")
	print("Loading Screen: Started")
	print("  Target: ", scene_name)
	print("  Duration: ", total_loading_time, "s")
	print("  Visible: ", visible)
	print("  Modulate: ", modulate)
	print("╚═══════════════════════════════════════╝")
	
	# Cargar información
	call_deferred("_load_content")
	
	# Iniciar progreso
	set_process(true)
	loading_started.emit()

func _load_content() -> void:
	load_party_info()
	load_round_info()
	
	# Iniciar demos
	if wasd_demo and wasd_demo.has_method("start_demo"):
		wasd_demo.start_demo()
	
	if comm_demo and comm_demo.has_method("start_demo"):
		comm_demo.start_demo()
	
	# Iniciar timer de skip
	if skip_timer and allow_skip:
		skip_timer.start(minimum_display_time)
		if skip_hint:
			skip_hint.text = "Loading..."

func _process(_delta: float) -> void:
	if not is_loading:
		return
	
	# Actualizar progreso
	var elapsed = (Time.get_ticks_msec() / 1000.0) - loading_start_time
	current_progress = clamp(elapsed / total_loading_time, 0.0, 1.0)
	
	# Actualizar UI
	update_progress_display()
	
	# loading_progress_updated.emit(current_progress)
	
	# Completar si llegó al 100%
	if current_progress >= 1.0:
		complete_loading()

func update_progress_display() -> void:
	if progress_bar:
		progress_bar.value = current_progress * 100.0
	
	if progress_label:
		progress_label.text = "Loading... %d%%" % int(current_progress * 100)

func _input(event: InputEvent) -> void:
	if not is_loading or not can_skip:
		return
	
	if event.is_action_pressed("ui_accept"):  # SPACE
		skip_loading()

func skip_loading() -> void:
	if not can_skip or not is_loading:
		return
	
	print("Loading Screen: Skipped by player")
	loading_skipped.emit()
	complete_loading()

func complete_loading() -> void:
	if not is_loading:
		return
	
	is_loading = false
	set_process(false)
	
	print("Loading Screen: Completed")
	
	# Detener demos
	if wasd_demo and wasd_demo.has_method("stop_demo"):
		wasd_demo.stop_demo()
	
	if comm_demo and comm_demo.has_method("stop_demo"):
		comm_demo.stop_demo()
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	await tween.finished
	
	hide()
	
	#Solo emitir señal, NO cambiar escena
	# El SceneManager se encarga de cambiar la escena
	loading_completed.emit()

func _on_skip_timer_timeout() -> void:
	can_skip = true
	
	if skip_hint and allow_skip:
		skip_hint.text = "Press SPACE to continue"
		skip_hint.add_theme_color_override("font_color", primary_color)

# ==================== INFORMACIÓN ====================

func load_party_info() -> void:
	if not party_list:
		return
	
	# Limpiar lista anterior
	for child in party_list.get_children():
		child.queue_free()
	
	if not has_node("/root/PlayerManager"):
		print("PlayerManager not found, skipping party info")
		return
	
	# Obtener información del jugador
	var _player_type = PlayerManager.get_selected_character()
	var _player_name = PlayerManager.get_character_name()
	
	# Agregar jugador
	add_party_member(_player_name, "(You)", primary_color, null)
	
	# Agregar personajes IA
	if has_node("/root/AIPartyManager"):
		var composition = AIPartyManager.get_composition()
		
		for type_name in composition:
			var count = composition[type_name]
			for i in range(count):
				var display_name = type_name.capitalize()
				add_party_member(display_name, "(AI)", secondary_color, null)
	
	# Mostrar modo de juego
	var mode_text = "Solo Player"
	if has_node("/root/GameState") and GameState.is_multiplayer_mode():
		mode_text = "Multiplayer"
	
	var mode_label = Label.new()
	mode_label.text = "Mode: " + mode_text
	mode_label.add_theme_color_override("font_color", primary_color)
	mode_label.add_theme_font_size_override("font_size", 14)
	party_list.add_child(mode_label)

func add_party_member(char_name: String, suffix: String, color: Color, icon: Texture2D) -> void:
	var entry = HBoxContainer.new()
	
	# Icono (si existe)
	if icon:
		var icon_rect = TextureRect.new()
		icon_rect.texture = icon
		icon_rect.custom_minimum_size = Vector2(32, 32)
		icon_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		entry.add_child(icon_rect)
	
	# Nombre
	var label = Label.new()
	label.text = char_name + " " + suffix
	label.add_theme_color_override("font_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_child(label)
	
	party_list.add_child(entry)

func load_round_info() -> void:
	# Obtener información del RoundManager
	var round_manager = get_tree().get_first_node_in_group("round_manager")
	
	if not round_manager:
		# Valores por defecto
		if round_number_label:
			round_number_label.text = "Starting Round 1/10"
		if round_duration_label:
			round_duration_label.text = "Duration: 60 seconds"
		if round_objective_label:
			round_objective_label.text = "Survive the waves!"
		return
	
	# Obtener valores reales
	var total = round_manager.total_rounds
	var duration = round_manager.round_duration
	
	if round_number_label:
		round_number_label.text = "Starting Round 1/%d" % total
	
	if round_duration_label:
		round_duration_label.text = "Duration: %d seconds" % int(duration)
	
	if round_objective_label:
		round_objective_label.text = get_objective_text(1, total)


func get_objective_text(round_number: int, total: int) -> String:
	if round_number == 1:
		return "Survive the waves!"
	elif round_number == total:
		return "Final round before boss!"
	elif round_number > total / 2.0:  
		return "Stay strong, you're halfway!"
	else:
		return "Eliminate all enemies!"
