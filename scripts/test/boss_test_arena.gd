extends Node2D
class_name BossTestArena

## 🎯 ARENA DE PRUEBAS PARA DEADLINE BOSS
## Escena completa con controles, debugging y visualización

# ==================== 📦 REFERENCIAS ====================

@onready var boss: DeadlineBoss = $DeadlineBoss
@onready var player: Character = null
@onready var navigation_region: NavigationRegion2D = $NavigationRegion2D
@onready var debug_ui: BossDebugUI = $CanvasLayer/BossDebugUI
@onready var camera: Camera2D = $Camera2D

# Spawners de proyectiles (para referencia del boss)
var test_environment: Node2D = null

# ==================== ⚙️ CONFIGURACIÓN ====================

@export_group("Test Settings")
@export var auto_start: bool = true
@export var spawn_player: bool = true
@export var enable_ai_player: bool = false
@export var god_mode: bool = false

@export_group("Arena Settings")
@export var arena_size: Vector2 = Vector2(2000, 1500)
@export var player_spawn_pos: Vector2 = Vector2(500, 700)
@export var boss_spawn_pos: Vector2 = Vector2(1200, 700)

# ==================== 💾 ESTADO ====================

var is_initialized: bool = false
var test_start_time: float = 0.0
var total_attacks: int = 0
var successful_attacks: int = 0

# ==================== 🚀 SETUP ====================

func _ready() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  🎯 BOSS TEST ARENA INITIALIZED")
	print("╚═══════════════════════════════════════╝")
	
	# Configurar entorno de prueba
	_setup_test_environment()
	
	# Esperar un frame para que todo esté listo
	await get_tree().process_frame
	
	# Spawnear jugador si es necesario
	if spawn_player:
		_spawn_test_player()
	
	# Configurar boss
	_setup_boss()
	
	# Configurar UI
	if debug_ui:
		_setup_debug_ui()
	
	# Configurar cámara
	if camera:
		camera.position = arena_size / 2
	
	is_initialized = true
	test_start_time = Time.get_ticks_msec() / 1000.0
	
	print("✅ Arena ready!")
	print("  ├─ Player: ", player.name if player else "None")
	print("  ├─ Boss: ", boss.name if boss else "None")
	print("  ├─ God Mode: ", god_mode)
	print("  └─ AI Enabled: ", enable_ai_player)

func _setup_test_environment() -> void:
	# Crear nodo contenedor para el entorno
	test_environment = Node2D.new()
	test_environment.name = "TestEnvironment"
	add_child(test_environment)
	
	# Crear bordes de la arena (visual)
	_create_arena_borders()
	
	# Crear marcadores de spawn
	_create_spawn_markers()

func _create_arena_borders() -> void:
	# Crear bordes visuales de la arena
	var border = Line2D.new()
	border.name = "ArenaBorder"
	border.width = 3.0
	border.default_color = Color(1, 1, 0, 0.5)
	border.closed = true
	border.antialiased = true
	
	var points = PackedVector2Array([
		Vector2(50, 50),
		Vector2(arena_size.x - 50, 50),
		Vector2(arena_size.x - 50, arena_size.y - 50),
		Vector2(50, arena_size.y - 50)
	])
	border.points = points
	
	test_environment.add_child(border)
	
	print("  ├─ Arena borders created: ", arena_size)

func _create_spawn_markers() -> void:
	# Marcador de spawn del jugador
	var player_marker = _create_visual_marker(player_spawn_pos, Color.GREEN, "Player Spawn")
	test_environment.add_child(player_marker)
	
	# Marcador de spawn del boss
	var boss_marker = _create_visual_marker(boss_spawn_pos, Color.RED, "Boss Spawn")
	test_environment.add_child(boss_marker)

func _create_visual_marker(pos: Vector2, color: Color, label: String) -> Node2D:
	var marker = Node2D.new()
	marker.position = pos
	
	# Cruz visual
	var line1 = Line2D.new()
	line1.add_point(Vector2(-20, 0))
	line1.add_point(Vector2(20, 0))
	line1.default_color = color
	line1.width = 2.0
	marker.add_child(line1)
	
	var line2 = Line2D.new()
	line2.add_point(Vector2(0, -20))
	line2.add_point(Vector2(0, 20))
	line2.default_color = color
	line2.width = 2.0
	marker.add_child(line2)
	
	# Label
	var label_node = Label.new()
	label_node.text = label
	label_node.position = Vector2(-50, -40)
	label_node.modulate = color
	marker.add_child(label_node)
	
	return marker

