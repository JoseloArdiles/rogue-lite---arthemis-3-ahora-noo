extends PlayerCharacter
class_name Knight

## Knight - Guerrero cuerpo a cuerpo
## ✅ CORREGIDO: Indicador solo visible para jugador local

# ✅ Precargar script de constants para funciones estáticas
const ChargeIndicators = preload("res://scripts/combat/indicators/charge_indicator_types.gd")

# Referencias específicas del Knight
@onready var sword: Node2D = get_node('sword')
@onready var sword_animation_player: AnimationPlayer = sword.get_node('SwordAnimationPlayer')
@onready var slash_sprite: Sprite2D = sword.get_node("SlashSprite2D")
@onready var sword_hitbox: Area2D = sword.get_node('Node2D/Sprite2D/Hitbox')

var can_attack: bool = true
var attack_cooldown_timer: float = 0.0

# ==================== ⚔️ SISTEMA DE AUTO-ATAQUE ====================
@export_group("Auto Attack")
@export var auto_attack_enabled: bool = true
@export var auto_attack_range: float = 150.0
@export var force_auto_attack: bool = false

# Variables internas
var nearest_enemy: Enemy = null

# Sistema de Ataque Potenciado
var power_attack_system: ComboChargeSystem = null
var power_attack_indicator: ChargeIndicatorBase = null
var power_attack_preview: Node2D = null

@export_group("Power Attack", "power_")
@export var power_enabled: bool = true
@export var power_hits_required: int = 3
@export var power_accumulate: bool = false
@export var power_damage_multiplier: float = 2.0
@export var power_area_multiplier: float = 1.8
@export var power_show_preview: bool = true
@export var power_preview_color: Color = Color(1.0, 0.3, 0.3, 0.4)

enum IndicatorType {
	NUMERIC,
	BAR,
	ICONS,
	RADIAL,
	COMBO
}

@export var power_indicator_type: IndicatorType = IndicatorType.RADIAL
@export var power_indicator_anchor: ChargeIndicatorBase.AnchorPosition = ChargeIndicatorBase.AnchorPosition.OVERHEAD
@export var power_indicator_offset: Vector2 = Vector2(-40, -60)

# Variables internas
var is_power_attack_ready: bool = false

# ==================== SETUP ====================

func _on_player_ready() -> void:
	add_to_group("knight")
	
	if slash_sprite:
		slash_sprite.visible = false
	
	# ✅ CORREGIDO: Usar script precargado para función estática
	if sword_hitbox:
		ConstantsScript.setup_collision(sword_hitbox, "player_hitbox")
		sword_hitbox.damage = combat_stats.base_damage
		sword_hitbox.knockback_force = combat_stats.knockback_force
		sword_hitbox.target_enemies = true
		sword_hitbox.target_players = false
		sword_hitbox.start_disabled = true
		sword_hitbox.disable()
	
	# Inicializar sistema de ataque potenciado
	if power_enabled:
		_setup_power_attack_system()
	
	print("Knight initialized - Power Attack: ", power_enabled)

func get_character_type() -> String:
	return "knight"

# ==================== PROCESAMIENTO ====================

func _process(delta: float) -> void:
	if is_dead:
		return
	
	# Actualizar timer de cooldown
	if not can_attack:
		attack_cooldown_timer -= delta
		if attack_cooldown_timer <= 0:
			can_attack = true
	
	# Actualizar preview del power attack
	if power_show_preview and is_power_attack_ready and power_attack_preview:
		_update_power_attack_preview()
	
	# Rotar espada
	if is_ai_controlled:
		_process_ai_sword_rotation()
	elif is_local_player:
		_process_player_sword_rotation()

func _update_power_attack_preview() -> void:
	if not power_attack_preview:
		return
	
	# Mostrar solo si puede atacar
	power_attack_preview.visible = can_attack
	
	if power_attack_preview.visible:
		power_attack_preview.queue_redraw()

func _draw_power_preview() -> void:
	if not power_attack_preview or not power_attack_preview.visible:
		return
	
	# Calcular tamaño aumentado del hitbox
	var original_shape = sword_hitbox.collision_shape.shape as Shape2D
	
	if original_shape is CircleShape2D:
		var circle = original_shape as CircleShape2D
		var new_radius = circle.radius * power_area_multiplier
		
		# Dibujar círculo en la posición del hitbox
		var hitbox_pos = sword_hitbox.global_position - global_position
		draw_circle(hitbox_pos, new_radius, power_preview_color)
		draw_arc(hitbox_pos, new_radius, 0, TAU, 64, Color(power_preview_color.r, power_preview_color.g, power_preview_color.b, 1.0), 3.0)

