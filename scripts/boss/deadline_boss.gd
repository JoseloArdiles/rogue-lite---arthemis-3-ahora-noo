extends Enemy
class_name DeadlineBoss

## Mini Boss "Deadline" - Trabajador estresado de oficina
## Ataca con clips y papeles a distancia, body slams de cerca
## Tiene 2 fases que cambian al 50% HP

# ==================== CONFIGURACIÓN ====================

@export_group("Boss Settings")
## Porcentaje de HP al que el boss entra en fase 2 (0.5 = 50% HP)
@export_range(0.0, 1.0) var phase_2_hp_threshold: float = 0.5

## Multiplicador de velocidad de movimiento durante la fase 2
@export var enrage_speed_multiplier: float = 1.3

## Multiplicador de velocidad de ataque en fase 2 (menor = más rápido)
@export var enrage_attack_speed_multiplier: float = 0.7

@export_group("Attack Ranges")
## Distancia máxima para realizar ataques cuerpo a cuerpo en píxeles
@export var melee_range: float = 100.0

## Distancia preferida que el boss intenta mantener del jugador en píxeles
@export var preferred_distance: float = 250.0

@export_group("Projectiles")
## Escena del proyectil de clip para ataques a distancia
@export var clip_scene: PackedScene

## Escena del proyectil de papel para ataques urgentes
@export var paper_scene: PackedScene

## Daño infligido por el ataque de grapadora pesada
@export var heavy_stapler_damage: int = 3

@export_group("Body Slam")
## Daño base del ataque de body slam
@export var body_slam_damage: int = 2

## Radio de efecto del body slam en píxeles
@export var body_slam_radius: float = 120.0

## Fuerza de empuje del body slam
@export var body_slam_knockback: int = 400

@export_group("Phase 2")
## Escena de los minions que aparecen en fase 2 (carpetas voladoras)
@export var minion_scene: PackedScene

## Número máximo de minions activos simultáneamente
@export var max_minions: int = 3

## Intervalo en segundos entre spawns de minions
@export var minion_spawn_interval: float = 25.0

# ==================== REFERENCIAS ====================

@onready var attack_timer: Timer = $AttackTimer
@onready var body_slam_hitbox: Hitbox = $BodySlamHitbox
@onready var minion_spawn_timer: Timer = $MinionSpawnTimer
@onready var telegraph_sprite: Sprite2D = $TelegraphSprite

# ==================== ESTADO ====================

var current_phase: int = 1
var is_in_phase_2: bool = false
var target: Node2D = null
var distance_to_target: float = 0.0

var can_attack: bool = true
var is_attacking: bool = false
var is_body_slamming: bool = false

var active_minions: Array = []

# Stats originales (para restaurar después de buffs)
var original_speed: int = 0
var original_attack_cooldown: float = 0.0

# ==================== SEÑALES ====================

signal phase_changed(new_phase: int)
signal body_slam_started()
signal body_slam_impact()

# ==================== SETUP ====================

func _ready() -> void:
	# Auto-configurar colisiones del boss
	Constants.setup_collision(self, "boss")
	
	super._ready()
	add_to_group("enemies")
	
	# Guardar stats originales
	original_speed = combat_stats.move_speed
	original_attack_cooldown = combat_stats.attack_cooldown
	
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
		Constants.setup_collision(body_slam_hitbox, "boss_hitbox")
		body_slam_hitbox.damage = body_slam_damage
		body_slam_hitbox.knockback_force = body_slam_knockback
		body_slam_hitbox.target_players = true
		body_slam_hitbox.disable()
		print("Boss body slam hitbox configured")
	
	# Telegraph inicialmente invisible
	if telegraph_sprite:
		telegraph_sprite.visible = false
	
	print("DeadlineBoss initialized - Phase 1")

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	# Actualizar target y distancia
	_update_target()
	
	# Verificar cambio de fase
	if not is_in_phase_2:
		_check_phase_transition()

# ==================== TARGET Y DISTANCIA ====================

func _update_target() -> void:
	# Buscar jugador más cercano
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

# ==================== SISTEMA DE FASES ====================

func _check_phase_transition() -> void:
	var hp_percent = get_hp_percent()
	
	if hp_percent <= phase_2_hp_threshold:
		enter_phase_2()

func enter_phase_2() -> void:
	if is_in_phase_2:
		return
	
	is_in_phase_2 = true
	current_phase = 2
	
	print("═══════════════════════════════════════")
	print("DEADLINE: ENTERING PHASE 2 - OVERTIME!")
	print("═══════════════════════════════════════")
	
	# Aplicar buffs de enrage
	combat_stats.move_speed = int(original_speed * enrage_speed_multiplier)
	combat_stats.attack_cooldown = original_attack_cooldown * enrage_attack_speed_multiplier
	
	# Iniciar spawn de minions
	if minion_scene:
		minion_spawn_timer.start()
	
	# Efecto visual (parpadeo rápido)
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