func _spawn_test_player() -> void:
	# Cargar escena del jugador (Knight por defecto)
	var player_scene = load("res://scenes/characters/knight.tscn")
	if not player_scene:
		push_error("Failed to load player scene!")
		return
	
	player = player_scene.instantiate()
	player.global_position = player_spawn_pos
	player.name = "TestPlayer"
	
	# Configurar para pruebas
	if god_mode:
		player.combat_stats.max_hp = 9999
		player.current_hp = 9999
	
	# Desactivar IA si no está habilitada
	if not enable_ai_player:
		player.set_physics_process(true)
		player.set_process_input(true)
	
	add_child(player)
	
	# Conectar señales
	player.health_changed.connect(_on_player_health_changed)
	player.death.connect(_on_player_died)
	
	print("  ├─ Player spawned at: ", player_spawn_pos)

func _setup_boss() -> void:
	if not boss:
		push_error("Boss not found in scene!")
		return
	
	# Posicionar boss
	boss.global_position = boss_spawn_pos
	
	# Conectar señales del boss
	boss.phase_changed.connect(_on_boss_phase_changed)
	boss.body_slam_started.connect(_on_boss_body_slam_started)
	boss.body_slam_impact.connect(_on_boss_body_slam_impact)
	boss.attack_announced.connect(_on_boss_attack_announced)
	boss.death.connect(_on_boss_died)
	boss.health_changed.connect(_on_boss_health_changed)
	
	print("  ├─ Boss configured at: ", boss_spawn_pos)
	print("  │  ├─ HP: ", boss.combat_stats.max_hp)
	print("  │  ├─ Phase 2 Threshold: ", boss.phase_2_hp_threshold * 100, "%")
	print("  │  └─ Telegraph Enabled: ", boss.enable_telegraph)

func _setup_debug_ui() -> void:
	debug_ui.boss = boss
	debug_ui.arena = self
	
	# Conectar botones
	debug_ui.heal_boss_requested.connect(_on_heal_boss_requested)
	debug_ui.damage_boss_requested.connect(_on_damage_boss_requested)
	debug_ui.force_phase_2_requested.connect(_on_force_phase_2_requested)
	debug_ui.toggle_god_mode_requested.connect(_on_toggle_god_mode_requested)
	debug_ui.reset_arena_requested.connect(_on_reset_arena_requested)
	
	print("  └─ Debug UI configured")

# ==================== 🔄 UPDATE ====================

func _process(_delta: float) -> void:
	if not is_initialized:
		return
	
	# Actualizar UI con stats
	if debug_ui and boss:
		_update_debug_stats()

func _update_debug_stats() -> void:
	var elapsed = Time.get_ticks_msec() / 1000.0 - test_start_time
	
	debug_ui.update_stats({
		"time_elapsed": elapsed,
		"boss_hp": boss.current_hp,
		"boss_max_hp": boss.combat_stats.max_hp,
		"boss_phase": boss.get_current_phase(),
		"boss_state": _get_boss_state_name(),
		"player_hp": player.current_hp if player else 0,
		"player_max_hp": player.combat_stats.max_hp if player else 0,
		"total_attacks": total_attacks,
		"successful_attacks": successful_attacks,
		"distance_to_player": boss.distance_to_target if boss.target else 0,
		"can_attack": boss.can_attack,
		"is_attacking": boss.is_attacking,
		"is_body_slamming": boss.is_body_slamming,
		"is_in_phase_2": boss.is_in_phase_2
	})

func _get_boss_state_name() -> String:
	if not boss.state_machine:
		return "Unknown"
	
	var state = boss.state_machine.state
	var states = boss.state_machine.states
	
	for state_name in states.keys():
		if states[state_name] == state:
			return state_name
	
	return "Unknown"

# ==================== 🎮 CONTROLES MANUALES ====================

func force_boss_attack(attack_type: String) -> void:
	if not boss or not player:
		push_warning("Boss or player not available")
		return
	
	print("🎯 Forcing boss attack: ", attack_type)
	total_attacks += 1
	
	match attack_type:
		"clip_barrage":
			await boss.shoot_clip_barrage()
		"urgent_memo":
			await boss.throw_urgent_memo()
		"heavy_stapler":
			await boss.shoot_heavy_stapler()
		"body_slam":
			await boss.perform_body_slam()
		"document_storm":
			await boss.perform_document_storm()
		"total_collapse":
			await boss.perform_total_collapse()
		"monday_fury":
			await boss.perform_monday_fury()
		_:
			push_warning("Unknown attack type: ", attack_type)

func _on_heal_boss_requested(amount: int) -> void:
	if boss:
		boss.heal(amount)
		print("💚 Boss healed: +", amount, " HP")

func _on_damage_boss_requested(amount: int) -> void:
	if boss:
		var dir = (boss.global_position - player.global_position).normalized() if player else Vector2.RIGHT
		boss.take_damage(amount, dir, 100)
		print("💔 Boss damaged: -", amount, " HP")

