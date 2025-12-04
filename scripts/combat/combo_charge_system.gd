extends Node
class_name ComboChargeSystem

## 🎯 SISTEMA DE CARGA/COMBO
## Sistema base para acumular "cargas" y activar habilidades especiales
## ✅ CORREGIDO: Audio espacial con prioridad local

# ==================== 📊 CONFIGURACIÓN ====================

@export_group("Charge Settings")
## Cantidad de hits/acciones necesarias para cargar
@export var charges_required: int = 3

## Si está marcado, el contador NO se resetea al usar la habilidad especial
@export var accumulate_charges: bool = false

## Nombre de la habilidad (para debugging)
@export var ability_name: String = "Special Attack"

# ==================== 🎨 EFECTOS VISUALES ====================

@export_group("Visual Feedback")
## Mostrar partículas al ganar una carga
@export var show_charge_particles: bool = true

## Color de las partículas de carga
@export var charge_particle_color: Color = Color(1.0, 0.8, 0.2)

## Reproducir sonido al ganar carga
@export var play_charge_sound: bool = true

## Sonido al completar todas las cargas
@export var play_ready_sound: bool = true

# ==================== 📡 SEÑALES ====================

signal charge_gained(current_charges: int, max_charges: int)
signal charge_ready()
signal charge_used()
signal charge_reset()

# ==================== 📢 ESTADO ====================

var current_charges: int = 0
var is_ready: bool = false
var owner_character: Character = null

# ==================== ⚙️ SETUP ====================

func _ready() -> void:
	name = "ComboChargeSystem"

func initialize(character: Character) -> void:
	owner_character = character
	current_charges = 0
	is_ready = false
	

# ==================== 🎯 API PRINCIPAL ====================

## ✅ CORREGIDO: Audio espacial con prioridad local
## Agregar una carga (llamar cuando el jugador acierta un hit)
func add_charge() -> void:
	if current_charges >= charges_required:
		if not accumulate_charges:
			return # Ya está lleno y no acumula
	
	current_charges += 1
	
	# 🎯 Efectos visuales
	if show_charge_particles:
		_spawn_charge_particle()
	
	# 🎯 CORREGIDO: Sonido espacial con prioridad local
	if play_charge_sound and owner_character:
		var is_local = false
		
		# ✅ CORREGIDO: Usar "in" en lugar de has()
		if "is_local_player" in owner_character:
			is_local = owner_character.is_local_player
		
		# 🎯 Si es local: sonido normal (sin atenuación)
		# 🎯 Si es remoto: sonido espacial (con atenuación)
		if is_local:
			AudioManager.play_sfx("ui/charge_gain", -5.0)
		else:
			AudioManager.play_sfx_at_position(
				"ui/charge_gain",
				owner_character.global_position,
				-5.0,
				"ally_attack",  # Usa distancia de ataques aliados (500px)
				350.0  # Distancia custom más corta para charges
			)
	
	# Emitir señal
	charge_gained.emit(current_charges, charges_required)
	
	# Verificar si está listo
	if current_charges >= charges_required and not is_ready:
		_on_charge_ready()
	
	
## Usar la habilidad especial (llamar cuando se activa el poder)
func use_charge() -> bool:
	if current_charges < charges_required:
		return false
	
	# 🎯 CORREGIDO: No reproducir sonido aquí (se hace en el script específico)
	# El sonido de activación se reproduce en cada clase (knight.gd, archer.gd)
	charge_used.emit()
	
	# Resetear o mantener cargas
	if accumulate_charges:
		current_charges -= charges_required
	else:
		current_charges = 0
	
	is_ready = (current_charges >= charges_required)
	
	return true

## Resetear cargas manualmente
func reset_charges() -> void:
	current_charges = 0
	is_ready = false
	charge_reset.emit()

## Verificar si está listo para usar
func can_use() -> bool:
	return current_charges >= charges_required

## Obtener progreso (0.0 a 1.0)
func get_progress() -> float:
	return float(current_charges) / float(charges_required)

## Obtener cargas actuales
func get_current_charges() -> int:
	return current_charges

## Obtener cargas requeridas
func get_max_charges() -> int:
	return charges_required

# ==================== 🎬 CALLBACKS ====================

func _on_charge_ready() -> void:
	is_ready = true
	
	# 🎯 CORREGIDO: Sonido espacial con prioridad local
	if play_ready_sound and owner_character:
		var is_local = false
		
		# ✅ CORREGIDO: Usar "in" en lugar de has()
		if "is_local_player" in owner_character:
			is_local = owner_character.is_local_player
		
		# 🎯 Si es local: sonido fuerte (sin atenuación)
		# 🎯 Si es remoto: sonido espacial atenuado
		if is_local:
			AudioManager.play_sfx("ui/charge_ready", 3.0)
		else:
			AudioManager.play_sfx_at_position(
				"ui/charge_ready",
				owner_character.global_position,
				3.0,
				"ally_attack",
				400.0  # Distancia ligeramente mayor para "ready"
			)
	
	# Efecto visual en el personaje
	if owner_character:
		_create_ready_effect()
	
	charge_ready.emit()
	
# ==================== 🎨 EFECTOS VISUALES ====================

func _spawn_charge_particle() -> void:
	if not owner_character or not is_instance_valid(owner_character):
		return
	
	# Crear partícula flotante
	var particle = Node2D.new()
	particle.global_position = owner_character.global_position + Vector2(randf_range(-20, 20), -40)
	get_tree().root.add_child(particle)
	
	# Círculo brillante
	var circle = _create_circle_polygon(8.0, charge_particle_color, 16)
	particle.add_child(circle)
	
	# Animar hacia arriba con fade
	var tween = particle.create_tween()
	tween.set_parallel(true)
	tween.tween_property(particle, "position:y", particle.position.y - 30, 0.8).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tween.tween_property(circle, "scale", Vector2(1.5, 1.5), 0.8).set_ease(Tween.EASE_OUT)
	
	await tween.finished
	particle.queue_free()

func _create_ready_effect() -> void:
	if not owner_character or not is_instance_valid(owner_character):
		return
	
	# Anillo expansivo dorado
	var ring = Node2D.new()
	ring.global_position = owner_character.global_position
	get_tree().root.add_child(ring)
	
	var circle = _create_circle_polygon(20.0, Color(1.0, 0.8, 0.0, 0.8), 32)
	ring.add_child(circle)
	
	var tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(circle, "scale", Vector2(3, 3), 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "modulate:a", 0.0, 0.6)
	
	await tween.finished
	ring.queue_free()

func _create_circle_polygon(radius: float, color: Color, segments: int) -> Polygon2D:
	var circle = Polygon2D.new()
	var points = PackedVector2Array()
	
	for i in segments:
		var angle = (i / float(segments)) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	circle.polygon = points
	circle.color = color
	return circle

# ==================== 💾 PERSISTENCIA ====================

func save_state() -> Dictionary:
	return {
		"current_charges": current_charges,
		"is_ready": is_ready
	}

func load_state(state: Dictionary) -> void:
	current_charges = state.get("current_charges", 0)
	is_ready = state.get("is_ready", false)
