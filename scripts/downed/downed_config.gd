extends Resource
class_name DownedConfig

## Configuración completa del sistema de derribado/noqueado
## Permite personalizar todos los aspectos desde el inspector

# ==================== 🎮 ACTIVACIÓN DEL SISTEMA ====================
@export_group("System Activation")
## Habilitar el sistema de derribado (si está desactivado, muerte instantánea)
@export var enable_downed_system: bool = true

# ==================== ⏱️ TIEMPOS ====================
@export_group("Timing")
## Tiempo en segundos antes de morir definitivamente mientras está derribado
@export_range(10.0, 120.0) var bleedout_time: float = 45.0

## Tiempo en segundos que tarda en revivir completamente a un aliado
@export_range(1.0, 10.0) var revive_time: float = 3.0

## Distancia máxima en píxeles para poder empezar a revivir
@export_range(30.0, 200.0) var revive_distance: float = 80.0

## Si el progreso de reanimación se pausa cuando el aliado se aleja
@export var pause_revive_if_ally_leaves: bool = true

## Si el progreso se pierde completamente al alejarse (false = se mantiene parcialmente)
@export var reset_revive_progress_on_leave: bool = false

# ==================== 🔄 MÚLTIPLES CAÍDAS ====================
@export_group("Multiple Downs")
## Permitir ser derribado múltiples veces en la misma partida
@export var can_be_downed_multiple_times: bool = true

## Otorgar invulnerabilidad temporal tras ser revivido
@export var invulnerability_after_revive: bool = true

## Duración de la invulnerabilidad tras revivir (segundos)
@export_range(0.5, 10.0) var invulnerability_duration: float = 3.0

## Reducir el tiempo de desangrado en caídas consecutivas
@export var reduce_bleedout_on_subsequent_downs: bool = false

## Porcentaje de reducción del bleedout por cada caída (0.1 = 10% menos)
@export_range(0.0, 0.5) var bleedout_reduction_per_down: float = 0.15

## Número máximo de caídas antes de muerte permanente (0 = ilimitado)
@export_range(0, 10) var max_downs_before_permadeath: int = 0

# ==================== 👾 COMPORTAMIENTO DE ENEMIGOS ====================
@export_group("Enemy Behavior")
## Los enemigos pueden atacar a personajes derribados
@export var enemies_attack_downed: bool = false

## Multiplicador de daño cuando enemigos atacan derribados (0.5 = 50% del daño normal)
@export_range(0.0, 2.0) var enemies_attack_downed_damage_multiplier: float = 0.5

## Los enemigos priorizan atacar a derribados sobre otros objetivos
@export var enemies_prioritize_downed: bool = false

# ==================== 💀 CONDICIÓN DE MUERTE TOTAL ====================
@export_group("Death Condition")
## Condición para considerar Game Over o muerte del equipo
@export_enum("All Downed:0", "Any Timer Expires:1", "All Downed AND Timer:2") var death_condition: int = 0

## En modo solo, ¿el jugador muere inmediatamente al ser derribado? (ignora bleedout)
@export var instant_death_in_solo: bool = false

# ==================== 🚶 MOVIMIENTO MIENTRAS DERRIBADO ====================
@export_group("Downed Movement")
## Permitir gatear lentamente mientras está derribado
@export var can_crawl: bool = true

## Multiplicador de velocidad de gateo (0.2 = 20% de la velocidad normal)
@export_range(0.0, 0.5) var crawl_speed_multiplier: float = 0.2

## Permitir rotar la vista/cámara mientras está derribado
@export var can_rotate_view: bool = true

# ==================== 🎨 CONFIGURACIÓN VISUAL ====================
@export_group("Visual Settings")
## Color de tinte aplicado al sprite del personaje derribado
@export var downed_tint_color: Color = Color(0.5, 0.5, 0.5, 0.8)

## Mostrar indicador de "AYUDA" sobre el personaje derribado
@export var show_help_indicator: bool = true

## Color del indicador de ayuda (ícono pulsante)
@export var help_indicator_color: Color = Color(1.0, 0.2, 0.2)

## Tamaño del emoji/ícono de ayuda
@export_range(24, 64) var help_indicator_size: int = 48

## Color del círculo de progreso de reanimación
@export var progress_circle_color: Color = Color(0.2, 1.0, 0.3)

## Color de la barra de desangrado (bleedout timer)
@export var bleedout_bar_color: Color = Color(1.0, 0.3, 0.3)

## Grosor del círculo de progreso (píxeles)
@export_range(2, 10) var progress_circle_thickness: float = 6.0

## Radio del círculo de progreso (píxeles)
@export_range(30, 100) var progress_circle_radius: float = 50.0

## Mostrar radio de alcance para revivir (círculo semi-transparente)
@export var show_revive_range_circle: bool = true

## Color del círculo de rango de reanimación
@export var revive_range_color: Color = Color(0.3, 1.0, 0.3, 0.2)

# ==================== ✨ EFECTOS VISUALES ====================
@export_group("Visual Effects")
## Activar partículas de "vida crítica" en personajes derribados
@export var enable_critical_particles: bool = true

