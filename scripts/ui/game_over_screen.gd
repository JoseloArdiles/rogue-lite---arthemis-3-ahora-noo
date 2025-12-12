extends CanvasLayer
class_name GameOverScreen

## 💀 GAME OVER SCREEN - Estilo Carta de Despido Corporativa

# ==================== REFERENCIAS UI ====================

# Contenedores principales
@onready var background: ColorRect = $Background
@onready var main_card: PanelContainer = $MainCard
@onready var card_content: VBoxContainer = $MainCard/MarginContainer/CardContent

# Header corporativo
@onready var header: PanelContainer = $MainCard/MarginContainer/CardContent/Header
@onready var header_icon: Label = $MainCard/MarginContainer/CardContent/Header/MarginContainer/HBoxContainer/IconPanel/Icon
@onready var header_title: Label = $MainCard/MarginContainer/CardContent/Header/MarginContainer/HBoxContainer/TextContainer/Title
@onready var header_subtitle: Label = $MainCard/MarginContainer/CardContent/Header/MarginContainer/HBoxContainer/TextContainer/Subtitle

# Sello de DESPEDIDO
@onready var stamp: Label = $MainCard/StampOverlay

# Información del documento
@onready var doc_number: Label = $MainCard/MarginContainer/CardContent/DocumentInfo/LeftInfo/DocNumber
@onready var doc_date: Label = $MainCard/MarginContainer/CardContent/DocumentInfo/LeftInfo/DocDate
@onready var doc_type: Label = $MainCard/MarginContainer/CardContent/DocumentInfo/RightInfo/DocType

# Información del empleado
@onready var employee_name: Label = $MainCard/MarginContainer/CardContent/EmployeeInfo/InfoPanel/MarginContainer/VBoxContainer/NameLabel
@onready var employee_class: Label = $MainCard/MarginContainer/CardContent/EmployeeInfo/InfoPanel/MarginContainer/VBoxContainer/ClassLabel
@onready var employee_floor: Label = $MainCard/MarginContainer/CardContent/EmployeeInfo/InfoPanel/MarginContainer/VBoxContainer/FloorLabel

# Causa de despido
@onready var termination_reason: Label = $MainCard/MarginContainer/CardContent/TerminationReason/ReasonPanel/MarginContainer/ReasonText

# Métricas de desempeño
@onready var metrics_container: GridContainer = $MainCard/MarginContainer/CardContent/PerformanceMetrics/MetricsGrid

# Nota del supervisor
@onready var supervisor_note: Label = $MainCard/MarginContainer/CardContent/SupervisorNote/NotePanel/MarginContainer/NoteText

# Botones
@onready var retry_button: Button = $MainCard/MarginContainer/CardContent/ActionButtons/RetryButton
@onready var menu_button: Button = $MainCard/MarginContainer/CardContent/ActionButtons/MenuButton

# ==================== VARIABLES ====================

var rounds_survived: int = 0
var time_survived: float = 0.0
var enemies_killed: int = 0
var damage_dealt: int = 0
var damage_taken: int = 0
var gold_collected: int = 0
var items_found: int = 0
var is_victory: bool = false

var player_name: String = "Empleado #4521"
var character_class: String = "Caballero Corporativo"

# Frases de muerte corporativas
var termination_reasons = [
	"Muerte por exceso de reuniones innecesarias",
	"Falló en cumplir los KPIs vitales",
	"Burnout laboral extremo con consecuencias fatales",
	"Incumplimiento de protocolos de seguridad contra dragones",
	"Bajo rendimiento en la gestión de hostiles",
	"Eliminado por no alcanzar las metas trimestrales",
	"Víctima de una reestructuración empresarial violenta",
	"No superó la evaluación de desempeño... permanentemente",
	"Liquidado por exceso de confianza operacional"
]