func _process_player_sword_rotation() -> void:
	var mouse_direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	
	# Flip del sprite
	if mouse_direction.x > 0 and animated_sprite.flip_h:
		animated_sprite.flip_h = false
	elif mouse_direction.x < 0 and not animated_sprite.flip_h:
		animated_sprite.flip_h = true
	
	# Rotación de la espada
	sword.rotation = mouse_direction.angle()
	
	# Actualizar hitbox
	if sword_hitbox:
		sword_hitbox.knockback_direction = mouse_direction
		sword_hitbox.damage = combat_stats.base_damage
		sword_hitbox.knockback_force = combat_stats.knockback_force
	
	# Flip vertical
	if sword.scale.y == 1 and mouse_direction.x < 0:
		sword.scale.y = -1 
	elif sword.scale.y == -1 and mouse_direction.x > 0:
		sword.scale.y = 1
	
	# Sistema de auto-ataque
	if auto_attack_enabled:
		_handle_auto_attack()

func _process_ai_sword_rotation() -> void:
	var target = get_ai_attack_target()
	
	if is_instance_valid(target):
		var direction_to_target = (target.global_position - global_position).normalized()
		
		# Flip sprite
		if direction_to_target.x > 0 and animated_sprite.flip_h:
			animated_sprite.flip_h = false
		elif direction_to_target.x < 0 and not animated_sprite.flip_h:
			animated_sprite.flip_h = true
		
		# Rotar espada
		sword.rotation = direction_to_target.angle()
		
		# Actualizar hitbox
		if sword_hitbox:
			sword_hitbox.knockback_direction = direction_to_target
			sword_hitbox.damage = combat_stats.base_damage
			sword_hitbox.knockback_force = combat_stats.knockback_force
		
		# Flip vertical
		if sword.scale.y == 1 and direction_to_target.x < 0:
			sword.scale.y = -1 
		elif sword.scale.y == -1 and direction_to_target.x > 0:
			sword.scale.y = 1
	else:
		if mov_direction.length() > 0.1:
			sword.rotation = mov_direction.angle()
			
			if mov_direction.x > 0 and animated_sprite.flip_h:
				animated_sprite.flip_h = false
			elif mov_direction.x < 0 and not animated_sprite.flip_h:
				animated_sprite.flip_h = true

# ==================== INPUT ====================

func _input(event: InputEvent) -> void:
	if not is_local_player:
		return
	
	# 🔧 DEBUG: Forzar carga completa con F1
	if event.is_action_pressed("ui_page_up") and power_attack_system:
		print("🔧 DEBUG: Forcing power attack charges to MAX")
		for i in power_hits_required:
			power_attack_system.add_charge()
		print("  → Charges: ", power_attack_system.get_current_charges(), "/", power_attack_system.get_max_charges())
	
	# Toggle auto-ataque con clic derecho
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if not force_auto_attack:
				auto_attack_enabled = not auto_attack_enabled
				print("Knight Auto-attack: ", "ON" if auto_attack_enabled else "OFF")
			else:
				print("Knight Auto-attack is FORCED - Cannot toggle!")

func _get_player_input() -> void:
	# Movimiento
	mov_direction = Vector2.ZERO
	if Input.is_action_pressed("move_down"):
		mov_direction += Vector2.DOWN
	if Input.is_action_pressed("move_left"):
		mov_direction += Vector2.LEFT
	if Input.is_action_pressed("move_right"):
		mov_direction += Vector2.RIGHT
	if Input.is_action_pressed("move_up"):
		mov_direction += Vector2.UP
	
	# Ataque manual
	if Input.is_action_just_pressed("move_attack") and can_attack:
		if not sword_animation_player.is_playing():
			_perform_attack()

func _get_ai_input() -> void:
	# Obtener dirección de movimiento de IA
	super._get_ai_input()
	
	# IA también ataca
	if should_ai_attack() and can_attack:
		if not sword_animation_player.is_playing():
			_perform_attack()

# ==================== ⚔️ AUTO-ATAQUE ====================

func _handle_auto_attack() -> void:
	if force_auto_attack:
		auto_attack_enabled = true
	
	nearest_enemy = _find_nearest_enemy()
	
	if nearest_enemy and can_attack:
		var distance = global_position.distance_to(nearest_enemy.global_position)
		
		if distance <= auto_attack_range:
			# Rotar espada hacia el enemigo
			var direction_to_enemy = (nearest_enemy.global_position - global_position).normalized()
			sword.rotation = direction_to_enemy.angle()
			
			# Actualizar dirección de knockback
			if sword_hitbox:
				sword_hitbox.knockback_direction = direction_to_enemy
			
			# Atacar
			if not sword_animation_player.is_playing():
				_perform_attack()

func _find_nearest_enemy() -> Enemy:
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	
	var closest: Enemy = null
	var min_distance = INF
	
	for enemy in enemies:
		if enemy is Enemy and is_instance_valid(enemy) and not enemy.is_dead:
			var distance = global_position.distance_to(enemy.global_position)
			if distance < min_distance:
				min_distance = distance
				closest = enemy
	
	return closest

