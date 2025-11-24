extends Control
class_name RoundUI

# Referencias a elementos UI
@onready var round_label: Label = $RoundLabel
@onready var timer_label: Label = $TimerLabel
@onready var status_label: Label = $StatusLabel
@onready var break_panel: Panel = $BreakPanel
@onready var break_label: Label = $BreakPanel/BreakLabel

# Referencia al manager
var round_manager: RoundManager = null

# Colores
var normal_color: Color = Color.WHITE
var warning_color: Color = Color.YELLOW
var danger_color: Color = Color.RED
var boss_color: Color = Color(1.0, 0.3, 0.0)  # Naranja/rojo

func _ready() -> void:
	# Buscar el RoundManager
	round_manager = get_tree().get_first_node_in_group("round_manager")
	if not round_manager:
		round_manager = get_node_or_null("../../RoundManager")
	
	if not round_manager:
		push_error("RoundUI: No se encontró RoundManager")
		return
	
	# Conectar señales
	round_manager.round_started.connect(_on_round_started)
	round_manager.round_completed.connect(_on_round_completed)
	round_manager.round_failed.connect(_on_round_failed)
	round_manager.boss_round_started.connect(_on_boss_round_started)
	
	# Ocultar panel de break al inicio
	if break_panel:
		break_panel.visible = false
	
	print("RoundUI initialized")

func _process(_delta: float) -> void:
	if not round_manager:
		return
	
	update_ui()

func update_ui() -> void:
	# Actualizar label de ronda
	if round_label:
		if round_manager.is_boss_round():
			round_label.text = "⚔️ BOSS ROUND ⚔️"
			round_label.modulate = boss_color
		else:
			round_label.text = "ROUND %d/%d" % [round_manager.current_round, round_manager.total_rounds]
			round_label.modulate = normal_color
	
	# Actualizar timer
	if timer_label and round_manager.is_round_active:
		var time_left = round_manager.get_time_remaining()
		var minutes = float(time_left) / 60
		var seconds = int(time_left) % 60
		timer_label.text = "%02d:%02d" % [minutes, seconds]
		
		# Cambiar color según tiempo restante
		if time_left <= 10:
			timer_label.modulate = danger_color
		elif time_left <= 30:
			timer_label.modulate = warning_color
		else:
			timer_label.modulate = normal_color
	
	# Actualizar panel de break
	if break_panel:
		if round_manager.is_break_time:
			break_panel.visible = true
			if break_label:
				var break_time_left = round_manager.break_timer.time_left
				break_label.text = "Next round in: %d" % int(break_time_left)
		else:
			break_panel.visible = false
	
	# Actualizar status
	if status_label:
		if round_manager.is_break_time:
			status_label.text = "BREAK TIME - Get ready!"
		elif round_manager.is_round_active:
			status_label.text = "SURVIVE!"
		else:
			status_label.text = "Press F3 to start"

func _on_round_started(round_number: int) -> void:
	print("UI: Round ", round_number, " started")
	
	# Animación de inicio de ronda (opcional)
	if status_label:
		status_label.modulate = Color.GREEN
		var tween = create_tween()
		tween.tween_property(status_label, "modulate", Color.WHITE, 1.0)

func _on_round_completed(round_number: int) -> void:
	print("UI: Round ", round_number, " completed")
	
	# Animación de ronda completada
	if status_label:
		status_label.text = "ROUND COMPLETE!"
		status_label.modulate = Color.GREEN

func _on_round_failed(round_number: int) -> void:
	print("UI: Round ", round_number, " failed")
	
	if status_label:
		status_label.text = "ROUND FAILED!"
		status_label.modulate = Color.RED

func _on_boss_round_started() -> void:
	print("UI: Boss round started!")
	
	# Efecto especial para ronda de jefe
	if status_label:
		status_label.text = "DEFEAT THE BOSS!"
		status_label.modulate = boss_color
		
		# Animación parpadeante
		var tween = create_tween()
		tween.set_loops(3)
		tween.tween_property(status_label, "modulate:a", 0.3, 0.3)
		tween.tween_property(status_label, "modulate:a", 1.0, 0.3)