# ==================== SETUP ====================

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Conectar botones
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	
	# Obtener nombre del jugador si existe
	if has_node("/root/PlayerManager"):
		character_class = PlayerManager.get_character_name()
	
	print("💀 Game Over Screen initialized")

# ==================== MOSTRAR PANTALLAS ====================

func show_game_over(rounds: int, time: float, enemies: int) -> void:
	is_victory = false
	rounds_survived = rounds
	time_survived = time
	enemies_killed = enemies
	
	# Configurar para derrota
	_setup_defeat_ui()
	
	# Actualizar contenido
	_update_document_info()
	_update_employee_info()
	_update_termination_reason()
	_update_metrics()
	_update_supervisor_note()
	
	# Mostrar
	visible = true
	get_tree().paused = true
	
	# Animaciones
	_animate_entrance()
	_animate_stamp()
	
	# Sonido
	AudioManager.play_game_over()
	
	# Enfocar botón
	retry_button.grab_focus()
	
	print("💀 Game Over displayed - Round: ", rounds)

func show_victory(rounds: int, time: float, enemies: int) -> void:
	is_victory = true
	rounds_survived = rounds
	time_survived = time
	enemies_killed = enemies
	
	# Configurar para victoria
	_setup_victory_ui()
	
	# Actualizar contenido
	_update_document_info()
	_update_employee_info()
	_update_achievement()
	_update_metrics()
	_update_congratulations_note()
	
	# Mostrar
	visible = true
	get_tree().paused = true
	
	# Animaciones
	_animate_entrance()
	_animate_stamp()
	
	# Sonido
	AudioManager.play_victory()
	
	# Enfocar botón
	retry_button.grab_focus()
	
	print("🎉 Victory displayed - Round: ", rounds)

# ==================== CONFIGURACIÓN DE UI ====================

func _setup_defeat_ui() -> void:
	# Header rojo
	if header:
		var header_bg = header.get_node_or_null("BG")
		if header_bg:
			header_bg.color = Color(0.647, 0.027, 0, 1)  # Rojo corporativo
	
	# Título
	if header_title:
		header_title.text = "DUNGEON CORP™"
	
	if header_subtitle:
		header_subtitle.text = "Departamento de Recursos Inhumanos"
	
	# Ícono
	if header_icon:
		header_icon.text = "💀"
	
	# Sello DESPEDIDO
	if stamp:
		stamp.text = "DESPEDIDO"
		stamp.modulate = Color(0.914, 0.345, 0.031, 1)  # Rojo
		stamp.visible = true
	
	# Tipo de documento
	if doc_type:
		doc_type.text = "CARTA DE DESPIDO"

func _setup_victory_ui() -> void:
	# Header dorado
	if header:
		var header_bg = header.get_node_or_null("BG")
		if header_bg:
			header_bg.color = Color(0.647, 0.502, 0.031, 1)  # Dorado
	
	# Título
	if header_title:
		header_title.text = "DUNGEON CORP™"
	
	if header_subtitle:
		header_subtitle.text = "Departamento de Promociones y Ascensos"
	
	# Ícono
	if header_icon:
		header_icon.text = "🏆"
	
	# Sello ASCENDIDO
	if stamp:
		stamp.text = "¡ASCENDIDO!"
		stamp.modulate = Color(0.133, 0.545, 0.133, 1)  # Verde
		stamp.visible = true
	
	# Tipo de documento
	if doc_type:
		doc_type.text = "CARTA DE ASCENSO"

# ==================== ACTUALIZACIÓN DE CONTENIDO ====================