# ==================== 🗡️ ATAQUE ====================

func _perform_attack() -> void:
	# Verificar si es ataque potenciado
	var is_power = power_enabled and power_attack_system and power_attack_system.can_use()
	
	print("=== KNIGHT ATTACK ===")
	print("  Power enabled: ", power_enabled)
	print("  Has system: ", power_attack_system != null)
	print("  Can use: ", power_attack_system.can_use() if power_attack_system else false)
	print("  Is power attack: ", is_power)
	
	if is_power:
		_perform_power_attack()
	else:
		_perform_normal_attack()
	
	# Activar cooldown (común)
	can_attack = false
	attack_cooldown_timer = combat_stats.attack_cooldown

func _perform_normal_attack() -> void:
	# Animación de ataque
	sword_animation_player.play('attack')
	AudioManager.play_sfx_at_position(
		"combat/knight/sword_swing_" + str(randi() % 3 + 1),
		global_position,
		AudioManager.config.weapon_volume_modifier,
		"ally_attack"
	)
	
	# ✅ Configurar hitbox ANTES de activar
	if sword_hitbox:
		sword_hitbox.damage = combat_stats.base_damage
		sword_hitbox.knockback_force = combat_stats.knockback_force
		print("  → Normal Attack Damage: ", sword_hitbox.damage)
		sword_hitbox.enable()
	
	# Sincronizar
	if multiplayer.has_multiplayer_peer():
		var sword_rot = sword.rotation
		rpc("_sync_attack", sword_rot)
	
	# Desactivar hitbox al terminar la animación
	if sword_animation_player.current_animation_length > 0:
		await get_tree().create_timer(sword_animation_player.current_animation_length).timeout
		if is_instance_valid(sword_hitbox):
			sword_hitbox.disable()
			print("  → Hitbox disabled")

func _perform_power_attack() -> void:
	print("⚔️⚔️⚔️ POWER ATTACK ACTIVATED! ⚔️⚔️⚔️")
	
	# Usar carga
	power_attack_system.use_charge()
	
	# 🎯 CORREGIDO: Configurar daño y área ANTES de habilitar hitbox
	var original_radius: float = 0.0
	var original_damage: int = combat_stats.base_damage
	var enhanced_damage: int = int(combat_stats.base_damage * power_damage_multiplier)  # ✅ DECLARAR AQUÍ
	
	if sword_hitbox and sword_hitbox.collision_shape:
		# Guardar valores originales
		original_damage = sword_hitbox.damage
		
		# ✅ Aumentar daño PRIMERO
		sword_hitbox.damage = enhanced_damage
		
		print("  → Power Attack Damage: ", enhanced_damage, " (", power_damage_multiplier, "x)")
		
		# ✅ Aumentar área
		var shape = sword_hitbox.collision_shape.shape
		if shape is CircleShape2D:
			var circle = shape as CircleShape2D
			original_radius = circle.radius
			circle.radius = original_radius * power_area_multiplier
			print("  → Power Attack Radius: ", circle.radius, " (", power_area_multiplier, "x)")
	
	# Efecto visual especial
	_create_power_attack_effect()
	
	# 🎯 CORREGIDO: Sonido espacial con prioridad local
	if is_local_player:
		AudioManager.play_sfx(
			"combat/knight/power_slash",
			AudioManager.config.weapon_volume_modifier + 5.0
		)
	else:
		AudioManager.play_sfx_at_position(
			"combat/knight/power_slash",
			global_position,
			AudioManager.config.weapon_volume_modifier + 5.0,
			"ally_attack",
			500.0
		)
	
	# ✅ ACTIVAR hitbox con stats aumentados
	if sword_hitbox:
		sword_hitbox.enable()
	
	# Animación más lenta y dramática
	sword_animation_player.speed_scale = 0.8
	sword_animation_player.play('attack')
	
	# Sincronizar
	if multiplayer.has_multiplayer_peer():
		rpc("_sync_power_attack", sword.rotation, enhanced_damage)  # ✅ Ahora está en scope
	
	# ✅ Esperar a que termine la animación COMPLETA
	var attack_duration = sword_animation_player.current_animation_length / 0.8
	await get_tree().create_timer(attack_duration).timeout
	
	# ✅ RESTAURAR stats y desactivar hitbox
	if is_instance_valid(sword_hitbox):
		sword_hitbox.disable()
		
		# Restaurar daño
		sword_hitbox.damage = original_damage
		
		# Restaurar radio
		if sword_hitbox.collision_shape and sword_hitbox.collision_shape.shape is CircleShape2D:
			var circle = sword_hitbox.collision_shape.shape as CircleShape2D
			circle.radius = original_radius
		
		print("  → Stats restored to normal")
	
	# Restaurar velocidad de animación
	sword_animation_player.speed_scale = 1.0

