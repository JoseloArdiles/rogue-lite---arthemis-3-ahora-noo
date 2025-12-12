extends Control
class_name BossDebugUI

## 🎛️ UI DE DEBUG PARA BOSS TEST ARENA
## Panel completo con controles y estadísticas en tiempo real

# ==================== 📡 SEÑALES ====================

signal heal_boss_requested(amount: int)
signal damage_boss_requested(amount: int)
signal force_phase_2_requested()
signal toggle_god_mode_requested(enabled: bool)
signal reset_arena_requested()

# ==================== 📦 REFERENCIAS ====================

var boss: DeadlineBoss = null
var arena: BossTestArena = null

# Nodos UI
var stats_panel: Panel
var controls_panel: Panel
var attacks_panel: Panel

# Labels de stats
var time_label: Label
var boss_hp_label: Label
var boss_phase_label: Label
var boss_state_label: Label
var player_hp_label: Label
var distance_label: Label
var attacks_label: Label

# Botones de control
var heal_button: Button
var damage_button: Button
var phase2_button: Button
var god_mode_button: Button
var reset_button: Button

# Botones de ataques
var attack_buttons: Dictionary = {}

# ==================== 🚀 SETUP ====================

func _ready() -> void:
	_create_ui()
	print("🎛️ Boss Debug UI initialized")

func _create_ui() -> void:
	# Layout principal
	var main_container = VBoxContainer.new()
	main_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_container.add_theme_constant_override("separation", 10)
	add_child(main_container)
	
	# Padding
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	main_container.add_child(margin)
	
	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	margin.add_child(content)
	
	# Crear paneles
	_create_stats_panel(content)
	_create_controls_panel(content)
	_create_attacks_panel(content)
	_create_help_panel(content)

# ==================== 📊 PANEL DE ESTADÍSTICAS ====================

func _create_stats_panel(parent: Node) -> void:
	stats_panel = Panel.new()
	stats_panel.custom_minimum_size = Vector2(350, 0)
	parent.add_child(stats_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("margin_left", 10)
	vbox.add_theme_constant_override("margin_top", 10)
	vbox.add_theme_constant_override("margin_right", 10)
	vbox.add_theme_constant_override("margin_bottom", 10)
	vbox.add_theme_constant_override("separation", 5)
	stats_panel.add_child(vbox)
	
	# Título
	var title = Label.new()
	title.text = "📊 BOSS STATS"
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)
	
	var separator1 = HSeparator.new()
	vbox.add_child(separator1)
	
	# Stats
	time_label = _create_stat_label("Time: 0.0s")
	vbox.add_child(time_label)
	
	boss_hp_label = _create_stat_label("Boss HP: 0/0 (0%)")
	vbox.add_child(boss_hp_label)
	
	boss_phase_label = _create_stat_label("Phase: 1")
	vbox.add_child(boss_phase_label)
	
	boss_state_label = _create_stat_label("State: idle")
	vbox.add_child(boss_state_label)
	
	var separator2 = HSeparator.new()
	vbox.add_child(separator2)
	
	player_hp_label = _create_stat_label("Player HP: 0/0 (0%)")
	vbox.add_child(player_hp_label)
	
	distance_label = _create_stat_label("Distance: 0")
	vbox.add_child(distance_label)
	
	var separator3 = HSeparator.new()
	vbox.add_child(separator3)
	
	attacks_label = _create_stat_label("Attacks: 0 (0 successful)")
	vbox.add_child(attacks_label)

func _create_stat_label(text: String) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	return label

# ==================== 🎮 PANEL DE CONTROLES ====================

