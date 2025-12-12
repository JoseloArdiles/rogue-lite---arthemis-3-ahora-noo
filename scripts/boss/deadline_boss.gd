extends Enemy
class_name DeadlineBoss

## Mini Boss "Deadline" - Trabajador estresado de oficina
## ✅ MEJORADO: Telegraph visual, UI de ataques, sistema de cooldowns

# ==================== CONFIGURACIÓN ====================

const ConstantsScript = preload("res://scripts/utils/constants.gd")

@export_group("Boss Settings")
@export_range(0.0, 1.0) var phase_2_hp_threshold: float = 0.5
@export var enrage_speed_multiplier: float = 1.3
@export var enrage_attack_speed_multiplier: float = 0.7

@export_group("Attack Ranges")
@export var melee_range: float = 100.0
@export var preferred_distance: float = 250.0

@export_group("Projectiles")
@export var clip_scene: PackedScene
@export var paper_scene: PackedScene
@export var heavy_stapler_damage: int = 3

@export_group("Body Slam")
@export var body_slam_damage: int = 2
@export var body_slam_radius: float = 120.0
@export var body_slam_knockback: int = 400

@export_group("Phase 2")
@export var minion_scene: PackedScene
@export var max_minions: int = 3
@export var minion_spawn_interval: float = 25.0

# ==================== 🆕 TELEGRAPH & UI ====================

@export_group("Telegraph System")
@export var telegraph_config: BossTelegraphConfig
@export var enable_telegraph: bool = true

@export_group("Attack Names UI")
@export var enable_attack_names: bool = true

# ==================== 🆕 COOLDOWN SYSTEM ====================

@export_group("Attack Cooldowns")
@export var ranged_attack_cooldown: float = 2.0
@export var body_slam_cooldown: float = 5.0
@export var special_attack_cooldown: float = 10.0

# ==================== REFERENCIAS ====================

@onready var attack_timer: Timer = $AttackTimer
@onready var body_slam_hitbox: Hitbox = $BodySlamHitbox
@onready var minion_spawn_timer: Timer = $MinionSpawnTimer
@onready var telegraph_sprite: Sprite2D = $TelegraphSprite

# 🆕 Nuevos sistemas
var telegraph_system: BossTelegraphSystem = null
var attack_name_ui: BossAttackNameUI = null

# ==================== ESTADO ====================

var current_phase: int = 1
var is_in_phase_2: bool = false
var target: Node2D = null
var distance_to_target: float = 0.0

var can_attack: bool = true
var is_attacking: bool = false
var is_body_slamming: bool = false

var active_minions: Array = []

var original_speed: int = 0
var original_attack_cooldown: float = 0.0

# 🆕 Cooldowns por tipo
var last_ranged_attack_time: float = 0.0
var last_body_slam_time: float = 0.0
var last_special_attack_time: float = 0.0

# 🆕 Contadores de ataques (para evitar repetición)
var consecutive_ranged_attacks: int = 0
var max_consecutive_ranged: int = 3

# ==================== SEÑALES ====================

signal phase_changed(new_phase: int)
signal body_slam_started()
signal body_slam_impact()
signal attack_announced(attack_name: String)

# ==================== SETUP ====================

func _ready() -> void:
	ConstantsScript.setup_collision(self, "boss")
	AudioManager.play_sfx_at_position("enemies/boss/boss_appear", global_position, 3.0, "boss")
	super._ready()
	add_to_group("enemies")
	add_to_group("boss")
	add_to_group("deadline_boss")
	
	original_speed = combat_stats.move_speed
	original_attack_cooldown = combat_stats.attack_cooldown
	
	# 🆕 Inicializar sistemas
	_setup_telegraph_system()
	_setup_attack_ui()
	
	# Configurar timers
	if not attack_timer:
		attack_timer = Timer.new()
		add_child(attack_timer)
		attack_timer.name = "AttackTimer"
	
	attack_timer.one_shot = true
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	
	if not minion_spawn_timer:
		minion_spawn_timer = Timer.new()
		add_child(minion_spawn_timer)
		minion_spawn_timer.name = "MinionSpawnTimer"
	
	minion_spawn_timer.wait_time = minion_spawn_interval
	minion_spawn_timer.timeout.connect(_on_minion_spawn_timer_timeout)
	
	# Configurar hitbox de body slam
	if body_slam_hitbox:
		ConstantsScript.setup_collision(body_slam_hitbox, "boss_hitbox")
		body_slam_hitbox.damage = body_slam_damage
		body_slam_hitbox.knockback_force = body_slam_knockback
		body_slam_hitbox.target_players = true
		body_slam_hitbox.disable()
	
	if telegraph_sprite:
		telegraph_sprite.visible = false
	
	print("DeadlineBoss initialized - Phase 1 - Telegraph: ", enable_telegraph)