## Cantidad de partículas por segundo
@export_range(5, 30) var particle_rate: int = 15

## Color de las partículas críticas
@export var particle_color: Color = Color(1.0, 0.2, 0.2)

## Hacer que el sprite "respire" (animación de escala)
@export var breathing_animation: bool = true

## Velocidad de la animación de respiración
@export_range(0.5, 3.0) var breathing_speed: float = 1.5

# ==================== 🎯 CONFIGURACIÓN DE IA ====================
@export_group("AI Behavior")
## La IA prioriza revivir aliados derribados
@export var ai_revive_allies: bool = true

## Radio de detección de aliados derribados para IA (píxeles)
@export_range(200.0, 1000.0) var ai_detection_range: float = 500.0

## Prioridad de reanimación para Knight (0-10, 10 = máxima prioridad)
@export_range(0, 10) var ai_knight_revive_priority: int = 10

## Prioridad de reanimación para Archer
@export_range(0, 10) var ai_archer_revive_priority: int = 5

## Prioridad de reanimación para Cleric
@export_range(0, 10) var ai_cleric_revive_priority: int = 8

## La IA abandona reanimación si hay enemigos muy cerca
@export var ai_abort_revive_if_enemies_near: bool = true

## Distancia de enemigos para abortar reanimación (píxeles)
@export_range(50.0, 300.0) var ai_abort_distance: float = 150.0

# ==================== 🔊 SONIDO (FUTURO) ====================
@export_group("Sound Effects")
## Activar efectos de sonido (requiere implementación de audio)
@export var enable_downed_sounds: bool = false

## Path al sonido al caer derribado
@export var downed_sound_path: String = ""

## Path al sonido durante reanimación
@export var revive_sound_path: String = ""

## Path al sonido al completar reanimación
@export var revive_complete_sound_path: String = ""

## Path al sonido de muerte definitiva (bleedout)
@export var death_sound_path: String = ""

# ==================== 📊 UI Y HUD ====================
@export_group("UI Settings")
## Mostrar contador de aliados derribados en el HUD
@export var show_downed_count_in_hud: bool = true

## Mostrar timer de desangrado sobre la barra de vida del derribado
@export var show_bleedout_timer_on_healthbar: bool = true

## Color especial para barras de vida de derribados
@export var downed_healthbar_color: Color = Color(1.0, 0.3, 0.3)

## Hacer parpadear las barras de vida de derribados
@export var blink_downed_healthbars: bool = true

## Velocidad de parpadeo (veces por segundo)
@export_range(0.5, 5.0) var blink_speed: float = 2.0

# ==================== 💬 MENSAJES CONTEXTUALES ====================
@export_group("Contextual Messages")
## Enviar mensaje automático al caer derribado
@export var send_downed_message: bool = true

## Mensaje a enviar (vacío = usar por defecto)
@export var custom_downed_message: String = ""

## Enviar mensaje al ser revivido
@export var send_revived_message: bool = true

## Mensaje al ser revivido
@export var custom_revived_message: String = ""

# ==================== 🎮 REVIVAL HP ====================
@export_group("Revival Stats")
## HP con el que se revive (porcentaje del máximo, 0.5 = 50%)
@export_range(0.1, 1.0) var revive_hp_percent: float = 0.5

## Aplicar regeneración rápida de HP tras ser revivido
@export var hp_regen_after_revive: bool = true

## Duración de la regeneración rápida (segundos)
@export_range(5.0, 30.0) var hp_regen_duration: float = 10.0

## Cantidad de HP regenerado por segundo
@export_range(1, 10) var hp_regen_rate: int = 2

# ==================== 🔧 MÉTODOS HELPER ====================

## Obtener mensaje de derribado (personalizado o por defecto)
func get_downed_message() -> String:
	if not custom_downed_message.is_empty():
		return custom_downed_message
	return "¡Estoy derribado! ¡Ayuda!"

## Obtener mensaje de revivido
func get_revived_message() -> String:
	if not custom_revived_message.is_empty():
		return custom_revived_message
	return "¡Gracias por la ayuda!"

## Calcular tiempo de desangrado ajustado por caídas consecutivas
func get_adjusted_bleedout_time(times_downed: int) -> float:
	if not reduce_bleedout_on_subsequent_downs:
		return bleedout_time
	
	var reduction = times_downed * bleedout_reduction_per_down
	var adjusted = bleedout_time * (1.0 - reduction)
	return max(adjusted, 5.0)  # Mínimo 5 segundos

## Verificar si un personaje puede ser derribado nuevamente
func can_be_downed_again(times_downed: int) -> bool:
	if not can_be_downed_multiple_times:
		return false
	
	if max_downs_before_permadeath == 0:
		return true
	
	return times_downed < max_downs_before_permadeath

## Obtener HP de revivido
func get_revive_hp(max_hp: int) -> int:
	return int(max_hp * revive_hp_percent)

## Verificar si debe morir por condición de equipo
func should_check_team_wipe() -> bool:
	return death_condition == 0 or death_condition == 2

## Verificar si debe morir por timer individual
func should_check_individual_timer() -> bool:
	return death_condition == 1 or death_condition == 2