func _create_controls_panel(parent: Node) -> void:
	controls_panel = Panel.new()
	controls_panel.custom_minimum_size = Vector2(350, 0)
	parent.add_child(controls_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("margin_left", 10)
	vbox.add_theme_constant_override("margin_top", 10)
	vbox.add_theme_constant_override("margin_right", 10)
	vbox.add_theme_constant_override("margin_bottom", 10)
	vbox.add_theme_constant_override("separation", 5)
	controls_panel.add_child(vbox)
	
	# Título
	var title = Label.new()
	title.text = "🎮 CONTROLS"
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)
	
	var separator = HSeparator.new()
	vbox.add_child(separator)
	
	# Grid de botones
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	vbox.add_child(grid)
	
	# Botón Heal
	heal_button = _create_control_button("💚 Heal Boss (+50)")
	heal_button.pressed.connect(func(): heal_boss_requested.emit(50))
	grid.add_child(heal_button)
	
	# Botón Damage
	damage_button = _create_control_button("💔 Damage Boss (-50)")
	damage_button.pressed.connect(func(): damage_boss_requested.emit(50))
	grid.add_child(damage_button)
	
	# Botón Force Phase 2
	phase2_button = _create_control_button("⚡ Force Phase 2")
	phase2_button.pressed.connect(func(): force_phase_2_requested.emit())
	grid.add_child(phase2_button)
	
	# Botón God Mode
	god_mode_button = _create_control_button("🛡️ Toggle God Mode")
	god_mode_button.toggle_mode = true
	god_mode_button.toggled.connect(func(pressed): toggle_god_mode_requested.emit(pressed))
	grid.add_child(god_mode_button)
	
	# Botón Reset
	reset_button = _create_control_button("🔄 Reset Arena")
	reset_button.pressed.connect(func(): reset_arena_requested.emit())
	grid.add_child(reset_button)

func _create_control_button(text: String) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(165, 40)
	return button

# ==================== ⚔️ PANEL DE ATAQUES ====================

func _create_attacks_panel(parent: Node) -> void:
	attacks_panel = Panel.new()
	attacks_panel.custom_minimum_size = Vector2(350, 0)
	parent.add_child(attacks_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("margin_left", 10)
	vbox.add_theme_constant_override("margin_top", 10)
	vbox.add_theme_constant_override("margin_right", 10)
	vbox.add_theme_constant_override("margin_bottom", 10)
	vbox.add_theme_constant_override("separation", 5)
	attacks_panel.add_child(vbox)
	
	# Título
	var title = Label.new()
	title.text = "⚔️ BOSS ATTACKS"
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)
	
	var separator = HSeparator.new()
	vbox.add_child(separator)
	
	# Grid de ataques
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	vbox.add_child(grid)
	
	# Ataques básicos
	var basic_attacks = [
		["📎 Clip Barrage (1)", "clip_barrage"],
		["📄 Urgent Memo (2)", "urgent_memo"],
		["📌 Heavy Stapler (3)", "heavy_stapler"],
		["🔨 Body Slam (4)", "body_slam"]
	]
	
	for attack_data in basic_attacks:
		var button = _create_attack_button(attack_data[0], attack_data[1])
		grid.add_child(button)
		attack_buttons[attack_data[1]] = button
	
	# Separador para ataques especiales
	var special_label = Label.new()
	special_label.text = "🌟 Special Attacks (Phase 2)"
	special_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(special_label)
	
	var grid2 = GridContainer.new()
	grid2.columns = 2
	grid2.add_theme_constant_override("h_separation", 10)
	grid2.add_theme_constant_override("v_separation", 5)
	vbox.add_child(grid2)
	
	var special_attacks = [
		["📚 Document Storm (5)", "document_storm"],
		["💥 Total Collapse (6)", "total_collapse"],
		["😤 Monday Fury (7)", "monday_fury"]
	]
	
	for attack_data in special_attacks:
		var button = _create_attack_button(attack_data[0], attack_data[1])
		grid2.add_child(button)
		attack_buttons[attack_data[1]] = button

func _create_attack_button(text: String, attack_type: String) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(165, 40)
	button.pressed.connect(func(): _on_attack_button_pressed(attack_type))
	return button

func _on_attack_button_pressed(attack_type: String) -> void:
	if arena:
		arena.force_boss_attack(attack_type)

# ==================== ℹ️ PANEL DE AYUDA ====================