# ==================== 🆕 SETUP DE SISTEMAS ====================

func _setup_telegraph_system() -> void:
	if not enable_telegraph:
		return
	
	telegraph_system = BossTelegraphSystem.new()
	telegraph_system.name = "TelegraphSystem"
	add_child(telegraph_system)
	
	if telegraph_config:
		telegraph_system.config = telegraph_config
	
	telegraph_system.telegraph_completed.connect(_on_telegraph_completed)
	
	print("  ✅ Telegraph system initialized")

func _setup_attack_ui() -> void:
	if not enable_attack_names:
		return
	
	attack_name_ui = BossAttackNameUI.new()
	attack_name_ui.name = "AttackNameUI"
	get_tree().root.add_child(attack_name_ui)
	
	print("  ✅ Attack UI initialized")

# ==================== 🆕 SISTEMA DE COOLDOWNS ====================

func can_use_ranged_attack() -> bool:
	var current_time = Time.get_ticks_msec() / 1000.0
	return (current_time - last_ranged_attack_time) >= ranged_attack_cooldown

func can_use_body_slam() -> bool:
	var current_time = Time.get_ticks_msec() / 1000.0
	return (current_time - last_body_slam_time) >= body_slam_cooldown

func can_use_special_attack() -> bool:
	var current_time = Time.get_ticks_msec() / 1000.0
	return (current_time - last_special_attack_time) >= special_attack_cooldown

func mark_ranged_attack_used() -> void:
	last_ranged_attack_time = Time.get_ticks_msec() / 1000.0
	consecutive_ranged_attacks += 1

func mark_body_slam_used() -> void:
	last_body_slam_time = Time.get_ticks_msec() / 1000.0
	consecutive_ranged_attacks = 0

func mark_special_attack_used() -> void:
	last_special_attack_time = Time.get_ticks_msec() / 1000.0
	consecutive_ranged_attacks = 0

# ==================== SISTEMA DE FASES ====================

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_update_target()
	
	if not is_in_phase_2:
		_check_phase_transition()

func _update_target() -> void:
	var players = get_tree().get_nodes_in_group("playable_character")
	
	if players.is_empty():
		target = null
		distance_to_target = 0.0
		return
	
	var closest_player = null
	var closest_distance = INF
	
	for player in players:
		if not player is Character or player.is_dead:
			continue
		
		var dist = global_position.distance_to(player.global_position)
		if dist < closest_distance:
			closest_distance = dist
			closest_player = player
	
	target = closest_player
	distance_to_target = closest_distance

func get_direction_to_target() -> Vector2:
	if not target:
		return Vector2.ZERO
	return (target.global_position - global_position).normalized()

func _check_phase_transition() -> void:
	var hp_percent = get_hp_percent()
	
	if hp_percent <= phase_2_hp_threshold:
		enter_phase_2()

func enter_phase_2() -> void:
	if is_in_phase_2:
		return
	
	is_in_phase_2 = true
	current_phase = 2
	
	AudioManager.play_boss_music(2, 2.0)
	AudioManager.play_sfx_at_position("enemies/boss/boss_phase2", global_position, 5.0, "boss")
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	if hud_manager and hud_manager.has_method("show_boss_phase_change"):
		hud_manager.show_boss_phase_change(2, "OVERTIME MODE!")	
	# 🆕 Mostrar cambio de fase
	if attack_name_ui:
		attack_name_ui.show_attack_with_subtitle("PHASE 2", "OVERTIME MODE!", 1.0)
	
	print("═══════════════════════════════════════")
	print("DEADLINE: ENTERING PHASE 2 - OVERTIME!")
	print("═══════════════════════════════════════")
	
	combat_stats.move_speed = int(original_speed * enrage_speed_multiplier)
	combat_stats.attack_cooldown = original_attack_cooldown * enrage_attack_speed_multiplier
	
	if minion_scene:
		minion_spawn_timer.start()
	
	_phase_transition_effect()
	phase_changed.emit(2)

