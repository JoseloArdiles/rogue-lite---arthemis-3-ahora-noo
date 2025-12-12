extends Resource
class_name CooldownIndicatorConfig

## ⚙️ CONFIGURACIÓN DE INDICADORES DE COOLDOWN
## Resource configurable desde el inspector para personalizar todos los aspectos visuales

# ==================== 🎨 TIPO DE INDICADOR ====================
enum IndicatorType {
	RADIAL,      # Círculo que se llena como reloj
	BAR,         # Barra horizontal o vertical
	NUMBER,      # Contador numérico (3... 2... 1...)
	PULSE,       # Sprite que pulsa cuando está listo
	COMBINED     # Combina múltiples tipos
}

@export_group("Indicator Type")
## Tipo principal de indicador
@export var type: IndicatorType = IndicatorType.RADIAL

## Si está marcado, combina múltiples tipos (ej: radial + número)
@export var show_combined: bool = false

## Tipos adicionales cuando combined está activo
@export_flags("Radial", "Bar", "Number", "Pulse") var combined_types: int = 0

# ==================== 📍 POSICIONAMIENTO ====================
enum AnchorPosition {
	TOP_LEFT,
	TOP_CENTER,
	TOP_RIGHT,
	CENTER_LEFT,
	CENTER,
	CENTER_RIGHT,
	BOTTOM_LEFT,
	BOTTOM_CENTER,
	BOTTOM_RIGHT,
	CUSTOM
}

@export_group("Positioning")
## Posición del indicador en la pantalla
@export var anchor: AnchorPosition = AnchorPosition.BOTTOM_RIGHT

## Offset desde la posición de anclaje
@export var offset: Vector2 = Vector2(-100, -100)

## Posición personalizada (solo si anchor = CUSTOM)
@export var custom_position: Vector2 = Vector2(500, 300)

## Escala del indicador
@export_range(0.5, 3.0) var scale: float = 1.0

# ==================== ⭕ RADIAL SETTINGS ====================
@export_group("Radial Settings")
## Radio del círculo radial
@export_range(20, 200) var radial_radius: float = 50.0

## Grosor del anillo
@export_range(2, 50) var radial_thickness: float = 8.0

## Color cuando está en cooldown
@export var radial_cooldown_color: Color = Color(0.8, 0.2, 0.2, 0.7)

## Color cuando está listo
@export var radial_ready_color: Color = Color(0.2, 1.0, 0.2, 0.9)

## Dirección del llenado (sentido horario)
@export var radial_clockwise: bool = true

## Mostrar fondo del círculo
@export var radial_show_background: bool = true

## Color del fondo
@export var radial_background_color: Color = Color(0.2, 0.2, 0.2, 0.5)

# ==================== 📊 BAR SETTINGS ====================
@export_group("Bar Settings")
enum BarOrientation {
	HORIZONTAL,
	VERTICAL
}

## Orientación de la barra
@export var bar_orientation: BarOrientation = BarOrientation.HORIZONTAL

## Tamaño de la barra
@export var bar_size: Vector2 = Vector2(100, 12)

## Color de la barra en cooldown
@export var bar_cooldown_color: Color = Color(1.0, 0.3, 0.3)

## Color de la barra cuando está lista
@export var bar_ready_color: Color = Color(0.3, 1.0, 0.3)

## Color del fondo de la barra
@export var bar_background_color: Color = Color(0.2, 0.2, 0.2, 0.8)

## Mostrar borde
@export var bar_show_border: bool = true

## Color del borde
@export var bar_border_color: Color = Color(0, 0, 0, 1)

## Grosor del borde
@export_range(1, 5) var bar_border_width: int = 2

# ==================== 🔢 NUMBER SETTINGS ====================
@export_group("Number Settings")
## Tamaño de fuente
@export_range(12, 72) var number_font_size: int = 32

## Color del texto en cooldown
@export var number_cooldown_color: Color = Color(1, 0.3, 0.3)

## Color del texto cuando está listo
@export var number_ready_color: Color = Color(0.3, 1, 0.3)

## Texto cuando está listo (ej: "✓", "LISTO", etc)
@export var number_ready_text: String = "✓"

## Mostrar decimales (ej: 3.2s en lugar de 3s)
@export var number_show_decimals: bool = false

## Mostrar símbolo "s" (segundos)
@export var number_show_unit: bool = true

## Animar escalado cuando cambia el número
@export var number_animate_scale: bool = true

# ==================== 💫 PULSE SETTINGS ====================
@export_group("Pulse Settings")
## Ícono/sprite cuando en cooldown (path a texture)
@export var pulse_cooldown_icon: Texture2D

## Ícono/sprite cuando está listo
@export var pulse_ready_icon: Texture2D