func _update_document_info() -> void:
	# Número de expediente aleatorio
	if doc_number:
		var prefix = "DCR" if not is_victory else "PRO"
		var number = randi() % 9000 + 1000
		doc_number.text = "EXPEDIENTE Nº %s-%d" % [prefix, number]
	
	# Fecha actual
	if doc_date:
		var date = Time.get_date_dict_from_system()
		var months = ["enero", "febrero", "marzo", "abril", "mayo", "junio", 
					  "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
		doc_date.text = "FECHA: %d de %s de %d" % [date.day, months[date.month - 1], date.year]

func _update_employee_info() -> void:
	if employee_name:
		employee_name.text = player_name
	
	if employee_class:
		var prefix = "Cargo: " if not is_victory else "Cargo Anterior: "
		employee_class.text = prefix + character_class
	
	if employee_floor:
		if is_victory:
			# Mostrar nuevo cargo
			var new_text = "Nuevo Cargo: %s Senior ★" % character_class
			employee_floor.text = new_text
			employee_floor.modulate = Color(0.647, 0.502, 0.031, 1)  # Dorado
		else:
			employee_floor.text = "Último Piso Asignado: Nivel %d" % rounds_survived

func _update_termination_reason() -> void:
	if not termination_reason:
		return
	
	var reason = termination_reasons.pick_random()
	termination_reason.text = '"%s"' % reason

func _update_achievement() -> void:
	# Para victoria, mostrar logro en lugar de razón de despido
	if termination_reason:
		termination_reason.text = '"Derrotó al Jefe Final y completó todas las misiones corporativas"'
		
		# Cambiar color del panel padre si existe
		var reason_panel = termination_reason.get_parent().get_parent()
		if reason_panel and reason_panel is PanelContainer:
			var bg = reason_panel.get_node_or_null("BG")
			if bg:
				bg.color = Color(0.133, 0.545, 0.133, 0.2)  # Verde claro

func _update_metrics() -> void:
	if not metrics_container:
		return
	
	# Limpiar métricas existentes
	for child in metrics_container.get_children():
		child.queue_free()
	
	# Definir métricas
	var metrics = [
		{
			"icon": "🏆",
			"label": "Piso Alcanzado" if not is_victory else "Pisos Conquistados",
			"value": str(rounds_survived),
			"rating": _get_floor_rating()
		},
		{
			"icon": "⏱️",
			"label": "Tiempo en Servicio",
			"value": _format_time(time_survived),
			"rating": "Registrado" if not is_victory else "Eficiente"
		},
		{
			"icon": "🎯",
			"label": "Hostiles Neutralizados",
			"value": str(enemies_killed),
			"rating": _get_enemies_rating()
		},
		{
			"icon": "⚔️",
			"label": "Productividad Ofensiva",
			"value": str(damage_dealt),
			"rating": "Documentado" if not is_victory else "Ejemplar"
		},
		{
			"icon": "🛡️",
			"label": "Desgaste Laboral" if not is_victory else "Resistencia Laboral",
			"value": str(damage_taken),
			"rating": _get_damage_rating()
		}
	]
	
	# Crear cada métrica
	for metric in metrics:
		var metric_panel = _create_metric_panel(metric)
		metrics_container.add_child(metric_panel)

func _create_metric_panel(metric: Dictionary) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(200, 80)
	
	# Fondo
	var bg = ColorRect.new()
	bg.color = Color(0.95, 0.93, 0.9, 0.5)
	panel.add_child(bg)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Margen
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	
	# Contenedor horizontal
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	margin.add_child(hbox)
	
	# Ícono
	var icon = Label.new()
	icon.text = metric.icon
	icon.add_theme_font_size_override("font_size", 24)
	hbox.add_child(icon)
	
	# Contenedor vertical de texto
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(vbox)
	
	# Label
	var label = Label.new()
	label.text = metric.label.to_upper()
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
	vbox.add_child(label)
	
	# Valor
	var value = Label.new()
	value.text = metric.value
	value.add_theme_font_size_override("font_size", 18)
	value.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	vbox.add_child(value)
	
	# Rating
	var rating = Label.new()
	rating.text = "[%s]" % metric.rating
	rating.add_theme_font_size_override("font_size", 10)
	var rating_color = Color(0.133, 0.545, 0.133) if is_victory else Color(0.4, 0.4, 0.4)
	rating.add_theme_color_override("font_color", rating_color)
	vbox.add_child(rating)
	
	return panel

func _update_supervisor_note() -> void:
	if not supervisor_note:
		return
	
	var note = "El empleado recolectó %d objetos corporativos antes de su... " % items_found
	note += "desafortunada desvinculación. Proceder con inventario de efectos personales."
	
	supervisor_note.text = note

func _update_congratulations_note() -> void:
	if not supervisor_note:
		return
	
	var note = "El empleado recuperó %d activos corporativos durante su expedición. " % items_found
	note += "Se autoriza bonificación especial y día libre (no remunerado)."
	
	supervisor_note.text = note

# ==================== HELPERS ====================

func _format_time(seconds: float) -> String:
	var mins = int(seconds) / 60.0
	var secs = int(seconds) % 60
	return "%02d:%02d" % [mins, secs]

func _get_floor_rating() -> String:
	if is_victory:
		return "Sobresaliente"
	return "Satisfactorio" if rounds_survived >= 5 else "Insuficiente"

func _get_enemies_rating() -> String:
	if is_victory:
		return "Excepcional"
	return "Excepcional" if enemies_killed >= 30 else "Aceptable"

func _get_damage_rating() -> String:
	if is_victory:
		return "Admirable"
	return "Crítico" if damage_taken > 1000 else "Moderado"

# ==================== ANIMACIONES ====================

func _animate_entrance() -> void:
	if not main_card:
		return
	
	# Estado inicial
	main_card.modulate.a = 0
	main_card.scale = Vector2(0.8, 0.8)
	
	# Fade de fondo
	background.modulate.a = 0
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Fondo
	tween.tween_property(background, "modulate:a", 1.0, 0.4)
	
	# Card
	tween.tween_property(main_card, "modulate:a", 1.0, 0.5).set_delay(0.2)
	tween.tween_property(main_card, "scale", Vector2(1.0, 1.0), 0.6) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT) \
		.set_delay(0.2)

