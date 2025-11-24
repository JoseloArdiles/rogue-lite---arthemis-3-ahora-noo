extends Resource
class_name HitEffectsConfig

## Resource configurable desde el inspector para efectos visuales de golpe
## V2: Con sistema de filtros para multiplayer

# ==================== 🎮 FILTROS MULTIPLAYER ====================
@export_group("Multiplayer Filters", "filter_")

## Mostrar efectos cuando YO golpeo a enemigos
@export var filter_show_my_attacks: bool = true

## Mostrar efectos cuando YO recibo daño
@export var filter_show_my_damage: bool = true

## Mostrar efectos cuando OTROS JUGADORES golpean enemigos
@export var filter_show_other_attacks: bool = true

## Mostrar efectos cuando OTROS JUGADORES reciben daño
@export var filter_show_other_damage: bool = true

@export_subgroup("Screen Shake Filters", "filter_shake_")

## Screen shake cuando YO recibo daño
@export var filter_shake_my_damage: bool = true

## Screen shake cuando OTROS reciben daño (generalmente desactivado)
@export var filter_shake_other_damage: bool = false

## Screen shake cuando YO golpeo enemigos
@export var filter_shake_my_attacks: bool = false

## Screen shake cuando OTROS golpean enemigos (generalmente desactivado)
@export var filter_shake_other_attacks: bool = false

# ==================== NÚMEROS FLOTANTES ====================
@export_group("Floating Damage Numbers")
## Activar números flotantes que muestran el daño
@export var show_damage_numbers: bool = true

## Color del texto para daño normal
@export var damage_color: Color = Color(1, 0.2, 0.2)  # Rojo

## Color del texto para daño crítico
@export var critical_color: Color = Color(1, 1, 0)  # Amarillo

## Color del texto para curación
@export var heal_color: Color = Color(0.2, 1, 0.2)  # Verde

## Tamaño de fuente de los números
@export_range(12, 48) var font_size: int = 20

## Tamaño de fuente para críticos
@export_range(12, 64) var critical_font_size: int = 32

## Duración de la animación de los números (segundos)
@export_range(0.3, 3.0) var number_duration: float = 1.0

## Altura que suben los números antes de desaparecer
@export_range(20, 100) var number_rise_height: float = 50.0

# ==================== FLASH DE COLOR ====================
@export_group("Color Flash")
## Activar flash de color al recibir daño
@export var enable_damage_flash: bool = true

## Color del flash al recibir daño
@export var damage_flash_color: Color = Color(1, 0.3, 0.3)  # Rojo claro

## Color del flash al curarse
@export var heal_flash_color: Color = Color(0.3, 1, 0.3)  # Verde claro

## Duración del flash (segundos)
@export_range(0.05, 0.5) var flash_duration: float = 0.15

## Intensidad del flash (0 = sin flash, 1 = color completo)
@export_range(0.0, 1.0) var flash_intensity: float = 0.7

# ==================== PARTÍCULAS DE IMPACTO ====================
@export_group("Hit Particles")
## Activar partículas al golpear/recibir golpe
@export var enable_hit_particles: bool = true

## Número de partículas por impacto
@export_range(3, 20) var particle_count: int = 8

## Color de las partículas de daño
@export var particle_damage_color: Color = Color(1, 0.5, 0.2)  # Naranja

## Color de las partículas de curación
@export var particle_heal_color: Color = Color(0.5, 1, 0.8)  # Verde agua

## Tamaño de las partículas
@export_range(2, 10) var particle_size: float = 4.0

## Velocidad de las partículas
@export_range(50, 300) var particle_speed: float = 150.0

## Duración de vida de las partículas (segundos)
@export_range(0.2, 1.0) var particle_lifetime: float = 0.5

# ==================== SCREEN SHAKE ====================
@export_group("Screen Shake")
## Activar sacudida de cámara al recibir daño
@export var enable_screen_shake: bool = true

## Intensidad de la sacudida (píxeles)
@export_range(0, 20) var shake_intensity: float = 5.0

## Duración de la sacudida (segundos)
@export_range(0.1, 1.0) var shake_duration: float = 0.2

## Solo hacer shake cuando el daño supera este umbral (0 = siempre)
@export_range(0, 50) var shake_damage_threshold: int = 0

# ==================== FREEZE FRAME ====================
@export_group("Freeze Frame")
## Activar congelamiento momentáneo al golpear (hit stop)
@export var enable_freeze_frame: bool = false

## Duración del freeze (segundos)
@export_range(0.01, 0.2) var freeze_duration: float = 0.05

## Solo aplicar freeze en golpes que superen este daño
@export_range(0, 50) var freeze_damage_threshold: int = 5

# ==================== KNOCKBACK VISUAL ====================
@export_group("Knockback Effect")
## Activar estela/trail durante knockback
@export var enable_knockback_trail: bool = false

## Número de sprites fantasma en el trail
@export_range(2, 10) var trail_count: int = 3

## Opacidad del trail
@export_range(0.1, 0.8) var trail_opacity: float = 0.4

# ==================== SONIDOS ====================
@export_group("Sound Effects")
## Activar sonidos de impacto (requiere AudioStreamPlayer configurado)
@export var enable_hit_sounds: bool = false

## Path al sonido de golpe exitoso
@export var hit_sound_path: String = ""

## Path al sonido de recibir daño
@export var hurt_sound_path: String = ""

## Path al sonido de curación
@export var heal_sound_path: String = ""

# ==================== 🆕 MÉTODOS CON FILTROS ====================

## Verificar si debe mostrar efectos según el contexto
func should_show_effects(is_local_event: bool, is_damage_to_player: bool) -> bool:
	if is_local_event:
		# Evento local (yo golpeo o me golpean)
		return filter_show_my_attacks if not is_damage_to_player else filter_show_my_damage
	else:
		# Evento remoto (otros jugadores)
		return filter_show_other_attacks if not is_damage_to_player else filter_show_other_damage

## Verificar si debe hacer screen shake según el contexto
func should_shake_screen_filtered(damage: int, is_local_event: bool, is_damage_to_player: bool) -> bool:
	if not enable_screen_shake or damage < shake_damage_threshold:
		return false
	
	if is_local_event:
		# Evento local
		return filter_shake_my_damage if is_damage_to_player else filter_shake_my_attacks
	else:
		# Evento remoto
		return filter_shake_other_damage if is_damage_to_player else filter_shake_other_attacks

# ==================== MÉTODOS LEGACY (mantener compatibilidad) ====================

func should_show_damage_number() -> bool:
	return show_damage_numbers

func should_flash() -> bool:
	return enable_damage_flash

func should_spawn_particles() -> bool:
	return enable_hit_particles

func should_shake_screen(damage: int) -> bool:
	return enable_screen_shake and damage >= shake_damage_threshold

func should_freeze_frame(damage: int) -> bool:
	return enable_freeze_frame and damage >= freeze_damage_threshold

func get_damage_color(is_critical: bool = false) -> Color:
	return critical_color if is_critical else damage_color

func get_damage_font_size(is_critical: bool = false) -> int:
	return critical_font_size if is_critical else font_size