func _create_help_panel(parent: Node) -> void:
	var help_panel = Panel.new()
	help_panel.custom_minimum_size = Vector2(350, 0)
	parent.add_child(help_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("margin_left", 10)
	vbox.add_theme_constant_override("margin_top", 10)
	vbox.add_theme_constant_override("margin_right", 10)
	vbox.add_theme_constant_override("margin_bottom", 10)
	vbox.add_theme_constant_override("separation", 3)
	help_panel.add_child(vbox)
	
	# Título
	var title = Label.new()
	title.text = "⌨️ KEYBOARD SHORTCUTS"
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)
	
	var separator = HSeparator.new()
	vbox.add_child(separator)
	
	# Lista de shortcuts
	var shortcuts = [
		"1-7: Execute attacks",
		"HOME: Heal boss (+50)",
		"END: Damage boss (-50)",
		"PAGE UP: Force Phase 2",
		"PAGE DOWN: Toggle God Mode",
		"WASD: Move player",
		"MOUSE: Attack direction"
	]
	
	for shortcut in shortcuts:
		var label = Label.new()
		label.text = "• " + shortcut
		label.add_theme_font_size_override("font_size", 12)
		vbox.add_child(label)

# ==================== 🔄 UPDATE DE STATS ====================

func update_stats(stats: Dictionary) -> void:
	# Time
	if stats.has("time_elapsed"):
		time_label.text = "⏱️ Time: %.1fs" % stats.time_elapsed
	
	# Boss HP
	if stats.has("boss_hp") and stats.has("boss_max_hp"):
		var hp = stats.boss_hp
		var max_hp = stats.boss_max_hp
		var percent = (float(hp) / float(max_hp)) * 100.0
		boss_hp_label.text = "💔 Boss HP: %d/%d (%.1f%%)" % [hp, max_hp, percent]
	
	# Boss Phase
	if stats.has("boss_phase"):
		var phase = stats.boss_phase
		var phase_emoji = "1️⃣" if phase == 1 else "2️⃣"
		boss_phase_label.text = "%s Phase: %d" % [phase_emoji, phase]
	
	# Boss State
	if stats.has("boss_state"):
		var state = stats.boss_state
		var state_emoji = _get_state_emoji(state)
		boss_state_label.text = "%s State: %s" % [state_emoji, state]
	
	# Player HP
	if stats.has("player_hp") and stats.has("player_max_hp"):
		var hp = stats.player_hp
		var max_hp = stats.player_max_hp
		var percent = (float(hp) / float(max_hp)) * 100.0 if max_hp > 0 else 0.0
		player_hp_label.text = "💚 Player HP: %d/%d (%.1f%%)" % [hp, max_hp, percent]
	
	# Distance
	if stats.has("distance_to_player"):
		distance_label.text = "📏 Distance: %.0f" % stats.distance_to_player
	
	# Attacks
	if stats.has("total_attacks") and stats.has("successful_attacks"):
		attacks_label.text = "⚔️ Attacks: %d (%d successful)" % [stats.total_attacks, stats.successful_attacks]

func _get_state_emoji(state: String) -> String:
	match state:
		"idle":
			return "😴"
		"chase":
			return "🏃"
		"ranged_attack":
			return "🏹"
		"body_slam":
			return "🔨"
		"hurt":
			return "😵"
		"dead":
			return "💀"
		_:
			return "❓"

# ==================== 📢 NOTIFICACIONES ====================

func show_phase_notification(phase: int) -> void:
	var notification = _create_notification("⚡ PHASE %d STARTED!" % phase, Color(1, 0.8, 0))
	add_child(notification)

func show_victory_notification() -> void:
	var notification = _create_notification("🎉 BOSS DEFEATED!", Color(0, 1, 0))
	add_child(notification)

func show_defeat_notification() -> void:
	var notification = _create_notification("☠️ PLAYER DEFEATED!", Color(1, 0, 0))
	add_child(notification)

func _create_notification(text: String, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 48)
	label.modulate = color
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# Animación
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 0.0, 2.0).set_delay(1.0)
	tween.tween_callback(label.queue_free)
	
	return label