func _create_power_attack_effect() -> void:
	# Onda expansiva roja
	var shockwave = Node2D.new()
	shockwave.global_position = global_position
	get_tree().root.add_child(shockwave)
	
	# Dibujar círculo
	var circle = ColorRect.new()
	circle.size = Vector2(40, 40)
	circle.position = Vector2(-20, -20)
	circle.color = Color(1.0, 0.2, 0.2, 0.6)
	shockwave.add_child(circle)
	
	var tween = shockwave.create_tween()
	tween.set_parallel(true)
	tween.tween_property(circle, "scale", Vector2(power_area_multiplier * 3, power_area_multiplier * 3), 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "modulate:a", 0.0, 0.5)
	
	await tween.finished
	shockwave.queue_free()

# RPC para sincronizar ataque completo
@rpc("any_peer", "call_local", "reliable")
func _sync_attack(sword_rotation: float) -> void:
	# Solo ejecutar en clientes remotos
	if is_local_player or is_ai_controlled:
		return
	
	# Aplicar rotación de espada
	if sword:
		sword.rotation = sword_rotation
	
	# Reproducir animación
	if sword_animation_player and not sword_animation_player.is_playing():
		sword_animation_player.play('attack')
	
	# ACTIVAR/DESACTIVAR HITBOX TAMBIÉN EN CLIENTES
	if sword_hitbox:
		sword_hitbox.enable()
		if sword_animation_player.current_animation_length > 0:
			await get_tree().create_timer(sword_animation_player.current_animation_length).timeout
			if is_instance_valid(sword_hitbox):
				sword_hitbox.disable()
	
	print("Remote Knight attack synced: ", name)

@rpc("any_peer", "call_local", "reliable")
func _sync_power_attack(sword_rotation: float, enhanced_damage: int) -> void:
	if is_local_player or is_ai_controlled:
		return
	
	if sword:
		sword.rotation = sword_rotation
	
	if sword_hitbox:
		sword_hitbox.damage = enhanced_damage
	
	if sword_animation_player:
		sword_animation_player.speed_scale = 0.8
		sword_animation_player.play('attack')
	
	_create_power_attack_effect()

func _setup_power_attack_system() -> void:
	# Crear sistema de combo
	power_attack_system = ComboChargeSystem.new()
	add_child(power_attack_system)
	
	power_attack_system.charges_required = power_hits_required
	power_attack_system.accumulate_charges = power_accumulate
	power_attack_system.ability_name = "Power Attack"
	power_attack_system.initialize(self)
	
	# Conectar señal de ready
	power_attack_system.charge_ready.connect(_on_power_attack_ready)
	power_attack_system.charge_used.connect(_on_power_attack_used)
	
	# ✅ CORREGIDO: Solo crear indicador si es jugador local
	if is_local_player:
		_create_power_attack_indicator()
	
	# Crear preview si está habilitado
	if power_show_preview:
		_create_power_attack_preview()
	
	print("✅ Power Attack System initialized for Knight")

func _create_power_attack_indicator() -> void:
	# Determinar tipo de indicador usando las clases del archivo precargado
	match power_indicator_type:
		IndicatorType.NUMERIC:
			power_attack_indicator = ChargeIndicators.NumericChargeIndicator.new()
		IndicatorType.BAR:
			power_attack_indicator = ChargeIndicators.BarChargeIndicator.new()
		IndicatorType.ICONS:
			power_attack_indicator = ChargeIndicators.IconChargeIndicator.new()
		IndicatorType.RADIAL:
			power_attack_indicator = ChargeIndicators.RadialChargeIndicator.new()
		IndicatorType.COMBO:
			power_attack_indicator = ChargeIndicators.ComboChargeIndicator.new()
	
	if not power_attack_indicator:
		return
	
	# Configurar posición
	power_attack_indicator.anchor = power_indicator_anchor
	power_attack_indicator.offset = power_indicator_offset
	
	# Agregar al HUD
	var hud = get_tree().get_first_node_in_group("hud_manager")
	if hud:
		hud.add_child(power_attack_indicator)
	else:
		get_tree().root.add_child(power_attack_indicator)
	
	power_attack_indicator.initialize(self, power_attack_system)
	
	print("  ✅ Power Attack indicator created (LOCAL ONLY): ", power_indicator_type)

func _create_power_attack_preview() -> void:
	power_attack_preview = Node2D.new()
	power_attack_preview.name = "PowerAttackPreview"
	add_child(power_attack_preview)
	power_attack_preview.visible = false

func _on_power_attack_ready() -> void:
	is_power_attack_ready = true
	print("⚔️ Power Attack READY!")

func _on_power_attack_used() -> void:
	is_power_attack_ready = false
	if power_attack_preview:
		power_attack_preview.visible = false
