extends Resource
class_name BossTelegraphConfig

## 🎯 CONFIGURACIÓN DE TELEGRAFÍA PARA BOSS
## Resource configurable para todos los efectos visuales de advertencia

# ==================== 🎨 COLORES ====================

@export_group("Colors")
## Color del telegraph general (amarillo por defecto)
@export var telegraph_color: Color = Color(1.0, 0.9, 0.0, 0.4)

## Color del telegraph de peligro alto (rojo)
@export var danger_color: Color = Color(1.0, 0.2, 0.2, 0.5)

## Color del borde del telegraph
@export var border_color: Color = Color(1.0, 0.9, 0.0, 0.8)

## Color de la sombra de impacto
@export var impact_shadow_color: Color = Color(1.0, 0.0, 0.0, 0.5)

# ==================== ⏱️ TIMING ====================

@export_group("Timing")
## Duración del telegraph antes del ataque (segundos)
@export var telegraph_duration: float = 0.8

## Duración de la animación de pulso
@export var pulse_duration: float = 0.3

## Velocidad de parpadeo (veces por segundo)
@export var blink_speed: float = 4.0

# ==================== 📐 VISUAL ====================

@export_group("Visual Style")
## Ancho del borde del círculo
@export var border_width: float = 3.0

## Número de segmentos del círculo (más = más suave)
@export var circle_segments: int = 64

## Mostrar líneas de trayectoria para proyectiles
@export var show_projectile_lines: bool = true

## Longitud de las líneas de proyectil
@export var projectile_line_length: float = 900.0

## Ancho de la línea de proyectil
@export var projectile_line_width: float = 6.0

# ==================== 🔊 AUDIO ====================

@export_group("Audio")
## Reproducir sonido al mostrar telegraph
@export var play_telegraph_sound: bool = true

## Nombre del sonido de telegraph
@export var telegraph_sound: String = "enemies/boss/telegraph"

## Volumen del sonido (dB)
@export var telegraph_volume: float = 0.0

# ==================== ⚡ EFFECTS ====================

@export_group("Effects")
## Efecto de pulso (escala)
@export var enable_pulse: bool = true

## Magnitud del pulso (1.0 = sin pulso, 1.2 = 20% más grande)
@export var pulse_magnitude: float = 1.15

## Efecto de parpadeo (alpha)
@export var enable_blink: bool = true

## Alpha mínimo durante parpadeo
@export var blink_min_alpha: float = 0.3

## Mostrar partículas alrededor del telegraph
@export var enable_particles: bool = true

## Cantidad de partículas
@export var particle_count: int = 8

# ==================== 🎯 POR TIPO DE ATAQUE ====================

@export_group("Attack Specific")
## Duración del telegraph para Body Slam
@export var body_slam_telegraph_duration: float = 1.0

## Duración del telegraph para Document Storm
@export var document_storm_telegraph_duration: float = 0.6

## Duración del telegraph para Heavy Stapler
@export var heavy_stapler_telegraph_duration: float = 0.5

## Duración del telegraph para Total Collapse
@export var total_collapse_telegraph_duration: float = 1.5

# ==================== 🛠️ HELPERS ====================

## Obtener duración específica según tipo de ataque
func get_duration_for_attack(attack_name: String) -> float:
	match attack_name:
		"body_slam":
			return body_slam_telegraph_duration
		"document_storm":
			return document_storm_telegraph_duration
		"heavy_stapler":
			return heavy_stapler_telegraph_duration
		"total_collapse":
			return total_collapse_telegraph_duration
		_:
			return telegraph_duration

## Obtener color según peligrosidad (0.0 - 1.0)
func get_color_by_danger(danger_level: float) -> Color:
	return telegraph_color.lerp(danger_color, danger_level)
