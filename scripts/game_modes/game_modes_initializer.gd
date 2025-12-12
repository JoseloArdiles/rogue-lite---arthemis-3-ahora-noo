extends Node

## 🎮 GAME MODES INITIALIZER
## Script que registra todos los modos de juego al iniciar
## Agregar como Autoload DESPUÉS de GameModeManager
## ✅ FIXED: Sin MultiplayerMode (es independiente)

func _ready() -> void:
	# Esperar un frame para asegurar que GameModeManager esté listo
	await get_tree().process_frame
	
	print("╔═══════════════════════════════════════╗")
	print("║  Registering Game Modes...            ║")
	print("╚═══════════════════════════════════════╝")
	
	_register_solo_mode()
	_register_team_ai_mode()
	_register_pvp_ai_mode()
	_register_infinite_mode()
	# ❌ MultiplayerMode NO se registra (es independiente)
	
	print("╔═══════════════════════════════════════╗")
	print("║  All Modes Registered (4 modes)       ║")
	print("╚═══════════════════════════════════════╝")

# ==================== 🎮 SOLO MODE ====================

func _register_solo_mode() -> void:
	var config = GameModeConfig.new()
	
	# Identidad
	config.mode_id = "solo"
	config.mode_name = "Expedición Individual"
	config.mode_subtitle = "Misión en Solitario"
	config.mode_icon = "👤"
	config.mode_description = "Enfrenta los desafíos corporativos por tu cuenta. Sin apoyo, sin excusas."
	
	var details: Array[String] = []
	details.append("Un solo empleado")
	details.append("Dificultad estándar")
	details.append("Progresión completa")
	config.mode_details = details
	
	config.mode_color = Color(0.118, 0.227, 0.373)
	config.is_recommended = true
	
	config.game_state_mode = GameModeConfig.GameStateMode.SOLO_PLAYER
	config.allows_ai_companions = false
	config.requires_ai_companions = false
	config.min_ai_companions = 0
	config.max_ai_companions = 0
	config.is_multiplayer = false
	config.requires_network = false
	
	var scene_flow: Array[String] = []
	scene_flow.append("character_selection")
	scene_flow.append("game")
	config.scene_flow = scene_flow
	
	config.skip_character_selection = false
	config.skip_party_composition = true
	
	config.uses_round_system = true
	config.has_boss_round = true
	config.is_endless_mode = false
	
	config.difficulty_multiplier = 1.0
	config.allows_enemy_spawning = true
	
	config.victory_on_rounds_complete = true
	config.victory_on_boss_defeated = true
	config.game_over_on_player_death = true
	config.allows_downed_revive = true
	
	config.round_prefix = "Ronda"
	config.victory_text = "¡Expedición Completada!"
	config.defeat_text = "Expedición Fallida"
	config.shows_leaderboards = false
	
	config.is_unlocked = true
	config.is_in_development = false
	
	GameModeManager.register_mode("solo", SoloMode, config)

# ==================== 👥 TEAM AI MODE ====================

func _register_team_ai_mode() -> void:
	var config = GameModeConfig.new()
	
	config.mode_id = "team-ai"
	config.mode_name = "Equipo Corporativo"
	config.mode_subtitle = "Con Asistentes IA"
	config.mode_icon = "👥"
	config.mode_description = "Forma un equipo con compañeros IA que te ayudarán en tu misión."
	
	var details: Array[String] = []
	details.append("Hasta 2 compañeros IA")
	details.append("Sinergias de equipo")
	details.append("Estrategia colaborativa")
	config.mode_details = details
	
	config.mode_color = Color(0.89, 0.75, 0.25)
	config.is_recommended = false
	
	config.game_state_mode = GameModeConfig.GameStateMode.SOLO_PLAYER
	config.allows_ai_companions = true
	config.requires_ai_companions = false
	config.min_ai_companions = 0
	config.max_ai_companions = 2
	config.is_multiplayer = false
	config.requires_network = false
	
	var scene_flow: Array[String] = []
	scene_flow.append("character_selection")
	scene_flow.append("party_composition")
	scene_flow.append("game")
	config.scene_flow = scene_flow
	
	config.skip_character_selection = false
	config.skip_party_composition = false
	
	config.uses_round_system = true
	config.has_boss_round = true
	config.is_endless_mode = false
	
	config.difficulty_multiplier = 1.0
	config.allows_enemy_spawning = true
	
	config.victory_on_rounds_complete = true
	config.victory_on_boss_defeated = true
	config.game_over_on_player_death = true
	config.allows_downed_revive = true
	
	config.round_prefix = "Ronda"
	config.victory_text = "¡Misión de Equipo Completada!"
	config.defeat_text = "Equipo Eliminado"
	config.shows_leaderboards = false
	
	config.is_unlocked = true
	config.is_in_development = false
	
	GameModeManager.register_mode("team-ai", TeamAIMode, config)

