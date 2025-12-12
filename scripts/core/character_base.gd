extends CharacterBody2D
class_name Character

## Clase base abstracta para todos los personajes (jugadores, IA y enemigos)
## Proporciona funcionalidad común: movimiento, vida, daño

# Referencias comunes
@onready var animated_sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var state_machine: Node = get_node_or_null("FiniteStateMachine")

## Estadísticas de combate del personaje (HP, velocidad, daño, etc.)
@export var combat_stats: CombatStats

## ✨ Configuración de efectos visuales
@export var hit_effects: HitEffectsConfig

# Variables de estado
var current_hp: int = 0
var is_dead: bool = false
var is_taking_knockback: bool = false

# Variables de movimiento
var mov_direction: Vector2 = Vector2.ZERO
const FRICTION: float = 0.15

#  Sistema de trail
var knockback_trail: KnockbackTrail = null
#  Sistema de derribado
var downed_system: DownedSystem = null
# Señales para eventos importantes
signal health_changed(new_hp: int, max_hp: int)
signal healed(amount: int)
signal damaged(amount: int)
signal death()

func _ready() -> void:
	# Inicializar stats si no hay combat_stats asignado
	if not combat_stats:
		combat_stats = CombatStats.new()
		push_warning(name, ": No CombatStats assigned, using defaults")
	
	# ✨ Cargar configuración de efectos por defecto si no existe
	if not hit_effects:
		hit_effects = HitEffectsConfig.new()
		push_warning(name, ": No HitEffectsConfig assigned, using defaults")
	
	# ✨ NUEVO: Crear sistema de trail si está habilitado
	if hit_effects.enable_knockback_trail:
		knockback_trail = KnockbackTrail.new()
		add_child(knockback_trail)
	
	# Inicializar HP
	current_hp = combat_stats.max_hp
	health_changed.emit(current_hp, combat_stats.max_hp)
	
	# Setup inicial de subclases
	_on_ready()
	downed_system = get_tree().get_first_node_in_group("downed_system")
	if not downed_system:
		push_warning(name, ": DownedSystem not found in scene tree")
## Método virtual para subclases
func _on_ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	# Regeneración pasiva de HP
	if combat_stats.hp_regen_rate > 0 and current_hp < combat_stats.max_hp:
		heal(int(combat_stats.hp_regen_rate * delta))
	
	# Permitir que subclases sobrescriban
	_physics_update(delta)

## Método virtual para subclases
func _physics_update(_delta: float) -> void:
	# Movimiento básico (puede ser sobrescrito)
	if not is_taking_knockback:
		move()
	
	move_and_slide()
	velocity = lerp(velocity, Vector2.ZERO, FRICTION)

## Movimiento básico
func move() -> void:
	mov_direction = mov_direction.normalized()
	velocity += mov_direction * combat_stats.acceleration
	velocity = velocity.limit_length(combat_stats.move_speed)

# ==================== ✨ SISTEMA DE CURACIÓN MEJORADO ====================

## Sistema de curación con efectos visuales
func heal(amount: int) -> void:
	if is_dead:
		return
	
	var old_hp = current_hp
	current_hp = min(current_hp + amount, combat_stats.max_hp)
	var actual_heal = current_hp - old_hp
	
	if actual_heal > 0:
		healed.emit(actual_heal)
		health_changed.emit(current_hp, combat_stats.max_hp)
		
		# ✨ Efectos visuales de curación
		if hit_effects and VFXManager:
			VFXManager.heal_effect(self, actual_heal, hit_effects)
		
		_on_healed(actual_heal)

## Método virtual para efectos de curación adicionales
func _on_healed(_amount: int) -> void:
	pass

