extends Resource
class_name CommunicationConfig

## Configuración central del sistema de comunicación
## Este Resource permite ajustar todas las características desde el inspector

# ==================== OVERHEAD MESSAGES ====================
@export_group("Overhead Messages (Ícono sobre cabeza)")

@export var enable_overhead_messages: bool = true
@export var overhead_duration: float = 3.0
@export var overhead_bounce_height: float = 20.0
@export var overhead_fade_time: float = 0.5
@export var overhead_emoji_size: int = 32

# ==================== CHAT LOG ====================
@export_group("Chat Log (Chat persistente)")

@export var enable_chat_log: bool = true
@export var chat_max_messages: int = 25
@export var chat_auto_scroll: bool = true
@export var chat_fade_when_inactive: bool = true
@export var chat_inactive_opacity: float = 0.3
@export var chat_fade_delay: float = 5.0

# ==================== TYPING INDICATOR ====================
@export_group("Typing Indicator (Indicador escribiendo)")

@export var enable_typing_indicator: bool = true
@export var typing_dot_count: int = 3
@export var typing_animation_speed: float = 0.5

# ==================== PING SYSTEM ====================
@export_group("Ping System (Marcar ubicaciones)")

@export var enable_ping_system: bool = true
@export var ping_duration: float = 5.0
@export var ping_pulse_speed: float = 1.5
@export var ping_max_distance: float = 1000.0
@export_enum("Right Click:1", "Middle Click:2", "Alt+Click:3") var ping_input_mode: int = 1

# ==================== CONTEXTUAL MESSAGES ====================
@export_group("Contextual Messages (Mensajes automáticos)")

@export var enable_contextual_messages: bool = true
@export var contextual_hp_threshold: float = 0.3
@export var contextual_cooldown: float = 10.0
@export var contextual_boss_detection: bool = true
@export var contextual_enemy_count_threshold: int = 5

# ==================== QUICK RESPONSES ====================
@export_group("Quick Responses (Respuestas rápidas)")

@export var enable_quick_responses: bool = true
@export var quick_response_duration: float = 3.0
@export var quick_response_text: String = "👍 OK"

# ==================== EMOTES ====================
@export_group("Emotes (Animaciones de personaje)")

@export var enable_emotes: bool = true
@export var emote_duration: float = 1.0
@export var emote_cooldown: float = 2.0

# Emotes disponibles
@export var emote_messages: Dictionary = {
	"¡Gracias!": "bow",
	"¡Buen trabajo, equipo!": "celebrate",
	"¡Cuidado!": "alert"
}

# ==================== VISUAL SETTINGS ====================
@export_group("Visual Settings (Apariencia)")

@export var message_panel_color: Color = Color(0.1, 0.1, 0.1, 0.85)
@export var message_border_width: int = 3
@export var message_corner_radius: int = 8
@export var message_padding: int = 10

# ==================== COLORS ====================
@export_group("Character Colors (Colores por personaje)")

@export var knight_color: Color = Color(1.0, 0.3, 0.3)
@export var archer_color: Color = Color(0.3, 1.0, 0.3)
@export var cleric_color: Color = Color(0.3, 0.8, 1.0)
@export var common_color: Color = Color(1.0, 1.0, 1.0)

func get_character_color(character_type: String) -> Color:
	match character_type:
		"knight", "player":
			return knight_color
		"archer":
			return archer_color
		"cleric":
			return cleric_color
		_:
			return common_color
