extends Control
class_name HealthBar

## Barra de vida con efecto de daño diferido
## Muestra dos barras: roja (vida actual) y amarilla (daño diferido)

# Referencias a las barras
@onready var health_bar_front: ProgressBar = $HealthBarFront  # Barra roja (vida actual)
@onready var health_bar_back: ProgressBar = $HealthBarBack    # Barra amarilla (daño diferido)
@onready var health_label: Label = $HealthLabel

# Variables de configuración
## Tiempo de espera antes de que la barra amarilla empiece a drenar (en segundos)
@export var damage_delay: float = 0.5

## Velocidad a la que la barra amarilla se drena hacia el valor actual (HP/segundo)
@export var damage_drain_speed: float = 20.0

# Variables internas
var target_character: Character = null
var current_displayed_hp: float = 0.0
var damage_timer: float = 0.0
var is_draining: bool = false

func _ready() -> void:
	# Configurar las barras
	health_bar_front.show_percentage = false
	health_bar_back.show_percentage = false
	
	# La barra trasera (amarilla) debe estar detrás visualmente
	health_bar_back.z_index = -1

func initialize(character: Character) -> void:
	target_character = character
	
	if target_character:
		#  CORRECCIÓN: Acceder a max_hp a través de combat_stats
		health_bar_front.max_value = target_character.combat_stats.max_hp
		health_bar_back.max_value = target_character.combat_stats.max_hp
		
		# Inicializar valores actuales
		health_bar_front.value = target_character.current_hp
		health_bar_back.value = target_character.current_hp
		current_displayed_hp = target_character.current_hp
		
		# Actualizar label
		update_label()

func _process(delta: float) -> void:
	if not target_character:
		return
	
	# Actualizar la barra frontal (roja) instantáneamente
	var target_hp = target_character.current_hp
	
	# Si la vida ha cambiado
	if health_bar_front.value != target_hp:
		# Actualizar barra frontal instantáneamente
		health_bar_front.value = target_hp
		
		# Si recibió daño (la vida bajó)
		if target_hp < current_displayed_hp:
			# Reiniciar el timer de daño
			damage_timer = damage_delay
			is_draining = false
		
		# Si se curó (la vida subió)
		if target_hp > current_displayed_hp:
			# Actualizar ambas barras instantáneamente al curar
			health_bar_back.value = target_hp
			current_displayed_hp = target_hp
		
		# Actualizar label
		update_label()
	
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

func update_label() -> void:
	if target_character and health_label:
		#  CORRECCIÓN: Acceder a max_hp a través de combat_stats
		health_label.text = "%d / %d" % [target_character.current_hp, target_character.combat_stats.max_hp]

# Método para actualizar manualmente (útil para debugging)
func force_update() -> void:
	if target_character:
		health_bar_front.value = target_character.current_hp
		health_bar_back.value = target_character.current_hp
		current_displayed_hp = target_character.current_hp
		update_label()
