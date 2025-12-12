extends GameModeBase
class_name TeamAIMode

## 🎮 TEAM AI MODE
## Equipo Corporativo - El jugador forma un equipo con compañeros IA

# ==================== CONFIGURACIÓN ESPECÍFICA ====================

func _setup_game_state() -> void:
	super._setup_game_state()
	
	print("═══════════════════════════════════════")
	print("  👥 Team AI Mode Setup")
	print("═══════════════════════════════════════")
	
	# Configurar GameState como SOLO (pero con IA)
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.SOLO_PLAYER)
		print("  ✓ GameState: SOLO_PLAYER + AI")
	
	# NO limpiar composición de IA
	# El usuario la configurará en party_composition
	print("  ✓ AI Party: Ready for configuration")
	
	print("═══════════════════════════════════════")

func _configure_managers() -> void:
	super._configure_managers()
	
	# Verificar que AIPartyManager esté listo
	if has_node("/root/AIPartyManager"):
		print("  ├─ AIPartyManager ready")
		print("  └─ Companions will be configured in party_composition")

func _apply_custom_rules() -> void:
	super._apply_custom_rules()
	
	# Aplicar reglas específicas del modo team-ai
	var round_manager = _get_round_manager()
	if round_manager:
		print("  ├─ Round Manager configured for team play")
	
	# Configurar DownedSystem para permitir revivir entre compañeros
	var downed_system = _get_downed_system()
	if downed_system and config.allows_downed_revive:
		# En team mode, los compañeros IA pueden revivir al jugador
		if downed_system.config:
			downed_system.config.ai_revive_allies = true
			print("  └─ AI allies can revive player")

# ==================== VALIDACIÓN ====================

func validate_team_composition() -> bool:
	"""Verificar que la composición del equipo sea válida antes de iniciar"""
	if not has_node("/root/AIPartyManager"):
		return false
	
	var ai_count = AIPartyManager.get_total_ai_count()
	
	# Verificar límites
	if ai_count < config.min_ai_companions:
		push_warning("Not enough AI companions: ", ai_count, " < ", config.min_ai_companions)
		return false
	
	if ai_count > config.max_ai_companions:
		push_warning("Too many AI companions: ", ai_count, " > ", config.max_ai_companions)
		return false
	
	return true

# ==================== CONDICIONES ESPECÍFICAS ====================

func check_victory_condition() -> bool:
	# Victoria si completa todas las rondas + boss
	if config.victory_on_rounds_complete:
		var round_manager = _get_round_manager()
		if round_manager:
			var completed_normal = round_manager.get_rounds_completed() >= round_manager.total_rounds
			var boss_defeated = round_manager.current_round > round_manager.boss_round
			
			return completed_normal and boss_defeated
	
	return false

func check_defeat_condition() -> bool:
	# Derrota si el jugador muere Y no puede ser revivido
	if config.game_over_on_player_death:
		var player = _get_local_player()
		if not player:
			return false
		
		# Si está muerto permanentemente
		if player.is_dead:
			var downed_system = _get_downed_system()
			
			# Si está downed, verificar si hay aliados vivos para revivirlo
			if downed_system and downed_system.is_character_downed(player):
				# Verificar si hay compañeros IA vivos
				var ai_allies = _get_alive_ai_allies()
				if ai_allies.size() > 0:
					# Aún hay esperanza de revivir
					return false
			
			# Muerte permanente
			return true
	
	return false

# ==================== NAVEGACIÓN ====================

func get_next_scene() -> String:
	# Team AI mode: character_selection → party_composition → main
	if config.scene_flow.is_empty():
		push_error("TeamAIMode: No scene flow defined")
		return ""
	
	return config.scene_flow[0]

func should_show_party_composition() -> bool:
	# Team AI mode SIEMPRE muestra party composition
	return true

func should_show_character_selection() -> bool:
	# Team AI mode SÍ muestra character selection
	return true

# ==================== HELPERS ====================

func _get_downed_system() -> Node:
	var tree = Engine.get_main_loop() as SceneTree
	if tree:
		return tree.get_first_node_in_group("downed_system")
	return null

func _get_alive_ai_allies() -> Array[Character]:
	var alive_allies: Array[Character] = []
	
	if not has_node("/root/AIPartyManager"):
		return alive_allies
	
	var ai_characters = AIPartyManager.get_ai_characters()
	
	for character in ai_characters:
		if is_instance_valid(character) and not character.is_dead:
			alive_allies.append(character)
	
	return alive_allies

func get_team_stats() -> Dictionary:
	"""Obtener estadísticas del equipo completo"""
	var stats = {
		"player_alive": false,
		"ai_count": 0,
		"ai_alive": 0,
		"team_hp": 0,
		"team_max_hp": 0
	}
	
	# Player
	var player = _get_local_player()
	if player:
		stats.player_alive = not player.is_dead
		stats.team_hp += player.current_hp
		if player.combat_stats:
			stats.team_max_hp += player.combat_stats.max_hp
	
	# AI companions
	var ai_allies = _get_alive_ai_allies()
	stats.ai_count = AIPartyManager.get_total_ai_count()
	stats.ai_alive = ai_allies.size()
	
	for ai in ai_allies:
		stats.team_hp += ai.current_hp
		if ai.combat_stats:
			stats.team_max_hp += ai.combat_stats.max_hp
	
	return stats

# ==================== EVENTOS ====================

func on_mode_start() -> void:
	super.on_mode_start()
	
	print("👥 Starting Team Expedition...")
	print("  ├─ AI companions enabled")
	print("  ├─ Team synergies active")
	print("  └─ Cooperative gameplay")

func on_mode_complete() -> void:
	super.on_mode_complete()
	
	var team_stats = get_team_stats()
	
	print("✅ Team Expedition Completed!")
	print("  ├─ AI Companions: ", team_stats.ai_count)
	print("  ├─ Survivors: ", team_stats.ai_alive + (1 if team_stats.player_alive else 0))
	print("  └─ Team HP: ", team_stats.team_hp, "/", team_stats.team_max_hp)

func on_mode_fail() -> void:
	super.on_mode_fail()
	
	print("❌ Team Expedition Failed")
	
	var team_stats = get_team_stats()
	print("  └─ AI Survivors: ", team_stats.ai_alive, "/", team_stats.ai_count)

# ==================== PROCESS ====================

func process(delta: float) -> void:
	super.process(delta)
	
	# Monitorear estado del equipo cada frame
	if is_active:
		_monitor_team_status()

func _monitor_team_status() -> void:
	"""Monitorear el estado del equipo y reaccionar a cambios"""
	# Verificar si el jugador está downed y hay IA cerca
	var player = _get_local_player()
	if not player:
		return
	
	var downed_system = _get_downed_system()
	if downed_system and downed_system.is_character_downed(player):
		# Jugador downed, verificar si hay IA vivos
		var ai_allies = _get_alive_ai_allies()
		if ai_allies.is_empty():
			# No hay quien reviva, game over inminente
			print("⚠️ No AI allies left to revive player!")
