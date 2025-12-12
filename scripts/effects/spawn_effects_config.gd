extends Resource
class_name SpawnEffectsConfig

## 🎨 Configuración de Efectos de Spawn
## Resource configurable desde el inspector para personalizar efectos de aparición

# ==================== 🌟 EFECTOS DE ENTRADA ====================
@export_group("Spawn Entry Effect", "entry_")

enum EntryEffect {
	NONE,                    ## Sin efecto
	PORTAL_MAGICO,          ## Portal circular con espiral
	CAIDA_METEORICA,        ## Caída desde el cielo con impacto
	MATERIALIZACION_DIGITAL,## Ensamblaje de píxeles/cubos
	INVOCACION_EPICA        ## Círculo mágico con haz de luz
}

## Tipo de efecto de entrada
@export var entry_effect: EntryEffect = EntryEffect.PORTAL_MAGICO

## Duración del efecto de entrada (segundos)
@export_range(0.5, 3.0) var entry_duration: float = 1.5

## Intensidad del efecto (afecta escala de partículas, brillo, etc.)
@export_range(0.5, 2.0) var entry_intensity: float = 1.0

## Color principal del efecto de entrada
@export var entry_color: Color = Color(0.3, 0.8, 1.0)

## Color secundario (para gradientes)
@export var entry_secondary_color: Color = Color(1.0, 1.0, 1.0)

# ==================== 🛡️ EFECTOS DE INMUNIDAD ====================
@export_group("Immunity Shield Effect", "shield_")

enum ShieldEffect {
	NONE,                   ## Sin efecto
	ESCUDO_HEXAGONAL,      ## Hexágonos formando esfera
	AURA_BRILLANTE,        ## Círculo pulsante con partículas
	ESCUDO_FANTASMA,       ## Silueta translúcida
	CAMPO_ENERGIA          ## Anillo que sube/baja con distorsión
}

## Tipo de efecto de escudo
@export var shield_effect: ShieldEffect = ShieldEffect.ESCUDO_HEXAGONAL

## Duración de la inmunidad (segundos)
@export_range(1.0, 10.0) var immunity_duration: float = 3.0

## Color del escudo
@export var shield_color: Color = Color(0.4, 0.8, 1.0, 0.6)

## Intensidad del pulso del escudo
@export_range(0.0, 2.0) var shield_pulse_intensity: float = 1.0

## Velocidad del pulso (pulsaciones por segundo)
@export_range(0.5, 3.0) var shield_pulse_speed: float = 2.0

## Escala del escudo (radio en píxeles desde el centro)
@export_range(30, 100) var shield_radius: float = 60.0

# ==================== ⚙️ CONFIGURACIÓN AVANZADA ====================
@export_group("Advanced Settings", "advanced_")

## Activar screen shake al aterrizar (para efectos de caída)
@export var advanced_screen_shake_on_land: bool = true

## Intensidad del screen shake
@export_range(0, 10) var advanced_shake_intensity: float = 3.0

## Activar sonido de spawn
@export var advanced_play_spawn_sound: bool = true

## Path al sonido de spawn (opcional)
@export_file("*.wav", "*.ogg") var advanced_spawn_sound_path: String = ""

## Cantidad de partículas para efectos
@export_range(10, 100) var advanced_particle_count: int = 30

## Velocidad de las partículas
@export_range(50, 300) var advanced_particle_speed: float = 150.0

## Hacer que el personaje sea intangible durante el spawn
@export var advanced_disable_collision_during_spawn: bool = true

# ==================== 🎯 EFECTOS ESPECÍFICOS POR TIPO ====================
@export_group("Entry Effect Specific", "specific_entry_")

## [PORTAL] Radio del portal en píxeles
@export_range(40, 150) var specific_entry_portal_radius: float = 80.0

## [PORTAL] Velocidad de rotación de la espiral
@export_range(1.0, 10.0) var specific_entry_portal_spin_speed: float = 3.0

## [METEORO] Altura inicial de caída
@export_range(200, 600) var specific_entry_meteor_fall_height: float = 400.0

## [METEORO] Velocidad de caída
@export_range(300, 800) var specific_entry_meteor_fall_speed: float = 500.0

## [DIGITAL] Tamaño de los píxeles/cubos
@export_range(2, 10) var specific_entry_digital_pixel_size: float = 4.0

