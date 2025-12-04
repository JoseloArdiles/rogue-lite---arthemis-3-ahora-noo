extends Control
class_name ChargeIndicatorBase

## 📊 INDICADOR DE CARGA BASE
## Clase base para todos los tipos de indicadores

# ==================== ⚙️ CONFIGURACIÓN ====================

@export_group("Position")
enum AnchorPosition {
	OVERHEAD,          # Sobre la cabeza del personaje
	TOP_LEFT,
	TOP_CENTER,
	TOP_RIGHT,
	BOTTOM_LEFT,
	BOTTOM_CENTER,
	BOTTOM_RIGHT,
	CUSTOM
}

@export var anchor: AnchorPosition = AnchorPosition.OVERHEAD
@export var offset: Vector2 = Vector2(0, -60)
@export var custom_position: Vector2 = Vector2(100, 100)

@export_group("Behavior")
@export var hide_when_empty: bool = false
@export var hide_when_full: bool = false
@export var pulse_when_ready: bool = true

# ==================== 📡 REFERENCIAS ====================

var target_character: Character = null
var charge_system: ComboChargeSystem = null
var camera: Camera2D = null

# ==================== 📊 ESTADO ====================

var current_charges: int = 0
var max_charges: int = 3
var is_ready: bool = false

# ==================== ⚙️ SETUP ====================

func _ready() -> void:
	camera = get_viewport().get_camera_2d()

func initialize(character: Character, combo_system: ComboChargeSystem) -> void:
	target_character = character
	charge_system = combo_system
	max_charges = combo_system.charges_required
	
	# Conectar señales
	if charge_system:
		charge_system.charge_gained.connect(_on_charge_gained)
		charge_system.charge_ready.connect(_on_charge_ready)
		charge_system.charge_used.connect(_on_charge_used)
		charge_system.charge_reset.connect(_on_charge_reset)
	
	_update_visibility()
	_update_visual()

# ==================== 🔄 UPDATE ====================

func _process(_delta: float) -> void:
	if not target_character or not is_instance_valid(target_character):
		queue_free()
		return
	
	_update_position()

func _update_position() -> void:
	if anchor == AnchorPosition.OVERHEAD:
		_update_overhead_position()
	else:
		_update_hud_position()

func _update_overhead_position() -> void:
	if not camera:
		camera = get_viewport().get_camera_2d()
		if not camera:
			return
	
	var char_screen_pos = target_character.global_position - camera.global_position
	var viewport_size = get_viewport_rect().size
	var screen_center = viewport_size / 2
	
	global_position = screen_center + char_screen_pos + offset

func _update_hud_position() -> void:
	var viewport_size = get_viewport_rect().size
	
	match anchor:
		AnchorPosition.TOP_LEFT:
			global_position = Vector2(0, 0) + offset
		AnchorPosition.TOP_CENTER:
			global_position = Vector2(viewport_size.x / 2, 0) + offset
		AnchorPosition.TOP_RIGHT:
			global_position = Vector2(viewport_size.x, 0) + offset
		AnchorPosition.BOTTOM_LEFT:
			global_position = Vector2(0, viewport_size.y) + offset
		AnchorPosition.BOTTOM_CENTER:
			global_position = Vector2(viewport_size.x / 2, viewport_size.y) + offset
		AnchorPosition.BOTTOM_RIGHT:
			global_position = Vector2(viewport_size.x, viewport_size.y) + offset
		AnchorPosition.CUSTOM:
			global_position = custom_position

# ==================== 📡 CALLBACKS ====================

func _on_charge_gained(charges: int, _max: int) -> void:
	current_charges = charges
	is_ready = (charges >= max_charges)
	_update_visual()
	_update_visibility()
	_play_charge_animation()

func _on_charge_ready() -> void:
	is_ready = true
	_update_visual()
	_play_ready_animation()

func _on_charge_used() -> void:
	current_charges = charge_system.get_current_charges() if charge_system else 0
	is_ready = false
	_update_visual()
	_update_visibility()

func _on_charge_reset() -> void:
	current_charges = 0
	is_ready = false
	_update_visual()
	_update_visibility()

# ==================== 🎨 VIRTUAL METHODS ====================

func _update_visual() -> void:
	push_error("ChargeIndicatorBase._update_visual() must be implemented in subclass!")

func _play_charge_animation() -> void:
	# Override en subclase para animación personalizada
	pass

func _play_ready_animation() -> void:
	if pulse_when_ready:
		var tween = create_tween()
		tween.set_loops(3)
		tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.15)
		tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15)

# ==================== 🎭 VISIBILITY ====================

func _update_visibility() -> void:
	var should_show = true
	
	if hide_when_empty and current_charges == 0:
		should_show = false
	
	if hide_when_full and is_ready:
		should_show = false
	
	visible = should_show
