extends GameModeBase
class_name PvPAIMode

## 🎮 PVP AI MODE
## Competencia Interna - PvP contra equipos controlados por IA

# ==================== ESTADO ESPECÍFICO ====================

var player_team_score: int = 0
var ai_team_score: int = 0
var rounds_won_player: int = 0
var rounds_won_ai: int = 0
var best_of_rounds: int = 3  # Mejor de 3 rondas

# ==================== CONFIGURACIÓN ESPECÍFICA ====================

func _setup_game_state() -> void:
	super._setup_game_state()
	
	print("═══════════════════════════════════════")
	print("  ⚔️ PvP AI Mode Setup")
	print("═══════════════════════════════════════")
	
	# Configurar GameState como SOLO (pero con competencia)
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.SOLO_PLAYER)
		print("  ✓ GameState: PVP_AI")
	
	# Configurar equipos
	_setup_pvp_teams()
	
	# Resetear scores
	player_team_score = 0
	ai_team_score = 0
	rounds_won_player = 0
	rounds_won_ai = 0
	
	print("═══════════════════════════════════════")

func _setup_pvp_teams() -> void:
	"""Configurar equipos para PvP"""
	if not has_node("/root/AIPartyManager"):
		return
	
	# En PvP, el jugador puede tener 0-1 compañeros IA
	# El equipo enemigo tendrá composición espejo o balanceada
	print("  ├─ Player Team: 1 player + optional AI")
	print("  └─ Enemy Team: 2 AI opponents")

func _configure_managers() -> void:
	super._configure_managers()
	
	# Configurar EnemySpawner para modo PvP
	var enemy_spawner = _get_enemy_spawner()
	if enemy_spawner:
		# En PvP, los "enemigos" son el equipo contrario IA
		enemy_spawner.difficulty_multiplier = config.difficulty_multiplier
		print("  ├─ Enemy team configured")
	
	# Configurar RoundManager para sistema de puntos
	var round_manager = _get_round_manager()
	if round_manager:
		# Adaptar rounds para formato competitivo
		round_manager.total_rounds = best_of_rounds
		print("  └─ PvP rounds: Best of ", best_of_rounds)

func _apply_custom_rules() -> void:
	super._apply_custom_rules()
	
	# Reglas específicas de PvP
	print("  ├─ PvP Rules applied")
	print("  ├─ First to ", (best_of_rounds / 2.0) + 1, " wins")
	print("  └─ Sudden death if tied")

# ==================== LÓGICA DE PVP ====================

func on_player_team_elimination() -> void:
	"""Llamar cuando el equipo del jugador es eliminado"""
	ai_team_score += 1
	rounds_won_ai += 1
	
	print("💀 Player team eliminated!")
	print("  Score: Player ", rounds_won_player, " - ", rounds_won_ai, " AI")
	
	if _check_match_winner():
		on_mode_fail()
	else:
		_start_next_pvp_round()

func on_ai_team_elimination() -> void:
	"""Llamar cuando el equipo IA es eliminado"""
	player_team_score += 1
	rounds_won_player += 1
	
	print("🎉 AI team eliminated!")
	print("  Score: Player ", rounds_won_player, " - ", rounds_won_ai, " AI")
	
	if _check_match_winner():
		on_mode_complete()
	else:
		_start_next_pvp_round()

func _check_match_winner() -> bool:
	"""Verificar si hay un ganador del match completo"""
	var rounds_to_win = (best_of_rounds / 2.0) + 1
	
	if rounds_won_player >= rounds_to_win:
		print("🏆 PLAYER WINS THE MATCH!")
		return true
	
	if rounds_won_ai >= rounds_to_win:
		print("😢 AI WINS THE MATCH!")
		return true
	
	return false

func _start_next_pvp_round() -> void:
	"""Iniciar siguiente ronda de PvP"""
	print("⏭️ Starting next PvP round...")
	print("  Round ", rounds_won_player + rounds_won_ai + 1, " of ", best_of_rounds)
	
	# Resetear posiciones
	_reset_teams_positions()
	
	# Revivir equipos
	_revive_all_characters()

func _reset_teams_positions() -> void:
	"""Resetear posiciones de ambos equipos"""
	# TODO: Implementar reposicionamiento de equipos
	pass