func _phase_transition_effect() -> void:
	if not animated_sprite:
		return
	
	for i in range(6):
		animated_sprite.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		animated_sprite.modulate = Color.WHITE
		await get_tree().create_timer(0.1).timeout

# ==================== 🆕 SISTEMA DE ATAQUE MEJORADO ====================

func try_attack() -> void:
	if not can_attack or is_attacking or is_dead or not target:
		return
	
	can_attack = false
	is_attacking = true
	
	# 🆕 Decidir tipo de ataque con lógica mejorada
	var attack_type = _choose_attack_type()
	
	match attack_type:
		"body_slam":
			await perform_body_slam()
		"special":
			await perform_special_attack()
		"ranged":
			await perform_ranged_attack()
	
	# Cooldown
	attack_timer.start(combat_stats.attack_cooldown)

func _choose_attack_type() -> String:
	# Prioridad 1: Body slam si está cerca Y puede usarlo
	if distance_to_target <= melee_range and can_use_body_slam():
		return "body_slam"
	
	# Prioridad 2: Ataque especial en fase 2 si puede
	if is_in_phase_2 and can_use_special_attack() and randf() < 0.4:
		return "special"
	
	# Prioridad 3: Ataque a distancia (pero evitar muchos seguidos)
	if can_use_ranged_attack():
		if consecutive_ranged_attacks < max_consecutive_ranged:
			return "ranged"
		else:
			# Forzar esperar a body slam
			return "ranged"  # Fallback
	
	return "ranged"

func _on_attack_timer_timeout() -> void:
	can_attack = true

# ==================== 🆕 ATAQUES CON TELEGRAPH ====================

func perform_ranged_attack() -> void:
	if not target:
		is_attacking = false
		return
	
	mark_ranged_attack_used()
	
	# Decidir tipo de ataque a distancia
	var attack_choice = randi() % 3
	
	match attack_choice:
		0:
			await shoot_clip_barrage()
		1:
			await throw_urgent_memo()
		2:
			await shoot_heavy_stapler()
	
	is_attacking = false

func shoot_clip_barrage() -> void:
	if not clip_scene or not target:
		return
	
	# 🆕 Anunciar ataque
	if attack_name_ui:
		attack_name_ui.show_attack_name("CLIP BARRAGE", 0.3)
	
	var direction = get_direction_to_target()
	var clip_count = 5 if is_in_phase_2 else 3
	
	# 🆕 Mostrar telegraphs de líneas
	if telegraph_system and enable_telegraph:
		var directions = []
		for i in range(clip_count):
			var spread = randf_range(-0.2, 0.2)
			directions.append(direction.rotated(spread))
		
		telegraph_system.show_multi_projectile_telegraph(global_position, directions, "clip_barrage")
		await telegraph_system.telegraph_completed
	
	# Disparar clips
	for i in range(clip_count):
		var clip = clip_scene.instantiate()
		get_parent().add_child(clip)
		
		clip.global_position = global_position
		
		var spread = randf_range(-0.2, 0.2)
		var clip_direction = direction.rotated(spread)
		
		clip.set_direction(clip_direction)
		clip.set_shooter(self)
		
		await get_tree().create_timer(0.1).timeout

func throw_urgent_memo() -> void:
	if not paper_scene or not target:
		return
	
	# 🆕 Anunciar ataque
	if attack_name_ui:
		attack_name_ui.show_attack_name("URGENT MEMO", 0.4)
	
	# 🆕 Telegraph
	if telegraph_system and enable_telegraph:
		var direction = get_direction_to_target()
		telegraph_system.show_line_telegraph(global_position, direction, 400.0, "urgent_memo")
		await telegraph_system.telegraph_completed
	
	var paper = paper_scene.instantiate()
	get_parent().add_child(paper)
	
	paper.global_position = global_position
	paper.set_direction(get_direction_to_target())
	paper.set_shooter(self)

func shoot_heavy_stapler() -> void:
	if not clip_scene or not target:
		return
	
	# 🆕 Anunciar ataque
	if attack_name_ui:
		attack_name_ui.show_attack_name("HEAVY STAPLER", 0.6)
	
	# 🆕 Telegraph mejorado
	if telegraph_system and enable_telegraph:
		var direction = get_direction_to_target()
		telegraph_system.show_line_telegraph(global_position, direction, 500.0, "heavy_stapler")
		await telegraph_system.telegraph_completed
	else:
		# Fallback al telegraph original
		if telegraph_sprite:
			telegraph_sprite.visible = true
			telegraph_sprite.rotation = get_direction_to_target().angle()
		
		await get_tree().create_timer(0.5).timeout
		
		if telegraph_sprite:
			telegraph_sprite.visible = false
	
	var stapler = clip_scene.instantiate()
	get_parent().add_child(stapler)
	
	stapler.global_position = global_position
	stapler.set_direction(get_direction_to_target())
	stapler.set_shooter(self)
	stapler.set_damage(heavy_stapler_damage)
	stapler.speed = 300

