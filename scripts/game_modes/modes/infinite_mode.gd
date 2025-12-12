extends GameModeBase
class_name InfiniteMode

## 🎮 INFINITE MODE
## Overtime Infinito - Modo sin fin con oleadas infinitas

# ==================== ESTADO ESPECÍFICO ====================

var current_wave: int = 0
var enemies_killed_total: int = 0
var enemies_killed_this_wave: int = 0
var survival_time: float = 0.0
var highest_wave_reached: int = 0

# Escalado de dificultad
var base_difficulty: float = 1.0
var difficulty_per_wave: float = 0.15
var current_difficulty: float = 1.0

# Estadísticas para leaderboard
var personal_best_wave: int = 0
var personal_best_time: float = 0.0

# ==================== CONFIGURACIÓN ESPECÍFICA ====================

func _setup_game_state() -> void:
	super._setup_game_state()
	
	print("═══════════════════════════════════════")
	print("  ♾️ Infinite Mode Setup")
	print("═══════════════════════════════════════")
	
	# Configurar GameState
	if has_node("/root/GameState"):
		GameState.set_mode(GameState.GameMode.SOLO_PLAYER)
		print("  ✓ GameState: INFINITE (Solo or Team)")
	
	# Resetear estadísticas
	current_wave = 0
	enemies_killed_total = 0
	survival_time = 0.0
	current_difficulty = base_difficulty
	
	# Cargar personal best
	_load_personal_best()
	
	print("  ✓ Personal Best: Wave ", personal_best_wave)
	print("═══════════════════════════════════════")

func _configure_managers() -> void:
	super._configure_managers()
	
	# Configurar RoundManager para modo infinito
	var round_manager = _get_round_manager()
	if round_manager:
		# Desactivar sistema de rondas normal
		round_manager.total_rounds = 999999  # "Infinitas"
		round_manager.boss_round = 0  # Sin boss específico
		print("  ├─ Infinite waves enabled")
	
	# Configurar EnemySpawner
	var enemy_spawner = _get_enemy_spawner()
	if enemy_spawner:
		enemy_spawner.difficulty_multiplier = current_difficulty
		print("  └─ Starting difficulty: ", current_difficulty, "x")

func _apply_custom_rules() -> void:
	super._apply_custom_rules()
	
	# Reglas específicas del modo infinito
	print("  ├─ Endless waves")
	print("  ├─ Progressive difficulty")
	print("  └─ Leaderboard tracking")

# ==================== LÓGICA DE OLEADAS ====================

func start_next_wave() -> void:
	"""Iniciar la siguiente oleada"""
	current_wave += 1
	enemies_killed_this_wave = 0
	
	# Aumentar dificultad
	current_difficulty = base_difficulty + (current_wave * difficulty_per_wave)
	
	# Aplicar dificultad al spawner
	var enemy_spawner = _get_enemy_spawner()
	if enemy_spawner:
		enemy_spawner.difficulty_multiplier = current_difficulty
		
		# Aumentar spawn rate y max enemies
		if enemy_spawner.has_method("set_spawn_rate"):
			var new_rate = max(0.5, 2.0 - (current_wave * 0.05))
			enemy_spawner.set_spawn_rate(new_rate)
		
		if "max_enemies" in enemy_spawner:
			enemy_spawner.max_enemies = 10 + (current_wave * 2)
	
	print("🌊 Wave ", current_wave, " started!")
	print("  ├─ Difficulty: ", current_difficulty, "x")
	print("  └─ Survival time: ", int(survival_time), "s")
	
	# Actualizar record si es necesario
	if current_wave > highest_wave_reached:
		highest_wave_reached = current_wave

func on_wave_complete() -> void:
	"""Llamar cuando se completa una oleada"""
	print("✅ Wave ", current_wave, " completed!")
	print("  ├─ Enemies killed: ", enemies_killed_this_wave)
	print("  └─ Next wave in 5s...")
	
	# Breve descanso antes de la siguiente oleada
	await get_tree().create_timer(5.0).timeout
	
	if is_active:
		start_next_wave()

func on_enemy_killed() -> void:
	"""Llamar cada vez que se mata un enemigo"""
	enemies_killed_total += 1
	enemies_killed_this_wave += 1
	
	# Verificar si se completó la oleada
	# (esto podría basarse en un objetivo de kills o tiempo)
	if enemies_killed_this_wave >= _get_wave_kill_target():
		on_wave_complete()

func _get_wave_kill_target() -> int:
	"""Obtener objetivo de kills para la oleada actual"""
	# Escalar objetivo con la oleada
	return 10 + (current_wave * 5)

# ==================== CONDICIONES ESPECÍFICAS ====================

func check_victory_condition() -> bool:
	# En modo infinito NO HAY victoria, solo survival
	return false