## Tamaño del ícono
@export var pulse_icon_size: Vector2 = Vector2(64, 64)

## Velocidad del pulso cuando está listo
@export_range(0.5, 5.0) var pulse_speed: float = 2.0

## Intensidad del pulso (escala máxima)
@export_range(1.0, 2.0) var pulse_intensity: float = 1.3

## Aplicar glow cuando está listo
@export var pulse_glow_enabled: bool = true

## Color del glow
@export var pulse_glow_color: Color = Color(0.3, 1.0, 0.3)

# ==================== 🎯 COMPORTAMIENTO ====================
@export_group("Behavior")
## Ocultar indicador cuando la habilidad está lista
@export var hide_when_ready: bool = false

## Ocultar cuando el personaje está muerto
@export var hide_when_dead: bool = true

## Fade in/out al mostrar/ocultar
@export var use_fade_transition: bool = true

## Duración del fade
@export_range(0.1, 1.0) var fade_duration: float = 0.3

# ==================== 🎨 EFECTOS VISUALES ====================
@export_group("Visual Effects")
## Animación cuando el cooldown termina
@export var show_ready_animation: bool = true

## Tipo de animación al estar listo
enum ReadyAnimation {
	NONE,
	FLASH,      # Parpadeo rápido
	GROW,       # Crece y vuelve al tamaño normal
	PULSE,      # Pulso continuo
	SPIN        # Gira 360°
}

@export var ready_animation: ReadyAnimation = ReadyAnimation.FLASH

## Duración de la animación
@export_range(0.2, 2.0) var ready_animation_duration: float = 0.5

## Reproducir sonido cuando está listo
@export var play_ready_sound: bool = false

## Path al sonido
@export var ready_sound_path: String = ""

# ==================== 🏷️ ETIQUETAS ====================
@export_group("Labels")
## Mostrar nombre de la habilidad
@export var show_ability_name: bool = true

## Nombre personalizado (si está vacío, usa el nombre por defecto)
@export var custom_ability_name: String = ""

## Tamaño de fuente del nombre
@export_range(8, 24) var label_font_size: int = 12

## Color del texto
@export var label_color: Color = Color(1, 1, 1, 0.9)

## Posición del label relativa al indicador
enum LabelPosition {
	ABOVE,
	BELOW,
	LEFT,
	RIGHT,
	INSIDE
}

@export var label_position: LabelPosition = LabelPosition.BELOW

# ==================== 📱 RESPONSIVENESS ====================
@export_group("Responsiveness")
## Ajustar tamaño según resolución
@export var scale_with_resolution: bool = false

## Tamaño base de referencia
@export var reference_resolution: Vector2 = Vector2(1152, 648)

# ==================== 🔧 MÉTODOS HELPER ====================

## Obtener posición absoluta según el anchor
func get_absolute_position(viewport_size: Vector2) -> Vector2:
	var pos: Vector2
	
	match anchor:
		AnchorPosition.TOP_LEFT:
			pos = Vector2(0, 0)
		AnchorPosition.TOP_CENTER:
			pos = Vector2(viewport_size.x / 2, 0)
		AnchorPosition.TOP_RIGHT:
			pos = Vector2(viewport_size.x, 0)
		AnchorPosition.CENTER_LEFT:
			pos = Vector2(0, viewport_size.y / 2)
		AnchorPosition.CENTER:
			pos = Vector2(viewport_size.x / 2, viewport_size.y / 2)
		AnchorPosition.CENTER_RIGHT:
			pos = Vector2(viewport_size.x, viewport_size.y / 2)
		AnchorPosition.BOTTOM_LEFT:
			pos = Vector2(0, viewport_size.y)
		AnchorPosition.BOTTOM_CENTER:
			pos = Vector2(viewport_size.x / 2, viewport_size.y)
		AnchorPosition.BOTTOM_RIGHT:
			pos = Vector2(viewport_size.x, viewport_size.y)
		AnchorPosition.CUSTOM:
			pos = custom_position
	
	return pos + offset

## Calcular escala ajustada según resolución
func get_adjusted_scale(viewport_size: Vector2) -> float:
	if not scale_with_resolution:
		return scale
	
	var scale_factor = min(
		viewport_size.x / reference_resolution.x,
		viewport_size.y / reference_resolution.y
	)
	
	return scale * scale_factor

## Verificar si un tipo está incluido en combined
func is_type_enabled(check_type: IndicatorType) -> bool:
	if not show_combined:
		return type == check_type
	
	match check_type:
		IndicatorType.RADIAL:
			return (combined_types & 1) != 0
		IndicatorType.BAR:
			return (combined_types & 2) != 0
		IndicatorType.NUMBER:
			return (combined_types & 4) != 0
		IndicatorType.PULSE:
			return (combined_types & 8) != 0
	
	return false
