extends Resource
class_name GameModeConfig

## 🎮 GAME MODE CONFIG
## Configuración declarativa de un modo de juego

# ==================== IDENTIFICACIÓN ====================

@export_group("Identity")
## ID único del modo (ej: "solo", "team-ai")
@export var mode_id: String = ""

## Nombre visible en UI
@export var mode_name: String = ""

## Subtítulo descriptivo
@export var mode_subtitle: String = ""

## Ícono emoji o ruta a texture
@export var mode_icon: String = "🎮"

## Descripción completa
@export_multiline var mode_description: String = ""

## Detalles en lista para UI
@export var mode_details: Array[String] = []

## Color principal del modo (para UI)
@export var mode_color: Color = Color.WHITE

## ¿Es modo recomendado?
@export var is_recommended: bool = false

# ==================== CONFIGURACIÓN DE JUEGO ====================

@export_group("Game Configuration")

## Tipo de GameState a usar
enum GameStateMode {
	SOLO_PLAYER,
	MULTIPLAYER
}
@export var game_state_mode: GameStateMode = GameStateMode.SOLO_PLAYER

## ¿Permite compañeros IA?
@export var allows_ai_companions: bool = false

## ¿Requiere compañeros IA? (fuerza ir a party_composition)
@export var requires_ai_companions: bool = false

## Número mínimo de compañeros IA
@export var min_ai_companions: int = 0

## Número máximo de compañeros IA
@export var max_ai_companions: int = 3

## ¿Es modo multiplayer?
@export var is_multiplayer: bool = false

## ¿Requiere conexión de red?
@export var requires_network: bool = false

# ==================== FLUJO DE NAVEGACIÓN ====================

@export_group("Navigation Flow")

## Escenas por las que pasa este modo (en orden)
@export var scene_flow: Array[String] = []

## ¿Salta selección de personaje?
@export var skip_character_selection: bool = false

## ¿Salta composición de equipo?
@export var skip_party_composition: bool = true

# ==================== REGLAS ESPECÍFICAS ====================

@export_group("Game Rules")

## ¿Usa sistema de rondas normal?
@export var uses_round_system: bool = true

## ¿Tiene boss final?
@export var has_boss_round: bool = true

## Duración personalizada de rondas (0 = usar default)
@export var custom_round_duration: float = 0.0

## Número de rondas personalizadas (0 = usar default)
@export var custom_round_count: int = 0

## ¿Modo infinito?
@export var is_endless_mode: bool = false

# ==================== ENEMIGOS ====================

@export_group("Enemy Configuration")

## Multiplicador de dificultad (1.0 = normal)
@export var difficulty_multiplier: float = 1.0

## ¿Permite spawn de enemigos?
@export var allows_enemy_spawning: bool = true

## Tipos de enemigos permitidos (vacío = todos)
@export var allowed_enemy_types: Array[String] = []

# ==================== CONDICIONES DE VICTORIA/DERROTA ====================

@export_group("Victory Conditions")

## ¿Victoria al completar todas las rondas?
@export var victory_on_rounds_complete: bool = true

## ¿Victoria al derrotar boss?
@export var victory_on_boss_defeated: bool = true

## ¿Game over si muere el jugador?
@export var game_over_on_player_death: bool = true

## ¿Permite revivir con DownedSystem?
@export var allows_downed_revive: bool = true

# ==================== UI PERSONALIZADA ====================

@export_group("UI Customization")

## Prefijo para mensajes de ronda (ej: "Ronda", "Oleada")
@export var round_prefix: String = "Ronda"

## Texto personalizado de victoria
@export var victory_text: String = "¡Misión Completada!"

## Texto personalizado de derrota
@export var defeat_text: String = "Game Over"

## ¿Muestra leaderboards?
@export var shows_leaderboards: bool = false

# ==================== METADATOS ====================

@export_group("Metadata")

## ¿Está desbloqueado?
@export var is_unlocked: bool = true

## ¿Está en desarrollo?
@export var is_in_development: bool = false

## Nivel requerido para desbloquear
@export var required_level: int = 0

## Mensaje si está bloqueado
@export var locked_message: String = "Este modo no está disponible aún"

# ==================== VALIDACIÓN ====================

func is_valid() -> bool:
	if mode_id.is_empty():
		push_error("GameModeConfig: mode_id is empty")
		return false
	
	if mode_name.is_empty():
		push_error("GameModeConfig: mode_name is empty")
		return false
	
	if scene_flow.is_empty():
		push_error("GameModeConfig: scene_flow is empty")
		return false
	
	return true

func can_be_played() -> bool:
	return is_unlocked and not is_in_development

# ==================== HELPERS ====================

func get_next_scene(current_scene: String) -> String:
	var idx = scene_flow.find(current_scene)
	if idx == -1 or idx >= scene_flow.size() - 1:
		return ""
	return scene_flow[idx + 1]

func should_show_party_composition() -> bool:
	return allows_ai_companions and not skip_party_composition

func get_display_color() -> Color:
	return mode_color

func get_difficulty_display() -> String:
	if difficulty_multiplier <= 0.8:
		return "Fácil"
	elif difficulty_multiplier <= 1.2:
		return "Normal"
	elif difficulty_multiplier <= 1.5:
		return "Difícil"
	else:
		return "Extremo"