func _on_force_phase_2_requested() -> void:
	if boss and not boss.is_in_phase_2:
		# Reducir HP al threshold de fase 2
		var target_hp = int(boss.combat_stats.max_hp * boss.phase_2_hp_threshold) - 1
		boss.current_hp = target_hp
		boss.health_changed.emit(boss.current_hp, boss.combat_stats.max_hp)
		print("⚡ Forced Phase 2 transition")

func _on_toggle_god_mode_requested(enabled: bool) -> void:
	god_mode = enabled
	
	if player:
		if god_mode:
			player.combat_stats.max_hp = 9999
			player.current_hp = 9999
			print("🛡️ God Mode ENABLED")
		else:
			player.combat_stats.max_hp = 150
			player.current_hp = 150
			print("🛡️ God Mode DISABLED")
		
		player.health_changed.emit(player.current_hp, player.combat_stats.max_hp)

func _on_reset_arena_requested() -> void:
	print("🔄 Resetting arena...")
	get_tree().reload_current_scene()

# ==================== 📡 CALLBACKS DE SEÑALES ====================

func _on_boss_phase_changed(new_phase: int) -> void:
	print("╔═══════════════════════════════════════╗")
	print("  ⚡ BOSS PHASE CHANGED TO: ", new_phase)
	print("╚═══════════════════════════════════════╝")
	
	if debug_ui:
		debug_ui.show_phase_notification(new_phase)

func _on_boss_body_slam_started() -> void:
	print("🔨 Boss started BODY SLAM")

func _on_boss_body_slam_impact() -> void:
	print("💥 Boss BODY SLAM impact!")

func _on_boss_attack_announced(attack_name: String) -> void:
	print("📢 Boss announced attack: ", attack_name)

func _on_boss_died() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  ☠️  BOSS DEFEATED!")
	print("  Time: ", Time.get_ticks_msec() / 1000.0 - test_start_time, "s")
	print("  Total Attacks: ", total_attacks)
	print("╚═══════════════════════════════════════╝")
	
	if debug_ui:
		debug_ui.show_victory_notification()

func _on_boss_health_changed(new_hp: int, max_hp: int) -> void:
	var percent = (float(new_hp) / float(max_hp)) * 100.0
	print("💔 Boss HP: ", new_hp, "/", max_hp, " (", "%.1f" % percent, "%)")

func _on_player_health_changed(new_hp: int, max_hp: int) -> void:
	var percent = (float(new_hp) / float(max_hp)) * 100.0
	print("💚 Player HP: ", new_hp, "/", max_hp, " (", "%.1f" % percent, "%)")

func _on_player_died() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  ☠️  PLAYER DIED!")
	print("╚═══════════════════════════════════════╝")
	
	if debug_ui:
		debug_ui.show_defeat_notification()

# ==================== 🎹 INPUT DEBUGGING ====================

func _input(event: InputEvent) -> void:
	if not is_initialized:
		return
	
	# Teclas de debug
	if event.is_action_pressed("ui_home"):
		# HOME: Heal boss
		_on_heal_boss_requested(50)
	
	if event.is_action_pressed("ui_end"):
		# END: Damage boss
		_on_damage_boss_requested(50)
	
	if event.is_action_pressed("ui_page_up"):
		# PAGE UP: Force Phase 2
		_on_force_phase_2_requested()
	
	if event.is_action_pressed("ui_page_down"):
		# PAGE DOWN: Toggle God Mode
		_on_toggle_god_mode_requested(not god_mode)
	
	# Números para ataques rápidos
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				force_boss_attack("clip_barrage")
			KEY_2:
				force_boss_attack("urgent_memo")
			KEY_3:
				force_boss_attack("heavy_stapler")
			KEY_4:
				force_boss_attack("body_slam")
			KEY_5:
				force_boss_attack("document_storm")
			KEY_6:
				force_boss_attack("total_collapse")
			KEY_7:
				force_boss_attack("monday_fury")

# ==================== 📊 DEBUG INFO ====================

func print_arena_status() -> void:
	print("═══════════════════════════════════════")
	print("🎯 ARENA STATUS")
	print("═══════════════════════════════════════")
	print("Time Elapsed: ", Time.get_ticks_msec() / 1000.0 - test_start_time, "s")
	print("Boss HP: ", boss.current_hp, "/", boss.combat_stats.max_hp)
	print("Boss Phase: ", boss.get_current_phase())
	print("Boss State: ", _get_boss_state_name())
	print("Player HP: ", player.current_hp if player else "N/A", "/", player.combat_stats.max_hp if player else "N/A")
	print("God Mode: ", god_mode)
	print("Total Attacks: ", total_attacks)
	print("═══════════════════════════════════════")