# ==================== SISTEMA DE ATAQUE ====================

func try_attack() -> void:
	if not can_attack or is_attacking or is_dead or not target:
		return
	
	can_attack = false
	is_attacking = true
	
	# Decidir tipo de ataque según distancia
	if distance_to_target <= melee_range:
		perform_body_slam()
	else:
		perform_ranged_attack()
	
	# Cooldown
	attack_timer.start(combat_stats.attack_cooldown)

func _on_attack_timer_timeout() -> void:
	can_attack = true

# ==================== ATAQUES A DISTANCIA ====================

func perform_ranged_attack() -> void:
	if not target:
		is_attacking = false
		return
	
	# En fase 1: alterna entre clips y papeles
	# En fase 2: puede hacer tormenta de documentos
	
	if is_in_phase_2 and randf() < 0.3:
		# 30% chance de tormenta en fase 2
		perform_document_storm()
	else:
		# Ataque normal
		var attack_type = randi() % 3
		
		match attack_type:
			0:
				shoot_clip_barrage()
			1:
				throw_urgent_memo()
			2:
				shoot_heavy_stapler()
	
	await get_tree().create_timer(0.5).timeout
	is_attacking = false

func shoot_clip_barrage() -> void:
	if not clip_scene or not target:
		return
	
	var direction = get_direction_to_target()
	
	# Disparar 3-5 clips en ráfaga
	var clip_count = 5 if is_in_phase_2 else 3
	
	for i in range(clip_count):
		var clip = clip_scene.instantiate()
		get_parent().add_child(clip)
		
		clip.global_position = global_position
		
		# Spread ligero
		var spread = randf_range(-0.2, 0.2)
		var clip_direction = direction.rotated(spread)
		
		clip.set_direction(clip_direction)
		clip.set_shooter(self)
		
		await get_tree().create_timer(0.1).timeout

func throw_urgent_memo() -> void:
	if not paper_scene or not target:
		return
	
	var paper = paper_scene.instantiate()
	get_parent().add_child(paper)
	
	paper.global_position = global_position
	paper.set_direction(get_direction_to_target())
	paper.set_shooter(self)

func shoot_heavy_stapler() -> void:
	if not clip_scene or not target:
		return
	
	# Telegraph
	if telegraph_sprite:
		telegraph_sprite.visible = true
		telegraph_sprite.rotation = get_direction_to_target().angle()
	
	await get_tree().create_timer(0.5).timeout
	
	if telegraph_sprite:
		telegraph_sprite.visible = false
	
	# Disparo pesado
	var stapler = clip_scene.instantiate()
	get_parent().add_child(stapler)
	
	stapler.global_position = global_position
	stapler.set_direction(get_direction_to_target())
	stapler.set_shooter(self)
	stapler.set_damage(heavy_stapler_damage)
	stapler.speed = 300  # Más lento

func perform_document_storm() -> void:
	if not paper_scene:
		return
	
	print("Deadline: DOCUMENT STORM!")
	
	# Disparar papeles en todas direcciones (360°)
	var paper_count = 12
	
	for i in range(paper_count):
		var angle = (PI * 2 / paper_count) * i
		var direction = Vector2(cos(angle), sin(angle))
		
		var paper = paper_scene.instantiate()
		get_parent().add_child(paper)
		
		paper.global_position = global_position
		paper.set_direction(direction)
		paper.set_shooter(self)
		
		await get_tree().create_timer(0.05).timeout

# ==================== BODY SLAM ====================

func perform_body_slam() -> void:
	if is_body_slamming:
		return
	
	is_body_slamming = true
	body_slam_started.emit()
	
	print("Deadline: BODY SLAM!")
	
	# Telegraph (agacharse y temblar)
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
		# Agacharse (escala Y menor)
		var tween = create_tween()
		tween.tween_property(animated_sprite, "scale:y", 0.7, 0.3)
		await tween.finished
		
		# Temblor
		for i in range(3):
			animated_sprite.position.x = 2
			await get_tree().create_timer(0.05).timeout
			animated_sprite.position.x = -2
			await get_tree().create_timer(0.05).timeout
		
		animated_sprite.position.x = 0

func _body_slam_jump() -> void:
	if not animated_sprite:
		return
	
	# Saltar (mover sprite hacia arriba)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(animated_sprite, "position:y", -50, 0.3)
	tween.tween_property(animated_sprite, "scale", Vector2(1, 1), 0.3)
	await tween.finished
	
	# Caer
	var tween2 = create_tween()
	tween2.tween_property(animated_sprite, "position:y", 0, 0.2)
	await tween2.finished

func _body_slam_impact() -> void:
	body_slam_impact.emit()
	
	# Activar hitbox
	if body_slam_hitbox:
		body_slam_hitbox.enable()
		await get_tree().create_timer(0.2).timeout
		body_slam_hitbox.disable()
	
	# Efecto visual de onda expansiva
	_create_shockwave_effect()

