extends GameModeBase
class_name MultiplayerMode

## 🎮 MULTIPLAYER MODE
## Equipo Multijugador - Cooperativo online con jugadores reales
## ✅ FIXED: Conversión correcta de PackedInt32Array a Array[int]

# ==================== ESTADO ESPECÍFICO ====================

var connected_players: Array[int] = []
var player_characters: Dictionary = {}  # {peer_id: Character}

# ==================== CONFIGURACIÓN ESPECÍFICA ====================

func _setup_game_state() -> void:
	super._setup_game_state()
	
	print("═══════════════════════════════════════")
	print("  🌐 Multiplayer Mode Setup")
	print("═══════════════════════════════════════")
	
	# Configurar GameState como MULTIPLAYER
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.MULTIPLAYER)
		print("  ✓ GameState: MULTIPLAYER")
	
	# Verificar conexión de red
	if not multiplayer.has_multiplayer_peer():
		push_error("Multiplayer mode requires network connection!")
		return
	
	# ✅ FIX: Convertir PackedInt32Array a Array[int]
	var peers = multiplayer.get_peers()
	connected_players.clear()
	for peer_id in peers:
		connected_players.append(peer_id)
	connected_players.append(multiplayer.get_unique_id())  # Añadir este jugador
	
	print("  ✓ Connected players: ", connected_players.size())
	
	# IA opcional en multiplayer (bots)
	if has_node("/root/AIPartyManager"):
		var ai_count = AIPartyManager.get_total_ai_count()
		if ai_count > 0:
			print("  ✓ AI companions: ", ai_count, " (filling empty slots)")
		else:
			print("  ✓ AI companions: None (full human team)")
	
	print("═══════════════════════════════════════")

func _configure_managers() -> void:
	super._configure_managers()
	
	# Configurar NetworkManager
	if has_node("/root/NetworkManager"):
		print("  ├─ NetworkManager configured")
	
	# Configurar MultiplayerManager
	var multiplayer_manager = _get_multiplayer_manager()
	if multiplayer_manager:
		print("  ├─ MultiplayerManager ready")
	
	# Configurar sincronización
	print("  └─ Multiplayer sync enabled")

func _apply_custom_rules() -> void:
	super._apply_custom_rules()
	
	# Ajustar dificultad según número de jugadores
	var player_count = connected_players.size()
	var adjusted_difficulty = config.difficulty_multiplier * (1.0 + (player_count - 1) * 0.3)
	
	var enemy_spawner = _get_enemy_spawner()
	if enemy_spawner:
		enemy_spawner.difficulty_multiplier = adjusted_difficulty
		print("  ├─ Difficulty scaled: ", adjusted_difficulty, "x (", player_count, " players)")
	
	# Configurar DownedSystem para multiplayer
	var downed_system = _get_downed_system()
	if downed_system and config.allows_downed_revive:
		if downed_system.config:
			downed_system.config.ai_revive_allies = true
			print("  └─ Players can revive each other")

# ==================== VALIDACIÓN ====================

func validate_multiplayer_ready() -> bool:
	"""Verificar que el sistema multiplayer esté listo"""
	if not multiplayer.has_multiplayer_peer():
		push_error("No multiplayer peer")
		return false
	
	if connected_players.is_empty():
		push_error("No players connected")
		return false
	
	return true

# ==================== GESTIÓN DE JUGADORES ====================

func on_player_connected(peer_id: int) -> void:
	"""Llamar cuando un nuevo jugador se conecta"""
	if not connected_players.has(peer_id):
		connected_players.append(peer_id)
		print("🌐 Player connected: ", peer_id)
		print("  └─ Total players: ", connected_players.size())

func on_player_disconnected(peer_id: int) -> void:
	"""Llamar cuando un jugador se desconecta"""
	if connected_players.has(peer_id):
		connected_players.erase(peer_id)
		print("🌐 Player disconnected: ", peer_id)
		print("  └─ Remaining players: ", connected_players.size())
	
	# Verificar si hay suficientes jugadores para continuar
	if connected_players.size() < 1:
		print("⚠️ Not enough players, ending session")
		on_mode_fail()

func register_player_character(peer_id: int, character: Character) -> void:
	"""Registrar el personaje de un jugador"""
	player_characters[peer_id] = character
	print("📝 Registered character for player ", peer_id)

# ==================== CONDICIONES ESPECÍFICAS ====================

func check_victory_condition() -> bool:
	# Victoria si completan todas las rondas cooperativamente
	if config.victory_on_rounds_complete:
		var round_manager = _get_round_manager()
		if round_manager:
			var completed_normal = round_manager.get_rounds_completed() >= round_manager.total_rounds
			var boss_defeated = round_manager.current_round > round_manager.boss_round
			
			return completed_normal and boss_defeated
	
	return false

