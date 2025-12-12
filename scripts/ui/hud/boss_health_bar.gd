extends Control
class_name BossHealthBar

## Barra de vida grande para bosses
## Se muestra fija en la parte superior de la pantalla

# Referencias UI
@onready var boss_name_label: Label = $MarginContainer/BackgroundPanel/VBoxContainer/BossNameLabel
@onready var health_bar_front: ProgressBar = $MarginContainer/BackgroundPanel/VBoxContainer/HealthBarsContainer/HealthBarFront
@onready var health_bar_back: ProgressBar = $MarginContainer/BackgroundPanel/VBoxContainer/HealthBarsContainer/HealthBarBack
@onready var hp_label: Label = $MarginContainer/BackgroundPanel/VBoxContainer/HPLabel
@onready var background_panel: Panel = $MarginContainer/BackgroundPanel

# Configuración de efecto de daño
@export var damage_delay: float = 0.8
@export var damage_drain_speed: float = 50.0

# Variables internas
var target_boss: Character = null
var current_displayed_hp: float = 0.0
var damage_timer: float = 0.0
var is_draining: bool = false

func _ready() -> void:
	# Configurar barras
	health_bar_front.show_percentage = false
	health_bar_back.show_percentage = false
	
	# Configurar z_index para que la frontal esté adelante
	health_bar_back.z_index = 0
	health_bar_front.z_index = 1
	
	# Colores específicos de boss
	health_bar_front.modulate = Color(0.9, 0.2, 0.2)  # Rojo intenso
	health_bar_back.modulate = Color(1.0, 0.9, 0.0)   # Amarillo
	
	# 🆕 POSICIONAR EN LA PARTE INFERIOR DE LA PANTALLA
	anchor_left = 0.0
	anchor_right = 1.0
	anchor_top = 1.0       # Anclar a la parte inferior
	anchor_bottom = 1.0
	offset_left = 250.0     # Margen izquierdo de 50px
	offset_right = -250.0   # Margen derecho de 50px
	offset_top = -120.0    # 120px arriba desde el fondo
	offset_bottom = 0.0    # En el fondo
	
	# Ocultar hasta que se inicialice
	visible = false
	
	print("BossHealthBar ready and waiting for initialization")

## Inicializar barra con un boss
func initialize(boss: Character, boss_name: String = "") -> void:
	print("BossHealthBar.initialize() called")
	target_boss = boss
	
	if not target_boss or not target_boss.combat_stats:
		push_error("BossHealthBar: Invalid boss or missing combat_stats")
		queue_free()
		return
	
	print("  Boss is valid, setting up health bar...")
	
	# Configurar valores máximos
	health_bar_front.max_value = target_boss.combat_stats.max_hp
	health_bar_back.max_value = target_boss.combat_stats.max_hp
	
	# Inicializar valores actuales
	health_bar_front.value = target_boss.current_hp
	health_bar_back.value = target_boss.current_hp
	current_displayed_hp = target_boss.current_hp
	
	print("  HP values set: ", target_boss.current_hp, "/", target_boss.combat_stats.max_hp)
	
	# Configurar nombre
	if boss_name.is_empty():
		boss_name_label.text = target_boss.name.to_upper()
	else:
		boss_name_label.text = boss_name.to_upper()
	
	print("  Boss name set: ", boss_name_label.text)
	
	# Actualizar labels
	update_labels()
	
	# Conectar señales
	if target_boss.has_signal("health_changed"):
		target_boss.health_changed.connect(_on_health_changed)
		print("  health_changed signal connected")
	
	if target_boss.has_signal("death"):
		target_boss.death.connect(_on_boss_death)
		print("  death signal connected")
	
	# Animación de entrada
	print("  Playing intro animation...")
	_play_intro_animation()
	
	print("BossHealthBar initialized successfully!")

func _play_intro_animation() -> void:
	# Aparecer desde arriba
	modulate.a = 0.0
	position.y = 100
	scale = Vector2(1.0, 0.5)
	visible = true
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.8)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.8).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "position:y", 0, 0.8)
	
	# Efecto de pulso en el nombre
	await tween.finished
	_start_name_pulse()

func _start_name_pulse() -> void:
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(boss_name_label, "scale", Vector2(1.1, 1.1), 0.6)
	tween.tween_property(boss_name_label, "scale", Vector2(1.0, 1.0), 0.6)

func _process(delta: float) -> void:
	if not target_boss or not is_instance_valid(target_boss):
		_play_outro_animation()
		return
	
	# Actualizar barras de vida
	_update_health_bars(delta)

func _update_health_bars(delta: float) -> void:
	var target_hp = target_boss.current_hp
	
	# Si la vida cambió
	if health_bar_front.value != target_hp:
		# Actualizar barra frontal instantáneamente
		health_bar_front.value = target_hp
		
		# Si recibió daño (la vida bajó)
		if target_hp < current_displayed_hp:
			damage_timer = damage_delay
			is_draining = false
			_flash_damage()
		
		# Si se curó (la vida subió)
		if target_hp > current_displayed_hp:
			health_bar_back.value = target_hp
			current_displayed_hp = target_hp
		
		update_labels()
	
	# Sistema de drenado de la barra trasera (amarilla)
	if health_bar_back.value > health_bar_front.value:
		# Contar el delay
		if damage_timer > 0:
			damage_timer -= delta
		else:
			is_draining = true
		
		# Drenar la barra trasera gradualmente
		if is_draining:
			health_bar_back.value = move_toward(
				health_bar_back.value,
				health_bar_front.value,
				damage_drain_speed * delta
			)
			current_displayed_hp = health_bar_back.value

func update_labels() -> void:
	if not target_boss:
		return
	
	hp_label.text = "%d / %d" % [
		target_boss.current_hp,
		target_boss.combat_stats.max_hp
	]
	
	# Advertencia cuando HP es bajo
	var hp_percent = float(target_boss.current_hp) / float(target_boss.combat_stats.max_hp)
	
	if hp_percent <= 0.25:
		hp_label.modulate = Color.RED
	elif hp_percent <= 0.5:
		hp_label.modulate = Color.YELLOW
	else:
		hp_label.modulate = Color.WHITE

func _flash_damage() -> void:
	# Flash rojo al recibir daño
	var original_color = background_panel.modulate
	background_panel.modulate = Color(1, 0.3, 0.3, 0.9)
	
	var tween = create_tween()
	tween.tween_property(background_panel, "modulate", original_color, 0.2)

func _on_health_changed(_new_hp: int, _max_hp: int) -> void:
	# La actualización se hace en _process
	pass

func _on_boss_death() -> void:
	print("Boss defeated! Playing outro animation...")
	_play_outro_animation()

func _play_outro_animation() -> void:
	# Efecto de victoria
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Fade out
	tween.tween_property(self, "modulate:a", 0.0, 1.0)
	
	# Mover hacia arriba
	tween.tween_property(self, "position:y", 100, 1.0)
	
	await tween.finished
	queue_free()

## Forzar actualización manual
func force_update() -> void:
	if target_boss:
		health_bar_front.value = target_boss.current_hp
		health_bar_back.value = target_boss.current_hp
		current_displayed_hp = target_boss.current_hp
		update_labels()

## Actualizar nombre del boss dinámicamente
func set_boss_name(new_name: String) -> void:
	if boss_name_label:
		boss_name_label.text = new_name.to_upper()
