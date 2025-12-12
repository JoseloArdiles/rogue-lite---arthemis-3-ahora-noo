extends Node
class_name BuffSystem

## 💊 SISTEMA DE BUFFS
## Gestiona buffs temporales aplicados a personajes

# ==================== 📊 TIPOS DE BUFF ====================

enum BuffType {
	ATTACK_SPEED,      # Reduce cooldown de ataques
	ATTACK_RANGE,      # Aumenta rango de ataque
	MOVEMENT_SPEED,    # Aumenta velocidad de movimiento
	DAMAGE,            # Aumenta daño
	DEFENSE,           # Reduce daño recibido
	HEAL_POWER         # Aumenta cantidad de curación
}

# ==================== 🎯 CLASE BUFF ====================

class Buff:
	var buff_type: BuffType
	var value: float          # Multiplicador o valor (ej: 3.0 para 300%, 0.33 para -66%)
	var duration: float       # Duración en segundos
	var remaining_time: float # Tiempo restante
	var source: Character     # Quien aplicó el buff
	var visual_effect: Node2D # Efecto visual asociado
	var stack_mode: int       # 0 = replace, 1 = stack duration, 2 = stack power
	
	func _init(type: BuffType, val: float, dur: float, src: Character = null, stack: int = 0):
		buff_type = type
		value = val
		duration = dur
		remaining_time = dur
		source = src
		stack_mode = stack
	
	func update(delta: float) -> bool:
		remaining_time -= delta
		return remaining_time <= 0  # Retorna true si expiró
	
	func get_progress() -> float:
		return remaining_time / duration

# ==================== 📡 SEÑALES ====================

signal buff_applied(target: Character, buff: Buff)
signal buff_removed(target: Character, buff: Buff)
signal buff_expired(target: Character, buff: Buff)

# ==================== 💾 ESTADO ====================

var active_buffs: Dictionary = {}  # {Character: Array[Buff]}

# ==================== ⚙️ SETUP ====================

func _ready() -> void:
	set_process(true)
	print("BuffSystem initialized")

func _process(delta: float) -> void:
	_update_all_buffs(delta)

# ==================== 🎯 API PRINCIPAL ====================

## Aplicar buff a un personaje
func apply_buff(
	target: Character,
	buff_type: BuffType,
	value: float,
	duration: float,
	source: Character = null,
	stack_mode: int = 0  # 0=replace, 1=stack duration, 2=stack power
) -> Buff:
	
	if not is_instance_valid(target):
		push_error("BuffSystem: Invalid target character")
		return null
	
	# Crear buff
	var buff = Buff.new(buff_type, value, duration, source, stack_mode)
	
	# Inicializar array si no existe
	if not active_buffs.has(target):
		active_buffs[target] = []
	
	# Verificar si ya existe un buff del mismo tipo
	var existing_buff = _find_buff(target, buff_type)
	
	if existing_buff:
		match stack_mode:
			0:  # Replace
				remove_buff(target, existing_buff)
				active_buffs[target].append(buff)
			1:  # Stack Duration
				existing_buff.remaining_time += duration
				existing_buff.duration = existing_buff.remaining_time
				buff = existing_buff  # Retornar el existente
			2:  # Stack Power
				existing_buff.value += value
				existing_buff.remaining_time = max(existing_buff.remaining_time, duration)
				buff = existing_buff
	else:
		active_buffs[target].append(buff)
	
	# Aplicar efecto inmediato
	_apply_buff_effect(target, buff)
	
	# Crear efecto visual
	_create_buff_visual(target, buff)
	
	# Emitir señal
	buff_applied.emit(target, buff)
	
	print("Buff applied to ", target.name, ": ", _get_buff_type_name(buff_type), " (", value, "x for ", duration, "s)")
	
	return buff

## Remover buff específico
func remove_buff(target: Character, buff: Buff) -> void:
	if not active_buffs.has(target):
		return
	
	var buffs = active_buffs[target]
	if buff in buffs:
		buffs.erase(buff)
		_remove_buff_effect(target, buff)
		_remove_buff_visual(buff)
		buff_removed.emit(target, buff)
		
		print("Buff removed from ", target.name, ": ", _get_buff_type_name(buff.buff_type))

## Remover todos los buffs de un personaje
func remove_all_buffs(target: Character) -> void:
	if not active_buffs.has(target):
		return
	
	var buffs = active_buffs[target].duplicate()
	for buff in buffs:
		remove_buff(target, buff)

## Obtener buffs activos de un personaje
func get_active_buffs(target: Character) -> Array:
	if not active_buffs.has(target):
		return []
	return active_buffs[target].duplicate()

## Verificar si tiene un buff específico
func has_buff(target: Character, buff_type: BuffType) -> bool:
	return _find_buff(target, buff_type) != null

## Obtener valor de un buff
func get_buff_value(target: Character, buff_type: BuffType) -> float:
	var buff = _find_buff(target, buff_type)
	return buff.value if buff else 1.0

# ==================== 🔄 UPDATE ====================