# ==================== ⚔️ PVP AI MODE ====================

func _register_pvp_ai_mode() -> void:
	var config = GameModeConfig.new()
	
	config.mode_id = "pvp-ai"
	config.mode_name = "Competencia Interna"
	config.mode_subtitle = "PvP contra IA"
	config.mode_icon = "⚔️"
	config.mode_description = "Compite contra equipos controlados por IA en un enfrentamiento corporativo."
	
	var details: Array[String] = []
	details.append("Batallas 1v1 contra IA")
	details.append("Ranking competitivo")
	details.append("Recompensas exclusivas")
	config.mode_details = details
	
	config.mode_color = Color(0.8, 0.2, 0.2)
	config.is_recommended = false
	
	config.game_state_mode = GameModeConfig.GameStateMode.SOLO_PLAYER
	config.allows_ai_companions = true
	config.requires_ai_companions = false
	config.min_ai_companions = 0
	config.max_ai_companions = 1
	config.is_multiplayer = false
	config.requires_network = false
	
	var scene_flow: Array[String] = []
	scene_flow.append("character_selection")
	scene_flow.append("party_composition")
	scene_flow.append("game")
	config.scene_flow = scene_flow
	
	config.skip_character_selection = false
	config.skip_party_composition = false
	
	config.uses_round_system = true
	config.has_boss_round = false
	config.is_endless_mode = false
	config.custom_round_count = 3
	
	config.difficulty_multiplier = 1.2
	config.allows_enemy_spawning = true
	
	config.victory_on_rounds_complete = true
	config.victory_on_boss_defeated = false
	config.game_over_on_player_death = true
	config.allows_downed_revive = true
	
	config.round_prefix = "Ronda"
	config.victory_text = "¡Victoria en PvP!"
	config.defeat_text = "Derrota en PvP"
	config.shows_leaderboards = true
	
	config.is_unlocked = true
	config.is_in_development = false
	
	GameModeManager.register_mode("pvp-ai", PvPAIMode, config)

# ==================== ♾️ INFINITE MODE ====================

func _register_infinite_mode() -> void:
	var config = GameModeConfig.new()
	
	config.mode_id = "infinite"
	config.mode_name = "Overtime Infinito"
	config.mode_subtitle = "Modo Sin Fin"
	config.mode_icon = "♾️"
	config.mode_description = "¿Cuántas horas extra puedes sobrevivir? El trabajo nunca termina."
	
	var details: Array[String] = []
	details.append("Oleadas infinitas")
	details.append("Dificultad creciente")
	details.append("Leaderboards globales")
	config.mode_details = details
	
	config.mode_color = Color(0.6, 0.3, 0.8)
	config.is_recommended = false
	
	config.game_state_mode = GameModeConfig.GameStateMode.SOLO_PLAYER
	config.allows_ai_companions = true
	config.requires_ai_companions = false
	config.min_ai_companions = 0
	config.max_ai_companions = 2
	config.is_multiplayer = false
	config.requires_network = false
	
	var scene_flow: Array[String] = []
	scene_flow.append("character_selection")
	scene_flow.append("party_composition")
	scene_flow.append("game")
	config.scene_flow = scene_flow
	
	config.skip_character_selection = false
	config.skip_party_composition = false
	
	config.uses_round_system = false
	config.has_boss_round = false
	config.is_endless_mode = true
	
	config.difficulty_multiplier = 1.0
	config.allows_enemy_spawning = true
	
	config.victory_on_rounds_complete = false
	config.victory_on_boss_defeated = false
	config.game_over_on_player_death = true
	config.allows_downed_revive = true
	
	config.round_prefix = "Oleada"
	config.victory_text = ""
	config.defeat_text = "Overtime Terminado"
	config.shows_leaderboards = true
	
	config.is_unlocked = true
	config.is_in_development = false
	
	GameModeManager.register_mode("infinite", InfiniteMode, config)