func check_defeat_condition() -> bool:
	# Derrota si el jugador/equipo muere
	if config.game_over_on_player_death:
		var player = _get_local_player()
		if player and player.is_dead:
			# Verificar si hay aliados vivos
			var has_alive_allies = false
			
			if has_node("/root/AIPartyManager"):
				var ai_allies = AIPartyManager.get_ai_characters()
				for ai in ai_allies:
					if is_instance_valid(ai) and not ai.is_dead:
						has_alive_allies = true
						break
			
			return not has_alive_allies
	
	return false

# ==================== NAVEGACIÓN ====================

func get_next_scene() -> String:
	# Infinite mode: character_selection → (optional party_composition) → game
	if config.scene_flow.is_empty():
		push_error("InfiniteMode: No scene flow defined")
		return ""
	
	return config.scene_flow[0]

func should_show_party_composition() -> bool:
	# Infinite mode PERMITE compañeros IA
	return config.allows_ai_companions

func should_show_character_selection() -> bool:
	return true

# ==================== ESTADÍSTICAS Y LEADERBOARD ====================

func get_run_stats() -> Dictionary:
	"""Obtener estadísticas de la partida actual"""
	return {
		"current_wave": current_wave,
		"highest_wave": highest_wave_reached,
		"enemies_killed": enemies_killed_total,
		"survival_time": survival_time,
		"difficulty": current_difficulty,
		"is_new_record": current_wave > personal_best_wave
	}

func save_run_stats() -> void:
	"""Guardar estadísticas de la partida"""
	# Actualizar personal best
	if current_wave > personal_best_wave:
		personal_best_wave = current_wave
		personal_best_time = survival_time
		
		print("🏆 NEW PERSONAL BEST!")
		print("  └─ Wave: ", personal_best_wave)
		
		# Guardar en archivo
		_save_personal_best()

func _load_personal_best() -> void:
	"""Cargar record personal"""
	# TODO: Implementar carga desde archivo/config
	# Por ahora, valores por defecto
	personal_best_wave = 0
	personal_best_time = 0.0

func _save_personal_best() -> void:
	"""Guardar record personal"""
	# TODO: Implementar guardado en archivo/config
	pass

func get_leaderboard_entry() -> Dictionary:
	"""Obtener entrada para leaderboard"""
	return {
		"player_name": "Player",  # TODO: Obtener nombre real
		"wave": current_wave,
		"kills": enemies_killed_total,
		"time": survival_time,
		"difficulty": current_difficulty
	}

# ==================== EVENTOS ====================

func on_mode_start() -> void:
	super.on_mode_start()
	
	print("♾️ Starting Infinite Overtime...")
	print("  ├─ No end in sight")
	print("  ├─ Progressive difficulty")
	print("  ├─ Personal Best: Wave ", personal_best_wave)
	print("  └─ Good luck!")
	
	# Iniciar primera oleada
	await get_tree().create_timer(2.0).timeout
	start_next_wave()

func on_mode_complete() -> void:
	# En infinite mode, esto nunca se llama
	# (no hay condición de victoria)
	super.on_mode_complete()

func on_mode_fail() -> void:
	super.on_mode_fail()
	
	var stats = get_run_stats()
	
	print("☠️ Overtime Ended")
	print("═══════════════════════════════════════")
	print("  Final Stats:")
	print("  ├─ Waves Survived: ", stats.current_wave)
	print("  ├─ Enemies Eliminated: ", stats.enemies_killed)
	print("  ├─ Survival Time: ", int(stats.survival_time), "s")
	print("  ├─ Final Difficulty: ", stats.difficulty, "x")
	
	if stats.is_new_record:
		print("  └─ 🏆 NEW RECORD!")
	else:
		print("  └─ Record: Wave ", personal_best_wave)
	
	print("═══════════════════════════════════════")
	
	# Guardar estadísticas
	save_run_stats()

# ==================== PROCESS ====================

func process(delta: float) -> void:
	super.process(delta)
	
	if is_active:
		# Actualizar tiempo de supervivencia
		survival_time += delta
		
		# Monitorear estado
		_monitor_infinite_status()

func _monitor_infinite_status() -> void:
	"""Monitorear el estado del modo infinito"""
	# Verificar derrota
	if check_defeat_condition():
		on_mode_fail()
		return
	
	# Verificar si se completo objetivo de oleada
	# (esto normalmente se hace en on_enemy_killed, pero por si acaso)
	pass

# ==================== RECOMPENSAS Y POWER-UPS ====================

func should_spawn_powerup() -> bool:
	"""Determinar si debe aparecer un power-up"""
	# Cada 5 oleadas, garantizar power-up
	if current_wave % 5 == 0:
		return true
	
	# 10% de chance random cada oleada
	return randf() < 0.1

func get_powerup_rarity() -> String:
	"""Determinar rareza del power-up basado en oleada"""
	if current_wave >= 30:
		return "legendary"
	elif current_wave >= 20:
		return "epic"
	elif current_wave >= 10:
		return "rare"
	else:
		return "common"