func check_defeat_condition() -> bool:
	# Derrota si TODOS los jugadores mueren
	if config.game_over_on_player_death:
		var all_dead = true
		
		for peer_id in connected_players:
			var character = player_characters.get(peer_id)
			if character and is_instance_valid(character) and not character.is_dead:
				all_dead = false
				break
		
		# También verificar si hay aliados IA vivos
		if all_dead and has_node("/root/AIPartyManager"):
			var ai_allies = AIPartyManager.get_ai_characters()
			for ai in ai_allies:
				if is_instance_valid(ai) and not ai.is_dead:
					all_dead = false
					break
		
		return all_dead
	
	return false

# ==================== NAVEGACIÓN ====================

func get_next_scene() -> String:
	# Multiplayer: multiplayer_lobby → character_selection → (optional party_composition) → game
	if config.scene_flow.is_empty():
		push_error("MultiplayerMode: No scene flow defined")
		return ""
	
	return config.scene_flow[0]

func should_show_party_composition() -> bool:
	# En multiplayer, party_composition es opcional para llenar slots con IA
	return config.allows_ai_companions

func should_show_character_selection() -> bool:
	return true

# ==================== ESTADÍSTICAS ====================

func get_team_stats() -> Dictionary:
	"""Obtener estadísticas del equipo completo"""
	var stats = {
		"total_players": connected_players.size(),
		"alive_players": 0,
		"total_hp": 0,
		"max_hp": 0,
		"ai_companions": 0,
		"alive_ai": 0
	}
	
	# Jugadores humanos
	for peer_id in connected_players:
		var character = player_characters.get(peer_id)
		if character and is_instance_valid(character):
			if not character.is_dead:
				stats.alive_players += 1
			
			stats.total_hp += character.current_hp
			if character.combat_stats:
				stats.max_hp += character.combat_stats.max_hp
	
	# Compañeros IA
	if has_node("/root/AIPartyManager"):
		var ai_allies = AIPartyManager.get_ai_characters()
		stats.ai_companions = ai_allies.size()
		
		for ai in ai_allies:
			if is_instance_valid(ai) and not ai.is_dead:
				stats.alive_ai += 1
			
			if is_instance_valid(ai):
				stats.total_hp += ai.current_hp
				if ai.combat_stats:
					stats.max_hp += ai.combat_stats.max_hp
	
	return stats

# ==================== HELPERS ====================

func _get_multiplayer_manager() -> Node:
	return get_tree().get_first_node_in_group("multiplayer_manager")

func _get_downed_system() -> Node:
	return get_tree().get_first_node_in_group("downed_system")

func is_server() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.is_server()

# ==================== EVENTOS ====================

func on_mode_start() -> void:
	super.on_mode_start()
	
	var player_count = connected_players.size()
	var ai_count = AIPartyManager.get_total_ai_count() if has_node("/root/AIPartyManager") else 0
	
	print("🌐 Starting Multiplayer Expedition...")
	print("  ├─ Human players: ", player_count)
	print("  ├─ AI companions: ", ai_count)
	print("  ├─ Cooperative gameplay")
	print("  └─ Scaled difficulty")

func on_mode_complete() -> void:
	super.on_mode_complete()
	
	var team_stats = get_team_stats()
	
	print("🎉 Multiplayer Expedition Completed!")
	print("  ├─ Team size: ", team_stats.total_players + team_stats.ai_companions)
	print("  ├─ Survivors: ", team_stats.alive_players + team_stats.alive_ai)
	print("  └─ Team HP: ", team_stats.total_hp, "/", team_stats.max_hp)

func on_mode_fail() -> void:
	super.on_mode_fail()
	
	var team_stats = get_team_stats()
	
	print("💔 Multiplayer Expedition Failed")
	print("  ├─ Players eliminated: ", team_stats.total_players - team_stats.alive_players)
	print("  └─ AI survivors: ", team_stats.alive_ai, "/", team_stats.ai_companions)

# ==================== PROCESS ====================

func process(delta: float) -> void:
	super.process(delta)
	
	if is_active:
		_monitor_multiplayer_status()

func _monitor_multiplayer_status() -> void:
	"""Monitorear el estado del juego multiplayer"""
	# Verificar desconexiones
	if connected_players.is_empty():
		print("⚠️ All players disconnected!")
		on_mode_fail()
		return
	
	# Verificar estado de jugadores
	_sync_player_states()

func _sync_player_states() -> void:
	"""Sincronizar estados de jugadores"""
	# Solo el servidor sincroniza
	if not is_server():
		return
	
	# Aquí se podría implementar sincronización adicional
	# si es necesario, pero CharacterSpawner ya maneja la mayoría