func _revive_all_characters() -> void:
	"""Revivir todos los personajes para la siguiente ronda"""
	var all_characters = CharacterSpawner.get_all_characters()
	
	for character in all_characters:
		if is_instance_valid(character):
			character.current_hp = character.combat_stats.max_hp
			character.is_dead = false
			
			# Volver a estado Idle
			if character.state_machine and character.state_machine.states.has("Idle"):
				character.state_machine.set_state(character.state_machine.states.Idle)

# ==================== CONDICIONES ESPECÍFICAS ====================

func check_victory_condition() -> bool:
	# Victoria si gana el número requerido de rondas
	var rounds_to_win = (best_of_rounds / 2.0) + 1
	return rounds_won_player >= rounds_to_win

func check_defeat_condition() -> bool:
	# Derrota si el equipo IA gana el número requerido de rondas
	var rounds_to_win = (best_of_rounds / 2.0) + 1
	return rounds_won_ai >= rounds_to_win

# ==================== NAVEGACIÓN ====================

func get_next_scene() -> String:
	if config.scene_flow.is_empty():
		push_error("PvPAIMode: No scene flow defined")
		return ""
	
	return config.scene_flow[0]

func should_show_party_composition() -> bool:
	# PvP AI permite OPCIONALMENTE 1 compañero IA
	return config.allows_ai_companions

func should_show_character_selection() -> bool:
	return true

# ==================== ESTADÍSTICAS ====================

func get_match_stats() -> Dictionary:
	return {
		"player_score": player_team_score,
		"ai_score": ai_team_score,
		"rounds_won_player": rounds_won_player,
		"rounds_won_ai": rounds_won_ai,
		"current_round": rounds_won_player + rounds_won_ai + 1,
		"total_rounds": best_of_rounds
	}

# ==================== EVENTOS ====================

func on_mode_start() -> void:
	super.on_mode_start()
	
	print("⚔️ Starting PvP Competition...")
	print("  ├─ Best of ", best_of_rounds, " rounds")
	print("  ├─ Competitive difficulty")
	print("  └─ Rankings active")

func on_mode_complete() -> void:
	super.on_mode_complete()
	
	var stats = get_match_stats()
	
	print("🏆 PvP Competition Won!")
	print("  ├─ Final Score: ", stats.rounds_won_player, "-", stats.rounds_won_ai)
	print("  └─ Victory points: ", stats.player_score)

func on_mode_fail() -> void:
	super.on_mode_fail()
	
	var stats = get_match_stats()
	
	print("💔 PvP Competition Lost")
	print("  ├─ Final Score: ", stats.rounds_won_player, "-", stats.rounds_won_ai)
	print("  └─ Better luck next time!")

# ==================== PROCESS ====================

func process(delta: float) -> void:
	super.process(delta)
	
	if is_active:
		_monitor_teams_status()

func _monitor_teams_status() -> void:
	"""Monitorear estado de ambos equipos"""
	# Verificar si el equipo del jugador fue eliminado
	if _is_player_team_eliminated():
		on_player_team_elimination()
	
	# Verificar si el equipo IA fue eliminado
	if _is_ai_team_eliminated():
		on_ai_team_elimination()

func _is_player_team_eliminated() -> bool:
	"""Verificar si todos los miembros del equipo del jugador están muertos"""
	var player = _get_local_player()
	if not player or player.is_dead:
		# Verificar compañeros IA del jugador si los tiene
		var player_allies = _get_player_allies()
		for ally in player_allies:
			if is_instance_valid(ally) and not ally.is_dead:
				return false  # Aún hay aliados vivos
		
		return true  # Todos muertos
	
	return false

func _is_ai_team_eliminated() -> bool:
	"""Verificar si todos los miembros del equipo IA están muertos"""
	var ai_enemies = _get_ai_enemies()
	
	for enemy in ai_enemies:
		if is_instance_valid(enemy) and not enemy.is_dead:
			return false  # Aún hay enemigos vivos
	
	return true  # Todos muertos

func _get_player_allies() -> Array[Character]:
	"""Obtener aliados IA del jugador"""
	var allies: Array[Character] = []
	
	if has_node("/root/AIPartyManager"):
		allies = AIPartyManager.get_ai_characters()
	
	return allies

func _get_ai_enemies() -> Array:
	"""Obtener enemigos IA del equipo contrario"""
	var enemies = get_tree().get_nodes_in_group("enemies")
	return enemies
