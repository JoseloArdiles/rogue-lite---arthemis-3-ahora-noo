extends Control
class_name OfficeRoundDisplay

## 🏢 Display de información de ronda - TOP CENTER
## Muestra: PISO | TIEMPO TRABAJADO | TAREAS COMPLETADAS

# Referencias UI (ahora se obtienen de la escena)
@onready var background_panel: Panel = $BackgroundPanel
@onready var floor_label: Label = $BackgroundPanel/MainHBox/FloorContainer/FloorLabel
@onready var floor_number: Label = $BackgroundPanel/MainHBox/FloorContainer/FloorNumber
@onready var time_icon: Label = $BackgroundPanel/MainHBox/TimeContainer/TimeTitleHBox/TimeIcon
@onready var time_label: Label = $BackgroundPanel/MainHBox/TimeContainer/TimeLabel
@onready var tasks_icon: Label = $BackgroundPanel/MainHBox/TasksContainer/TasksTitleHBox/TasksIcon
@onready var tasks_label: Label = $BackgroundPanel/MainHBox/TasksContainer/TasksLabel

# Referencias del juego
var round_manager: RoundManager = null
var game_start_time: float = 0.0

# Colores
const NORMAL_COLOR: Color = Color(0.9, 0.9, 1.0)
const WARNING_COLOR: Color = Color(1.0, 0.8, 0.0)
const DANGER_COLOR: Color = Color(1.0, 0.3, 0.3)
const ACCENT_COLOR: Color = Color(0.4, 0.7, 1.0)

func _ready() -> void:
	_connect_to_round_manager()
	game_start_time = Time.get_ticks_msec() / 1000.0

func _connect_to_round_manager() -> void:
	# Buscar RoundManager
	round_manager = get_tree().get_first_node_in_group("round_manager")
	
	if not round_manager:
		push_warning("OfficeRoundDisplay: RoundManager not found")
		return
	
	# Conectar señales
	if round_manager.has_signal("round_started"):
		round_manager.round_started.connect(_on_round_started)
	
	if round_manager.has_signal("boss_round_started"):
		round_manager.boss_round_started.connect(_on_boss_round_started)
	
	print("OfficeRoundDisplay connected to RoundManager")

func _process(_delta: float) -> void:
	_update_display()

func _update_display() -> void:
	if not round_manager:
		return
	
	# Actualizar PISO
	if round_manager.is_boss_round():
		floor_number.text = "JEFE"
		floor_number.add_theme_color_override("font_color", Color(1.0, 0.3, 0.0))
	else:
		floor_number.text = str(round_manager.current_round)
		floor_number.add_theme_color_override("font_color", ACCENT_COLOR)
	
	# Actualizar TIEMPO TRABAJADO
	var current_time = Time.get_ticks_msec() / 1000.0
	var elapsed = current_time - game_start_time
	var minutes = int(elapsed) / 60.0
	var seconds = int(elapsed) % 60
	time_label.text = "%02d:%02d" % [minutes, seconds]
	
	# ✅ CORREGIDO: Cambiar color del tiempo sin afectar opacidad general
	if round_manager.is_round_active:
		var time_remaining = round_manager.get_time_remaining()
		
		if time_remaining <= 10:
			time_label.add_theme_color_override("font_color", DANGER_COLOR)
			# ✅ CAMBIO: Parpadeo usando solo el color, no modulate.a
			var pulse = 0.5 + (sin(Time.get_ticks_msec() / 1000.0 * 8.0) * 0.5)
			var danger_pulsing = Color(DANGER_COLOR.r, DANGER_COLOR.g, DANGER_COLOR.b, pulse)
			time_label.add_theme_color_override("font_color", danger_pulsing)
		elif time_remaining <= 30:
			time_label.add_theme_color_override("font_color", WARNING_COLOR)
		else:
			time_label.add_theme_color_override("font_color", NORMAL_COLOR)
	else:
		time_label.add_theme_color_override("font_color", NORMAL_COLOR)
	
	# Actualizar TAREAS COMPLETADAS
	var kills = round_manager.get("total_enemies_killed")
	if kills != null:
		tasks_label.text = str(kills)
	else:
		tasks_label.text = "0"

func _on_round_started(round_number: int) -> void:
	# Animación al iniciar ronda
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(background_panel, "modulate", Color(0.5, 1.0, 0.5), 0.3)
	tween.tween_property(floor_number, "scale", Vector2(1.2, 1.2), 0.3).set_ease(Tween.EASE_OUT)
	
	await tween.finished
	
	var tween2 = create_tween()
	tween2.set_parallel(true)
	tween2.tween_property(background_panel, "modulate", Color.WHITE, 0.3)
	tween2.tween_property(floor_number, "scale", Vector2(1.0, 1.0), 0.3).set_ease(Tween.EASE_IN)
	
	print("OfficeRoundDisplay: Round ", round_number, " started")

func _on_boss_round_started() -> void:
	# Animación especial para ronda de jefe
	var tween = create_tween()
	tween.set_loops(3)
	tween.tween_property(background_panel, "modulate", Color(1.0, 0.3, 0.3), 0.3)
	tween.tween_property(background_panel, "modulate", Color.WHITE, 0.3)
	
	print("OfficeRoundDisplay: BOSS ROUND!")