# ==================== ✨ SISTEMA DE DAÑO MEJORADO ====================
## Sistema de daño sincronizado con efectos visuales y sistema de derribado
func take_damage(amount: int, direction: Vector2, force: int) -> void:
	print("🩸 ", name, " taking damage: ", amount, " | Current HP: ", current_hp)
	
	if is_dead:
		print("   → Already dead, ignoring damage")
		return
	
	# ✨ Verificar invulnerabilidad temporal
	if has_meta("is_invulnerable") and get_meta("is_invulnerable") == true:
		print("   → Invulnerable, ignoring damage")
		return
	
	# ✨ Verificar si está derribado y los enemigos no pueden atacar derribados
	if downed_system and downed_system.is_character_downed(self):
		if not downed_system.config.enemies_attack_downed:
			print("   → Is downed and enemies can't attack downed, ignoring damage")
			return
		else:
			# Aplicar multiplicador de daño
			var original_amount = amount
			amount = int(amount * downed_system.config.enemies_attack_downed_damage_multiplier)
			print("   → Is downed, damage reduced from ", original_amount, " to ", amount)
	
	# Solo aplicar daño si somos autoridad (evita duplicación)
	var is_authority = not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()
	
	if is_authority:
		current_hp -= amount
		print("   → HP reduced to: ", current_hp, "/", combat_stats.max_hp)
		
		# Emitir señales
		damaged.emit(amount)
		health_changed.emit(current_hp, combat_stats.max_hp)
		
		# ✅ CORREGIDO: Calcular is_critical una sola vez
		var is_critical = _is_critical_hit(amount)
		
		# ✨ Efectos visuales de daño
		if hit_effects and VFXManager:
			if is_critical:
				VFXManager.critical_damage_effect(self, amount, hit_effects)
			else:
				VFXManager.damage_effect(self, amount, hit_effects)
		
		# 🎯 SONIDO ESPACIAL DE IMPACTO
		var impact_sound = "impact/hit_critical" if is_critical else "impact/hit_heavy"
		
		AudioManager.play_sfx_at_position(
			impact_sound,
			global_position,
			AudioManager.config.impact_volume_modifier,
			"impact"
		)
		
		# Sincronizar daño con otros jugadores
		if multiplayer.has_multiplayer_peer():
			rpc("_sync_take_damage", current_hp, direction, force, amount)
	
	# Aplicar knockback (visual, todos los clientes)
	apply_knockback(direction, force)
	
	# Estado hurt si existe
	if state_machine and state_machine.states.has("hurt"):
		state_machine.set_state(state_machine.states.hurt)
	
	# Permitir personalización del daño
	_on_damage_taken(amount, direction, force)
	
	# 🔴 CRÍTICO: Verificar muerte o derribado SOLO en autoridad
	if is_authority and current_hp <= 0:
		print("   ⚠️ HP reached 0, calling _handle_death_or_downed()")
		_handle_death_or_downed()



##  Manejar muerte o derribado
func _handle_death_or_downed() -> void:
	print("💀 _handle_death_or_downed() called for: ", name)
	print("   → is_dead: ", is_dead)
	print("   → Type: ", get_class())
	print("   → Is PlayerCharacter: ", self is PlayerCharacter)
	
	# Solo PlayerCharacters pueden ser derribados
	if self is PlayerCharacter:
		print("   → IS PlayerCharacter, checking downed system...")
		
		if downed_system:
			print("   → DownedSystem found")
			print("   → Config enabled: ", downed_system.config.enable_downed_system)
			
			if downed_system.config.enable_downed_system:
				print("   → DownedSystem ENABLED")
				
				# Si ya está derribado, muere definitivamente
				if downed_system.is_character_downed(self):
					print("   → Already downed, dying permanently")
					die()
				else:
					# Entrar en estado derribado
					print("   →  Calling down_character()")
					downed_system.down_character(self)
					
					#  CRÍTICO: Verificar que realmente se derribó
					if downed_system.is_character_downed(self) and current_hp > 0:
						print("   →  Successfully downed, HP is now: ", current_hp)
						return  # ← SALIR SIN LLAMAR A die()
					else:
						print("   → ❌ Downed failed, dying")
						die()
			else:
				print("   → DownedSystem DISABLED, dying normally")
				die()
		else:
			print("   → DownedSystem NOT FOUND, dying normally")
			die()
	else:
		print("   → NOT PlayerCharacter (is Enemy), dying normally")
		die()



