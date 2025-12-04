extends Resource
class_name AudioConfig

## Configuración de audio del juego con soporte de audio espacial
## Permite ajustar volúmenes, comportamientos y distancias desde el inspector

# ==================== VOLÚMENES GLOBALES ====================
@export_group("Master Volumes")
@export_range(-80, 24, 0.1) var master_volume: float = 0.0
@export_range(-80, 24, 0.1) var music_volume: float = 0.0
@export_range(-80, 24, 0.1) var sfx_volume: float = 0.0

# ==================== CONFIGURACIÓN SFX ====================
@export_group("SFX Settings")
@export var enable_random_pitch: bool = true
@export_range(0.0, 0.5) var pitch_variation: float = 0.1
@export var max_sfx_players: int = 32
@export var enable_spatial_audio: bool = true  # ✨ NUEVO

# ==================== 🎯 AUDIO ESPACIAL 2D ====================
@export_group("Spatial Audio 2D", "spatial_")

## Habilitar audio espacial para efectos posicionales
@export var spatial_enabled: bool = true

## Número de AudioStreamPlayer2D en el pool (reutilizables)
@export_range(10, 50) var spatial_pool_size: int = 20

## Distancia mínima para escuchar sonido espacial (px)
@export_range(0, 500) var spatial_min_distance: float = 50.0

## Distancia máxima donde el sonido se desvanece completamente (px)
@export_range(500, 3000) var spatial_max_distance: float = 1500.0

## Atenuación del sonido (dB por unidad de distancia)
@export_range(0.0, 10.0) var spatial_attenuation: float = 1.0

# ==================== 📊 DISTANCIAS POR CATEGORÍA ====================
@export_group("Spatial Distances by Category", "dist_")

## Distancia para escuchar spawn de enemigos (px)
@export_range(200, 1500) var dist_enemy_spawn: float = 800.0

## Distancia para escuchar ataques de aliados (px)
@export_range(100, 800) var dist_ally_attacks: float = 500.0

## Distancia para escuchar impactos de daño (px)
@export_range(100, 600) var dist_impacts: float = 400.0

## Distancia para escuchar sonidos de downed/revive (px)
@export_range(200, 1000) var dist_downed_sounds: float = 600.0

## Distancia para sonidos del boss (px - más amplia)
@export_range(500, 2000) var dist_boss_sounds: float = 1200.0

# ==================== 🎚️ VOLÚMENES POR CATEGORÍA ====================
@export_group("Volume Modifiers by Category", "vol_")

## Modificador de volumen para spawn de enemigos (dB)
@export_range(-10, 10) var vol_enemy_spawn: float = -3.0

## Modificador de volumen para ataques aliados (dB)
@export_range(-10, 10) var vol_ally_attacks: float = -5.0

## Modificador de volumen para impactos (dB)
@export_range(-10, 10) var vol_impacts: float = 0.0

## Modificador de volumen para sonidos de downed (dB)
@export_range(-10, 10) var vol_downed: float = 2.0

## Modificador de volumen para sonidos del boss (dB)
@export_range(-10, 10) var vol_boss: float = 5.0

# ==================== 🎵 CONFIGURACIÓN MÚSICA ====================
@export_group("Music Settings")
@export var default_fade_duration: float = 1.0
@export var loop_music: bool = true
@export var crossfade_music: bool = true

## 🆕 Habilitar transición secuencial de música (game_theme → game_theme2)
@export var enable_sequential_music: bool = true

## 🆕 Ducking: Reducir música durante eventos importantes (dB)
@export_range(-20, 0) var ducking_volume: float = -12.0

## 🆕 Duración del ducking (segundos)
@export_range(0.5, 3.0) var ducking_duration: float = 1.0

# ==================== ⚔️ CONFIGURACIÓN COMBATE ====================
@export_group("Combat Audio")
@export var enable_impact_sounds: bool = true
@export var enable_weapon_sounds: bool = true
@export_range(-10, 10) var impact_volume_modifier: float = 0.0
@export_range(-10, 10) var weapon_volume_modifier: float = 0.0

# ==================== 🎨 CONFIGURACIÓN UI ====================
@export_group("UI Audio")
@export var enable_ui_sounds: bool = true
@export_range(-10, 10) var ui_volume_modifier: float = -3.0
@export var ui_hover_enabled: bool = true

# ==================== 🌫️ CONFIGURACIÓN AMBIENTE ====================
@export_group("Ambient Audio")
@export var enable_ambient_sounds: bool = true
@export_range(-10, 10) var ambient_volume_modifier: float = -6.0
@export var ambient_loops: bool = true

# ==================== 🎯 LÍMITES Y PRIORIZACIÓN ====================
@export_group("Audio Limits", "limit_")

## Límite de sonidos de impacto simultáneos
@export_range(5, 20) var limit_impacts: int = 10

## Límite de sonidos de armas simultáneos
@export_range(5, 15) var limit_weapons: int = 8

## Límite de sonidos de enemigos simultáneos
@export_range(10, 30) var limit_enemies: int = 15

# ==================== 🆕 PERFILES DE MEZCLA ====================
@export_group("Mix Profiles", "profile_")

enum MixProfile {
	EXPLORATION,  ## Música alta, SFX moderados
	COMBAT,       ## SFX altos, música moderada
	BOSS_FIGHT,   ## Todo balanceado, énfasis en boss
	CUTSCENE      ## Solo música, SFX reducidos
}

## Perfil activo (cambia dinámicamente)
var active_profile: MixProfile = MixProfile.EXPLORATION

# ==================== 🛠️ HELPERS ====================

func get_adjusted_volume(base_category: String) -> float:
	match base_category:
		"impact":
			return impact_volume_modifier
		"weapon":
			return weapon_volume_modifier
		"ui":
			return ui_volume_modifier
		"ambient":
			return ambient_volume_modifier
		"enemy_spawn":
			return vol_enemy_spawn
		"ally_attack":
			return vol_ally_attacks
		"downed":
			return vol_downed
		"boss":
			return vol_boss
		_:
			return 0.0

func is_enabled(category: String) -> bool:
	match category:
		"combat":
			return enable_impact_sounds or enable_weapon_sounds
		"ui":
			return enable_ui_sounds
		"ambient":
			return enable_ambient_sounds
		"spatial":
			return spatial_enabled
		_:
			return true

## 🆕 Obtener distancia máxima para una categoría
func get_max_distance(category: String) -> float:
	match category:
		"enemy_spawn":
			return dist_enemy_spawn
		"ally_attack":
			return dist_ally_attacks
		"impact":
			return dist_impacts
		"downed":
			return dist_downed_sounds
		"boss":
			return dist_boss_sounds
		_:
			return spatial_max_distance

## 🆕 Aplicar perfil de mezcla
func apply_mix_profile(profile: MixProfile) -> void:
	active_profile = profile
	
	match profile:
		MixProfile.EXPLORATION:
			music_volume = 0.0
			sfx_volume = -3.0
		
		MixProfile.COMBAT:
			music_volume = -6.0
			sfx_volume = 0.0
		
		MixProfile.BOSS_FIGHT:
			music_volume = -3.0
			sfx_volume = 0.0
		
		MixProfile.CUTSCENE:
			music_volume = 0.0
			sfx_volume = -12.0