## [DIGITAL] Duración del efecto glitch
@export_range(0.1, 0.5) var specific_entry_digital_glitch_duration: float = 0.3

## [ÉPICO] Radio del círculo mágico
@export_range(60, 150) var specific_entry_epic_circle_radius: float = 100.0

## [ÉPICO] Número de runas flotantes
@export_range(3, 8) var specific_entry_epic_rune_count: int = 5

@export_group("Shield Effect Specific", "specific_shield_")

## [HEXAGONAL] Número de hexágonos visibles
@export_range(6, 20) var specific_shield_hex_count: int = 12

## [AURA] Tamaño máximo del aura
@export_range(50, 150) var specific_shield_aura_max_size: float = 100.0

## [FANTASMA] Cantidad de "afterimages"
@export_range(2, 6) var specific_shield_ghost_trail_count: int = 3

## [CAMPO] Altura máxima del anillo
@export_range(40, 100) var specific_shield_field_ring_height: float = 60.0

# ==================== 🛠️ MÉTODOS HELPER ====================

## Obtener nombre legible del efecto de entrada
func get_entry_effect_name() -> String:
	match entry_effect:
		EntryEffect.NONE: return "None"
		EntryEffect.PORTAL_MAGICO: return "Portal Mágico"
		EntryEffect.CAIDA_METEORICA: return "Caída Meteórica"
		EntryEffect.MATERIALIZACION_DIGITAL: return "Materialización Digital"
		EntryEffect.INVOCACION_EPICA: return "Invocación Épica"
		_: return "Unknown"

## Obtener nombre legible del efecto de escudo
func get_shield_effect_name() -> String:
	match shield_effect:
		ShieldEffect.NONE: return "None"
		ShieldEffect.ESCUDO_HEXAGONAL: return "Escudo Hexagonal"
		ShieldEffect.AURA_BRILLANTE: return "Aura Brillante"
		ShieldEffect.ESCUDO_FANTASMA: return "Escudo Fantasma"
		ShieldEffect.CAMPO_ENERGIA: return "Campo de Energía"
		_: return "Unknown"

## Crear una copia del config
func duplicate_config() -> SpawnEffectsConfig:
	var new_config = SpawnEffectsConfig.new()
	
	# Entry
	new_config.entry_effect = entry_effect
	new_config.entry_duration = entry_duration
	new_config.entry_intensity = entry_intensity
	new_config.entry_color = entry_color
	new_config.entry_secondary_color = entry_secondary_color
	
	# Shield
	new_config.shield_effect = shield_effect
	new_config.immunity_duration = immunity_duration
	new_config.shield_color = shield_color
	new_config.shield_pulse_intensity = shield_pulse_intensity
	new_config.shield_pulse_speed = shield_pulse_speed
	new_config.shield_radius = shield_radius
	
	# Advanced
	new_config.advanced_screen_shake_on_land = advanced_screen_shake_on_land
	new_config.advanced_shake_intensity = advanced_shake_intensity
	new_config.advanced_play_spawn_sound = advanced_play_spawn_sound
	new_config.advanced_spawn_sound_path = advanced_spawn_sound_path
	new_config.advanced_particle_count = advanced_particle_count
	new_config.advanced_particle_speed = advanced_particle_speed
	new_config.advanced_disable_collision_during_spawn = advanced_disable_collision_during_spawn
	
	# Specific Entry
	new_config.specific_entry_portal_radius = specific_entry_portal_radius
	new_config.specific_entry_portal_spin_speed = specific_entry_portal_spin_speed
	new_config.specific_entry_meteor_fall_height = specific_entry_meteor_fall_height
	new_config.specific_entry_meteor_fall_speed = specific_entry_meteor_fall_speed
	new_config.specific_entry_digital_pixel_size = specific_entry_digital_pixel_size
	new_config.specific_entry_digital_glitch_duration = specific_entry_digital_glitch_duration
	new_config.specific_entry_epic_circle_radius = specific_entry_epic_circle_radius
	new_config.specific_entry_epic_rune_count = specific_entry_epic_rune_count
	
	# Specific Shield
	new_config.specific_shield_hex_count = specific_shield_hex_count
	new_config.specific_shield_aura_max_size = specific_shield_aura_max_size
	new_config.specific_shield_ghost_trail_count = specific_shield_ghost_trail_count
	new_config.specific_shield_field_ring_height = specific_shield_field_ring_height
	
	return new_config