func perform_document_storm() -> void:
	if not paper_scene:
		return
	
	# 🆕 Anunciar ataque
	if attack_name_ui:
		attack_name_ui.show_attack_name("DOCUMENT STORM!", 0.8)
	
	print("Deadline: DOCUMENT STORM!")
	
	var paper_count = 12
	var directions = []
	
	# Preparar direcciones
	for i in range(paper_count):
		var angle = (PI * 2 / paper_count) * i
		directions.append(Vector2(cos(angle), sin(angle)))
	
	# 🆕 Telegraph
	if telegraph_system and enable_telegraph:
		telegraph_system.show_multi_projectile_telegraph(global_position, directions, "document_storm")
		await telegraph_system.telegraph_completed
	
	# Disparar
	for direction in directions:
		var paper = paper_scene.instantiate()
		get_parent().add_child(paper)
		
		paper.global_position = global_position
		paper.set_direction(direction)
		paper.set_shooter(self)
		
		await get_tree().create_timer(0.05).timeout

# ==================== 🆕 BODY SLAM CON TELEGRAPH ====================

func perform_body_slam() -> void:
	if is_body_slamming:
		return
	
	mark_body_slam_used()
	
	is_body_slamming = true
	body_slam_started.emit()
	
	# 🆕 Anunciar ataque
	if attack_name_ui:
		attack_name_ui.show_attack_name("BODY SLAM!", 0.7)
	
	AudioManager.play_sfx_at_position("enemies/boss/boss_slam", global_position, 5.0, "boss")
	
	print("Deadline: BODY SLAM!")
	
	# 🆕 Mostrar telegraph circular
	if telegraph_system and enable_telegraph:
		telegraph_system.show_circle_telegraph(global_position, body_slam_radius, "body_slam", 0.7)
		
		# Telegraph mientras se agacha
		await _body_slam_telegraph()
		
		# Esperar a que termine el telegraph
		if telegraph_system.is_active:
			await telegraph_system.telegraph_completed
	else:
		await _body_slam_telegraph()
	
	# Saltar y caer
	await _body_slam_jump()
	
	# Impacto
	_body_slam_impact()
	
	await get_tree().create_timer(0.5).timeout
	is_body_slamming = false
	is_attacking = false

func _body_slam_telegraph() -> void:
	if animated_sprite:
		var original_scale = animated_sprite.scale
		
		var tween = create_tween()
		tween.tween_property(animated_sprite, "scale", Vector2(original_scale.x, original_scale.y * 0.7), 0.3)
		await tween.finished
		
		for i in range(3):
			animated_sprite.position.x = 2
			await get_tree().create_timer(0.05).timeout
			animated_sprite.position.x = -2
			await get_tree().create_timer(0.05).timeout
		
		animated_sprite.position.x = 0

		var restore_tween = create_tween()
		restore_tween.tween_property(animated_sprite, "scale", original_scale, 0.1)
		await restore_tween.finished

func _body_slam_jump() -> void:
	if not animated_sprite:
		return

	var original_scale = animated_sprite.scale
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(animated_sprite, "position:y", -50, 0.3)
	tween.tween_property(animated_sprite, "scale", original_scale, 0.3)
	await tween.finished
	
	var tween2 = create_tween()
	tween2.tween_property(animated_sprite, "position:y", 0, 0.2)
	tween2.parallel().tween_property(animated_sprite, "scale", original_scale, 0.2)
	await tween2.finished

	animated_sprite.scale = original_scale

func _body_slam_impact() -> void:
	body_slam_impact.emit()
	
	if body_slam_hitbox:
		body_slam_hitbox.enable()
		await get_tree().create_timer(0.2).timeout
		body_slam_hitbox.disable()
	
	_create_shockwave_effect()

func _create_shockwave_effect() -> void:
	var circle = Node2D.new()
	get_parent().add_child(circle)
	circle.global_position = global_position