## ✨ Determinar si el golpe es crítico
func _is_critical_hit(damage: int) -> bool:
	# 20% de probabilidad de crítico o si el daño supera el doble del base
	return damage >= combat_stats.base_damage * 2 or randf() < 0.2

# RPC para sincronizar daño
@rpc("any_peer", "call_local", "reliable")
func _sync_take_damage(new_hp: int, direction: Vector2, force: int, damage_amount: int) -> void:
	#  CRÍTICO: Solo procesar en CLIENTES, NO en autoridad
	var is_authority = not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()
	if is_authority:
		return  # La autoridad ya procesó el daño
	
	# Actualizar HP
	current_hp = new_hp
	health_changed.emit(current_hp, combat_stats.max_hp)
	
	# ✨ Efectos visuales en clientes remotos
	if hit_effects and VFXManager:
		var is_critical = _is_critical_hit(damage_amount)
		if is_critical:
			VFXManager.critical_damage_effect(self, damage_amount, hit_effects)
		else:
			VFXManager.damage_effect(self, damage_amount, hit_effects)
	
	# Aplicar knockback visual
	apply_knockback(direction, force)
	
	# Estado hurt
	if state_machine and state_machine.states.has("hurt"):
		state_machine.set_state(state_machine.states.hurt)
	
	#  CRÍTICO: Verificar muerte o derribado en clientes
	if current_hp <= 0 and not is_dead:
		_handle_death_or_downed()
## Método virtual para personalizar recepción de daño
func _on_damage_taken(_amount: int, _direction: Vector2, _force: int) -> void:
	pass

## Aplicar knockback con trail opcional
func apply_knockback(direction: Vector2, strength: float) -> void:
	is_taking_knockback = true
	velocity = direction.normalized() * strength
	
	# ✨ NUEVO: Activar trail durante knockback
	if knockback_trail and hit_effects.enable_knockback_trail:
		knockback_trail.start_trail(
			hit_effects.trail_count,
			hit_effects.trail_opacity,
			combat_stats.knockback_recovery
		)
	
	# Recuperarse tras el knockback
	await get_tree().create_timer(combat_stats.knockback_recovery).timeout
	if is_instance_valid(self):
		is_taking_knockback = false
		
		# ✨ NUEVO: Detener trail
		if knockback_trail:
			knockback_trail.stop_trail()

## Sistema de muerte (DEBE ser implementado por subclases)
func die() -> void:
	print("💀💀💀 die() called on: ", name)
	print("   Call stack:")
	print_stack()  # ← ESTO MOSTRARÁ DESDE DÓNDE SE LLAMÓ
	
	#  CRÍTICO: NO morir si está derribado
	if downed_system and downed_system.is_character_downed(self):
		print("⚠️ ", name, " - die() called but character is downed, IGNORING")
		return
	
	if is_dead:
		print("   Already dead, ignoring")
		return
	
	is_dead = true
	mov_direction = Vector2.ZERO
	velocity = Vector2.ZERO
	
	# ✨ Limpiar trail al morir
	if knockback_trail:
		knockback_trail.clear_trail()
	
	# Emitir señal
	death.emit()
	
	# Permitir personalización
	_on_death()

## Método virtual ABSTRACTO - DEBE ser implementado
func _on_death() -> void:
	push_error(name, ": _on_death() must be implemented in subclass!")

## Obtener tipo de personaje (para UI/comunicación)
func get_character_type() -> String:
	return "unknown"

## Getters útiles
func get_hp_percent() -> float:
	return float(current_hp) / float(combat_stats.max_hp)

func is_alive() -> bool:
	return not is_dead

func get_max_hp() -> int:
	return combat_stats.max_hp
func is_downed() -> bool:
	return downed_system and downed_system.is_character_downed(self)