func _create_shockwave_effect() -> void:
	# Crear círculo que se expande
	var circle = Node2D.new()
	get_parent().add_child(circle)
	circle.global_position = global_position
	
	# Aquí falta agrgar  un Sprite2D o Polygon2D para la onda
	# Por ahora solo un placeholder con queue_free
	
	await get_tree().create_timer(0.5).timeout
	circle.queue_free()

# ==================== COLAPSO TOTAL (FASE 2) ====================

func perform_total_collapse() -> void:
	print("Deadline: TOTAL COLLAPSE!")
	
	# Salto MUY alto
	if animated_sprite:
		var tween = create_tween()
		tween.tween_property(animated_sprite, "position:y", -150, 0.5)
		await tween.finished
		
		# Mostrar sombra en el suelo
		_show_impact_shadow()
		
		await get_tree().create_timer(1.0).timeout
		
		# Caída devastadora
		var tween2 = create_tween()
		tween2.tween_property(animated_sprite, "position:y", 0, 0.3)
		await tween2.finished
	
	# Impacto GRANDE (80% del arena)
	if body_slam_hitbox:
		var original_radius = body_slam_radius
		body_slam_hitbox.collision_shape.shape.radius = body_slam_radius * 3
		
		body_slam_hitbox.enable()
		await get_tree().create_timer(0.3).timeout
		body_slam_hitbox.disable()
		
		body_slam_hitbox.collision_shape.shape.radius = original_radius

func _show_impact_shadow() -> void:
	# Crear sprite de sombra temporal
	var shadow = Sprite2D.new()
	get_parent().add_child(shadow)
	shadow.global_position = global_position
	
	# Configurar como círculo rojo (placeholder)
	shadow.modulate = Color(1, 0, 0, 0.5)
	
	# Pulsar
	var tween = create_tween()
	tween.set_loops(3)
	tween.tween_property(shadow, "modulate:a", 0.2, 0.3)
	tween.tween_property(shadow, "modulate:a", 0.7, 0.3)
	
	await tween.finished
	shadow.queue_free()

# ==================== FURIA DE LUNES (FASE 2) ====================

func perform_monday_fury() -> void:
	print("Deadline: MONDAY FURY!")
	
	# 2-3 body slams seguidos en diferentes direcciones
	var slam_count = 3 if is_in_phase_2 else 2
	
	for i in range(slam_count):
		# Elegir dirección aleatoria cerca del jugador
		if target:
			var random_offset = Vector2(randf_range(-100, 100), randf_range(-100, 100))
			var target_pos = target.global_position + random_offset
			
			# Moverse hacia esa posición
			mov_direction = (target_pos - global_position).normalized()
		
		await perform_body_slam()
		await get_tree().create_timer(0.3).timeout

# ==================== MINIONS (FASE 2) ====================

func _on_minion_spawn_timer_timeout() -> void:
	if not is_in_phase_2 or not minion_scene:
		return
	
	# Limpiar minions muertos
	active_minions = active_minions.filter(func(m): return is_instance_valid(m) and not m.is_dead)
	
	# Spawnear si no hay suficientes
	if active_minions.size() < max_minions:
		_spawn_minion()

func _spawn_minion() -> void:
	var minion = minion_scene.instantiate()
	get_parent().add_child(minion)
	
	# Posición aleatoria cerca del boss
	var offset = Vector2(randf_range(-150, 150), randf_range(-150, 150))
	minion.global_position = global_position + offset
	
	active_minions.append(minion)
	
	print("Deadline spawned minion: ", minion.name)

# ==================== MUERTE ====================

func _on_death() -> void:
	print("═══════════════════════════════════════")
	print("DEADLINE DEFEATED!")
	print("═══════════════════════════════════════")
	
	# Detener todos los timers
	attack_timer.stop()
	minion_spawn_timer.stop()
	
	# Destruir minions
	for minion in active_minions:
		if is_instance_valid(minion):
			minion.queue_free()
	
	# Cambiar a estado dead del FSM
	if state_machine:
		state_machine.set_state(state_machine.states.dead)
	
	# Notificar al RoundManager
	var round_manager = get_tree().get_first_node_in_group("round_manager")
	if round_manager and round_manager.has_method("complete_boss_round"):
		round_manager.complete_boss_round()
	
	# Destruir después de animación
	await get_tree().create_timer(2.0).timeout
	queue_free()

# ==================== HELPERS ====================

func is_target_in_melee_range() -> bool:
	return distance_to_target <= melee_range

func is_target_at_preferred_distance() -> bool:
	return distance_to_target >= preferred_distance * 0.8 and distance_to_target <= preferred_distance * 1.2

func get_current_phase() -> int:
	return current_phase