func _update_all_buffs(delta: float) -> void:
	var expired_buffs: Array = []
	
	for target in active_buffs.keys():
		if not is_instance_valid(target):
			expired_buffs.append([target, null])
			continue
		
		for buff in active_buffs[target]:
			if buff.update(delta):
				expired_buffs.append([target, buff])
	
	# Remover buffs expirados
	for entry in expired_buffs:
		var target = entry[0]
		var buff = entry[1]
		
		if buff:
			buff_expired.emit(target, buff)
			remove_buff(target, buff)
		else:
			active_buffs.erase(target)

# ==================== 🎨 EFECTOS ====================

func _apply_buff_effect(target: Character, buff: Buff) -> void:
	if not target.combat_stats:
		return
	
	match buff.buff_type:
		BuffType.ATTACK_SPEED:
			# Reducir cooldown (valor 0.33 = -66% cooldown)
			target.combat_stats.attack_cooldown *= buff.value
		
		BuffType.ATTACK_RANGE:
			# Aumentar rango
			target.combat_stats.attack_range *= buff.value
		
		BuffType.MOVEMENT_SPEED:
			target.combat_stats.move_speed = int(target.combat_stats.move_speed * buff.value)
		
		BuffType.DAMAGE:
			target.combat_stats.base_damage = int(target.combat_stats.base_damage * buff.value)
		
		BuffType.DEFENSE:
			pass  # Implementar reducción de daño en take_damage
		
		BuffType.HEAL_POWER:
			pass  # Implementar en función de curación

func _remove_buff_effect(target: Character, buff: Buff) -> void:
	if not is_instance_valid(target) or not target.combat_stats:
		return
	
	match buff.buff_type:
		BuffType.ATTACK_SPEED:
			target.combat_stats.attack_cooldown /= buff.value
		
		BuffType.ATTACK_RANGE:
			target.combat_stats.attack_range /= buff.value
		
		BuffType.MOVEMENT_SPEED:
			target.combat_stats.move_speed = int(target.combat_stats.move_speed / buff.value)
		
		BuffType.DAMAGE:
			target.combat_stats.base_damage = int(target.combat_stats.base_damage / buff.value)

# ==================== 🎨 VISUALES ====================

func _create_buff_visual(target: Character, buff: Buff) -> void:
	var visual = Node2D.new()
	visual.name = "BuffVisual"
	target.add_child(visual)
	
	var color = _get_buff_color(buff.buff_type)
	
	# Crear anillo pulsante
	var ring_sprite = _create_ring_sprite(30.0, color)
	visual.add_child(ring_sprite)
	
	# Animación de pulso
	var tween = visual.create_tween()
	tween.set_loops()
	tween.tween_property(ring_sprite, "scale", Vector2(1.2, 1.2), 0.5)
	tween.tween_property(ring_sprite, "scale", Vector2(1.0, 1.0), 0.5)
	
	buff.visual_effect = visual

func _remove_buff_visual(buff: Buff) -> void:
	if buff.visual_effect and is_instance_valid(buff.visual_effect):
		var tween = buff.visual_effect.create_tween()
		tween.tween_property(buff.visual_effect, "modulate:a", 0.0, 0.3)
		await tween.finished
		buff.visual_effect.queue_free()

func _create_ring_sprite(radius: float, color: Color) -> Polygon2D:
	var ring = Polygon2D.new()
	var points = PackedVector2Array()
	var segments = 32
	
	for i in segments:
		var angle = (i / float(segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	ring.polygon = points
	ring.color = Color(color, 0.4)
	return ring

func _get_buff_color(buff_type: BuffType) -> Color:
	match buff_type:
		BuffType.ATTACK_SPEED:
			return Color(1.0, 0.3, 0.3)  # Rojo
		BuffType.ATTACK_RANGE:
			return Color(0.3, 0.3, 1.0)  # Azul
		BuffType.MOVEMENT_SPEED:
			return Color(0.3, 1.0, 0.3)  # Verde
		BuffType.DAMAGE:
			return Color(1.0, 0.5, 0.0)  # Naranja
		BuffType.DEFENSE:
			return Color(0.5, 0.5, 1.0)  # Azul claro
		BuffType.HEAL_POWER:
			return Color(0.3, 1.0, 0.8)  # Verde agua
	
	return Color.WHITE

# ==================== 🔍 HELPERS ====================

func _find_buff(target: Character, buff_type: BuffType) -> Buff:
	if not active_buffs.has(target):
		return null
	
	for buff in active_buffs[target]:
		if buff.buff_type == buff_type:
			return buff
	
	return null

func _get_buff_type_name(buff_type: BuffType) -> String:
	match buff_type:
		BuffType.ATTACK_SPEED: return "Attack Speed"
		BuffType.ATTACK_RANGE: return "Attack Range"
		BuffType.MOVEMENT_SPEED: return "Movement Speed"
		BuffType.DAMAGE: return "Damage"
		BuffType.DEFENSE: return "Defense"
		BuffType.HEAL_POWER: return "Heal Power"
	return "Unknown"