func _animate_stamp() -> void:
	if not stamp:
		return
	
	stamp.modulate.a = 0
	stamp.rotation_degrees = -25
	stamp.scale = Vector2(0.5, 0.5)
	
	await get_tree().create_timer(0.8).timeout
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(stamp, "modulate:a", 0.9, 0.3)
	tween.tween_property(stamp, "scale", Vector2(1.0, 1.0), 0.4) \
		.set_trans(Tween.TRANS_ELASTIC) \
		.set_ease(Tween.EASE_OUT)
	tween.tween_property(stamp, "rotation_degrees", -15, 0.4) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)

func _animate_exit() -> void:
	if not main_card:
		return
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(background, "modulate:a", 0.0, 0.3)
	tween.tween_property(main_card, "modulate:a", 0.0, 0.3)
	tween.tween_property(main_card, "scale", Vector2(0.9, 0.9), 0.3)
	
	await tween.finished

# ==================== CALLBACKS ====================

func _on_retry_pressed() -> void:
	print("🔄 Retry pressed")
	
	AudioManager.play_ui_confirm()
	
	await _animate_exit()
	
	get_tree().paused = false
	
	# Usar SceneManager para recargar
	if has_node("/root/SceneManager"):
		SceneManager.change_to("game", true)
	else:
		get_tree().reload_current_scene()

func _on_menu_pressed() -> void:
	print("🏠 Menu pressed")
	
	AudioManager.play_ui_back()
	
	await _animate_exit()
	
	get_tree().paused = false
	
	# Limpiar estado
	if has_node("/root/GameState"):
		GameState.reset()
	
	if has_node("/root/AIPartyManager"):
		AIPartyManager.reset_composition()
	
	# Usar SceneManager
	if has_node("/root/SceneManager"):
		SceneManager.return_to_main_menu()
	else:
		get_tree().change_scene_to_file("res://scenes/ui/menus/main_menu.tscn")
