extends GameModeBase
class_name SoloMode

## 🎮 SOLO MODE
## Expedición Individual - El jugador enfrenta los desafíos solo

# ==================== CONFIGURACIÓN ESPECÍFICA ====================

func _setup_game_state() -> void:
	super._setup_game_state()
	
	print("═══════════════════════════════════════")
	print("  🎮 Solo Mode Setup")
	print("═══════════════════════════════════════")
	
	# Configurar GameState como SOLO
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.SOLO_PLAYER)
		print("  ✓ GameState: SOLO_PLAYER")
	
	# CRÍTICO: Limpiar composición de IA
	if has_node("/root/AIPartyManager"):
		AIPartyManager.reset_composition()
		print("  ✓ AI Party: CLEARED (solo mode)")
	
	print("═══════════════════════════════════════")

func _configure_managers() -> void:
	super._configure_managers()
	
	# Solo mode no necesita configuración adicional de managers
	# El jugador va solo, sin IA
	pass

func _apply_custom_rules() -> void:
	super._apply_custom_rules()
	
	# Aplicar reglas específicas del modo solo
	var round_manager = _get_round_manager()
	if round_manager:
		# Solo mode usa configuración estándar
		print("  ├─ Round Manager configured for solo play")
	
	# Configurar DownedSystem para permitir revivir
	var downed_system = _get_downed_system()
	if downed_system and config.allows_downed_revive:
		# En solo, el jugador puede ser derribado pero no hay quien lo reviva
		# (a menos que agreguemos mecánica de auto-revivir)
		print("  └─ Downed system enabled (no allies to revive)")

# ==================== CONDICIONES ESPECÍFICAS ====================

func check_victory_condition() -> bool:
	# Victoria si completa todas las rondas + boss
	if config.victory_on_rounds_complete:
		var round_manager = _get_round_manager()
		if round_manager:
			# Verificar que completó rondas normales Y boss
			var completed_normal = round_manager.get_rounds_completed() >= round_manager.total_rounds
			var boss_defeated = round_manager.current_round > round_manager.boss_round
			
			return completed_normal and boss_defeated
	
	return false

func check_defeat_condition() -> bool:
	# Derrota si el jugador muere (no hay revivir en solo)
	if config.game_over_on_player_death:
		var player = _get_local_player()
		if player:
			# Verificar si está muerto (no solo downed)
			if player.is_dead:
				# Verificar que no esté en estado downed recuperable
				var downed_system = _get_downed_system()
				if downed_system and downed_system.is_character_downed(player):
					# Está downed pero aún no muerto permanentemente
					return false
				
				return true
	
	return false

# ==================== NAVEGACIÓN ====================

func get_next_scene() -> String:
	# Solo mode: character_selection → main
	# No pasa por party_composition
	
	if config.scene_flow.is_empty():
		push_error("SoloMode: No scene flow defined")
		return ""
	
	return config.scene_flow[0]

func should_show_party_composition() -> bool:
	# Solo mode NUNCA muestra party composition
	return false

func should_show_character_selection() -> bool:
	# Solo mode SÍ muestra character selection
	return true

# ==================== HELPERS ====================

func _get_downed_system() -> Node:
	var tree = Engine.get_main_loop() as SceneTree
	if tree:
		return tree.get_first_node_in_group("downed_system")
	return null

# ==================== EVENTOS ====================

func on_mode_start() -> void:
	super.on_mode_start()
	
	# Mensaje de inicio
	print("🎮 Starting Solo Expedition...")
	print("  ├─ No companions")
	print("  ├─ Standard difficulty")
	print("  └─ Full progression available")

func on_mode_complete() -> void:
	super.on_mode_complete()
	
	print("✅ Solo Expedition Completed!")
	# Aquí podrías agregar estadísticas, desbloqueos, etc.

func on_mode_fail() -> void:
	super.on_mode_fail()
	
	print("❌ Solo Expedition Failed")
	# Aquí podrías guardar estadísticas de intento fallido