func _on_telegraph_completed(attack_name: String) -> void:
	print("✅ Telegraph completed for: ", attack_name)

# ==================== 🆕 ATAQUES ESPECIALES (FASE 2) ====================

func perform_special_attack() -> void:
	mark_special_attack_used()
	
	# Alternar entre ataques especiales
	if randf() < 0.5:
		await perform_total_collapse()
	else:
		await perform_monday_fury()

func perform_total_collapse() -> void:
	# 🆕 Anunciar ataque
	if attack_name_ui:
		attack_name_ui.show_attack_name_with_shake("TOTAL COLLAPSE!", 1.0, 15.0)
	
	print("Deadline: TOTAL COLLAPSE!")
	
	# 🆕 Telegraph GRANDE
	if telegraph_system and enable_telegraph:
		telegraph_system.show_circle_telegraph(global_position, body_slam_radius * 3, "total_collapse", 1.0)
		await telegraph_system.telegraph_completed
	
	# Salto MUY alto
	if animated_sprite:
		var tween = create_tween()
		tween.tween_property(animated_sprite, "position:y", -150, 0.5)
		await tween.finished
		
		await get_tree().create_timer(1.0).timeout
		
		var tween2 = create_tween()
		tween2.tween_property(animated_sprite, "position:y", 0, 0.3)
		await tween2.finished
	
	# Impacto GRANDE
	if body_slam_hitbox:
		var original_radius = body_slam_radius
		body_slam_hitbox.collision_shape.shape.radius = body_slam_radius * 3
		
		body_slam_hitbox.enable()
		await get_tree().create_timer(0.3).timeout
		body_slam_hitbox.disable()
		
		body_slam_hitbox.collision_shape.shape.radius = original_radius

func perform_monday_fury() -> void:
	# 🆕 Anunciar ataque
	if attack_name_ui:
		attack_name_ui.show_attack_name("MONDAY FURY!", 0.9)
	
	print("Deadline: MONDAY FURY!")
	
	var slam_count = 3 if is_in_phase_2 else 2
	
	for i in range(slam_count):
		if target:
			var random_offset = Vector2(randf_range(-100, 100), randf_range(-100, 100))
			var target_pos = target.global_position + random_offset
			
			mov_direction = (target_pos - global_position).normalized()
		
		await perform_body_slam()
		await get_tree().create_timer(0.3).timeout

# ==================== MINIONS ====================

func _on_minion_spawn_timer_timeout() -> void:
	if not is_in_phase_2 or not minion_scene:
		return
	
	active_minions = active_minions.filter(func(m): return is_instance_valid(m) and not m.is_dead)
	
	if active_minions.size() < max_minions:
		_spawn_minion()

func _spawn_minion() -> void:
	var minion = minion_scene.instantiate()
	get_parent().add_child(minion)
	
	var offset = Vector2(randf_range(-150, 150), randf_range(-150, 150))
	minion.global_position = global_position + offset
	
	active_minions.append(minion)
	
	print("Deadline spawned minion: ", minion.name)

# ==================== MUERTE ====================

func _on_death() -> void:
	print("═══════════════════════════════════════")
	print("DEADLINE DEFEATED!")
	print("═══════════════════════════════════════")
	
	AudioManager.stop_boss_music(1.0)
	AudioManager.play_sfx_at_position("enemies/boss/boss_death", global_position, 5.0, "boss")
	
	# 🆕 Limpiar sistemas
	if telegraph_system:
		telegraph_system.cancel_telegraph()
	
	if attack_name_ui:
		attack_name_ui.hide_attack_name()
	
	attack_timer.stop()
	minion_spawn_timer.stop()
	
	for minion in active_minions:
		if is_instance_valid(minion):
			minion.queue_free()
	
	if state_machine:
		state_machine.set_state(state_machine.states.dead)
	
	var round_manager = get_tree().get_first_node_in_group("round_manager")
	if round_manager and round_manager.has_method("complete_boss_round"):
		round_manager.complete_boss_round()
	
	await get_tree().create_timer(2.0).timeout
	queue_free()

# ==================== HELPERS ====================

func is_target_in_melee_range() -> bool:
	return distance_to_target <= melee_range

func is_target_at_preferred_distance() -> bool:
	return distance_to_target >= preferred_distance * 0.8 and distance_to_target <= preferred_distance * 1.2

func get_current_phase() -> int:
	return current_phase
