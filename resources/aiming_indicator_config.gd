extends Resource
class_name AimingIndicatorConfig

## Configuración visual y de comportamiento para indicadores de apuntado
## Totalmente configurable desde el inspector

# ==================== 🎨 VISUALES - LÍNEA DE TRAYECTORIA ====================
@export_group("Trajectory Line", "trajectory_")

## Activar línea de trayectoria desde el personaje hasta el mouse
@export var trajectory_enabled: bool = true

## Tipo de línea de trayectoria
@export_enum("Solid:0", "Dashed:1", "Dotted:2", "Arrow:3") var trajectory_style: int = 0

## Color de la línea cuando está dentro de rango
@export var trajectory_color_in_range: Color = Color(0.3, 1.0, 0.8, 0.6)

## Color de la línea cuando está fuera de rango
@export var trajectory_color_out_range: Color = Color(1.0, 0.3, 0.3, 0.6)

## Grosor de la línea en píxeles
@export_range(1.0, 10.0) var trajectory_width: float = 3.0

## Longitud máxima visual de la línea (0 = sin límite)
@export_range(0, 1000) var trajectory_max_length: float = 0.0

## Espaciado entre guiones (solo para Dashed/Dotted)
@export_range(5, 50) var trajectory_dash_spacing: float = 15.0

## Longitud de cada guion (solo para Dashed)
@export_range(5, 30) var trajectory_dash_length: float = 10.0

## Tamaño de la punta de flecha (solo para Arrow)
@export_range(5, 30) var trajectory_arrow_size: float = 15.0

# ==================== 🎯 VISUALES - ZONA DE IMPACTO ====================
@export_group("Impact Zone", "impact_")

## Activar círculo de zona de impacto
@export var impact_enabled: bool = true

## Color del círculo de impacto
@export var impact_color: Color = Color(0.3, 1.0, 0.8, 0.3)

## Color del borde del círculo
@export var impact_border_color: Color = Color(0.3, 1.0, 0.8, 0.8)

## Grosor del borde del círculo
@export_range(1.0, 10.0) var impact_border_width: float = 2.0

## Estilo de relleno del círculo
@export_enum("Solid:0", "Transparent:1", "Pulsing:2") var impact_fill_style: int = 0

## Velocidad de pulsación (solo para Pulsing)
@export_range(1.0, 10.0) var impact_pulse_speed: float = 3.0

## Intensidad de pulsación (min/max alpha)
@export_range(0.1, 1.0) var impact_pulse_min_alpha: float = 0.2
@export_range(0.1, 1.0) var impact_pulse_max_alpha: float = 0.5

# ==================== 📏 VISUALES - INDICADOR DE RANGO ====================
@export_group("Range Indicator", "range_")

## Mostrar indicador de rango máximo
@export var range_enabled: bool = true

## Estilo del indicador de rango
@export_enum("Circle:0", "Distance_Text:1", "Both:2", "None:3") var range_style: int = 0

## Color del círculo de rango máximo
@export var range_circle_color: Color = Color(1.0, 1.0, 1.0, 0.2)

## Grosor del borde del círculo de rango
@export_range(1.0, 5.0) var range_circle_width: float = 1.5

## Mostrar texto de distancia
@export var range_show_distance_text: bool = true

## Tamaño de fuente del texto de distancia
@export_range(12, 32) var range_text_font_size: int = 16

## Color del texto cuando está en rango
@export var range_text_color_in: Color = Color(0.3, 1.0, 0.8)

## Color del texto cuando está fuera de rango
@export var range_text_color_out: Color = Color(1.0, 0.3, 0.3)

# ==================== 👥 VISUALES - HIGHLIGHT DE ALIADOS ====================
@export_group("Ally Highlight", "ally_")

## Resaltar aliados dentro del radio de impacto
@export var ally_highlight_enabled: bool = true

## Color del highlight de aliados
@export var ally_highlight_color: Color = Color(0.3, 1.0, 0.3, 0.5)

## Grosor del borde del highlight
@export_range(1.0, 10.0) var ally_highlight_width: float = 3.0

## Mostrar nombre del aliado sobre el highlight
@export var ally_show_name: bool = false

## Tamaño de fuente del nombre
@export_range(10, 24) var ally_name_font_size: int = 14

# ==================== ⚙️ COMPORTAMIENTO ====================
@export_group("Behavior", "behavior_")

## Modo de visualización
@export_enum("Always:0", "Hold_Key:1", "Toggle_Key:2") var behavior_mode: int = 0

## Tecla de activación (para Hold_Key y Toggle_Key)
@export var behavior_activation_key: String = "aim_key"

## Actualizar solo cuando el mouse se mueve (optimización)
@export var behavior_update_only_on_mouse_move: bool = false

## Ocultar cuando no se puede disparar (cooldown activo)
@export var behavior_hide_on_cooldown: bool = false

## Mostrar solo para jugador local (no para IA)
@export var behavior_local_player_only: bool = true

# ==================== 🔧 TÉCNICO ====================
@export_group("Technical", "tech_")

## Z-index del indicador (para controlar orden de renderizado)
@export_range(-100, 100) var tech_z_index: int = 10

## Número de segmentos del círculo (más = más suave)
@export_range(16, 64) var tech_circle_segments: int = 32

## Usar antialiasing
@export var tech_antialiasing: bool = true

## Renderizar en CanvasLayer separado
@export var tech_use_separate_layer: bool = false

## Layer del canvas (si tech_use_separate_layer = true)
@export_range(0, 128) var tech_canvas_layer: int = 100

# ==================== 🎯 CÁLCULO ====================

## Calcular rango máximo basado en velocidad y lifetime del proyectil
func calculate_max_range(speed: float, lifetime: float) -> float:
	return speed * lifetime

## Verificar si una posición está dentro del rango
func is_in_range(distance: float, max_range: float) -> bool:
	return distance <= max_range

## Obtener color de trayectoria según distancia
func get_trajectory_color(distance: float, max_range: float) -> Color:
	if is_in_range(distance, max_range):
		return trajectory_color_in_range
	else:
		return trajectory_color_out_range

## Obtener color de texto de distancia según rango
func get_distance_text_color(distance: float, max_range: float) -> Color:
	if is_in_range(distance, max_range):
		return range_text_color_in
	else:
		return range_text_color_out

## Verificar si debe mostrar el indicador
func should_show(is_local_player: bool, is_on_cooldown: bool, key_pressed: bool) -> bool:
	# Solo para jugador local
	if behavior_local_player_only and not is_local_player:
		return false
	
	# Ocultar en cooldown
	if behavior_hide_on_cooldown and is_on_cooldown:
		return false
	
	# Verificar modo de activación
	match behavior_mode:
		0: # Always
			return true
		1: # Hold_Key
			return key_pressed
		2: # Toggle_Key
			return key_pressed
		_:
			return true
