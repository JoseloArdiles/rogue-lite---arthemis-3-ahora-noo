extends Node
class_name GameModeBase

## 🎮 GAME MODE BASE
## Clase abstracta para implementar modos de juego
## ✅ FIXED: Cambiado de RefCounted a Node para acceso a get_tree() y multiplayer

# ==================== SEÑALES ====================

signal mode_started()
signal mode_completed()
signal mode_failed()

# ==================== CONFIGURACIÓN ====================

var config: GameModeConfig
var is_active: bool = false

# ==================== CONSTRUCTOR ====================

func _init(mode_config: GameModeConfig = null) -> void:
	if mode_config:
		config = mode_config
		
		if not config or not config.is_valid():
			push_error("GameModeBase: Invalid config provided")

# ==================== CICLO DE VIDA ====================

## Llamado cuando el modo inicia
func on_mode_start() -> void:
	if not config or not config.can_be_played():
		push_error("Cannot start mode: ", config.mode_id if config else "NO_CONFIG")
		return
	
	is_active = true
	_setup_game_state()
	_configure_managers()
	_apply_custom_rules()
	
	mode_started.emit()
	print("🎮 Mode started: ", config.mode_name)

## Llamado cuando el modo termina exitosamente
func on_mode_complete() -> void:
	is_active = false
	_cleanup()
	mode_completed.emit()
	print("✅ Mode completed: ", config.mode_name)

## Llamado cuando el modo falla
func on_mode_fail() -> void:
	is_active = false
	_cleanup()
	mode_failed.emit()
	print("❌ Mode failed: ", config.mode_name)

## Llamado cada frame mientras el modo está activo
func process(_delta: float) -> void:
	pass

# ==================== MÉTODOS ABSTRACTOS (OVERRIDE EN SUBCLASES) ====================

## Configurar estado inicial del modo
func _setup_game_state() -> void:
	# Configurar GameState
	if has_node("/root/GameState"):
		match config.game_state_mode:
			GameModeConfig.GameStateMode.SOLO_PLAYER:
				GameState.set_mode(GameState.GameMode.SOLO_PLAYER)
			GameModeConfig.GameStateMode.MULTIPLAYER:
				GameState.set_mode(GameState.GameMode.MULTIPLAYER)
	
	# Configurar AIPartyManager
	if has_node("/root/AIPartyManager"):
		AIPartyManager.reset_composition()

## Configurar managers del juego
func _configure_managers() -> void:
	# Override en subclases para configuración específica
	pass

## Aplicar reglas personalizadas
func _apply_custom_rules() -> void:
	# Aplicar duración de rondas personalizada
	if config.custom_round_duration > 0:
		var round_manager = _get_round_manager()
		if round_manager:
			round_manager.round_duration = config.custom_round_duration
	
	# Aplicar número de rondas personalizado
	if config.custom_round_count > 0:
		var round_manager = _get_round_manager()
		if round_manager:
			round_manager.total_rounds = config.custom_round_count
	
	# Configurar sistema de enemigos
	if config.allows_enemy_spawning:
		var enemy_spawner = _get_enemy_spawner()
		if enemy_spawner:
			enemy_spawner.difficulty_multiplier = config.difficulty_multiplier

## Limpiar estado al terminar
func _cleanup() -> void:
	# Override en subclases si necesitan limpieza específica
	pass

# ==================== NAVEGACIÓN ====================

## Obtener siguiente escena en el flujo
func get_next_scene() -> String:
	if config.scene_flow.is_empty():
		push_error("Mode has no scene flow defined")
		return ""
	
	return config.scene_flow[0]

## Verificar si debe ir a party_composition
func should_show_party_composition() -> bool:
	return config.should_show_party_composition()

## Verificar si debe ir a character_selection
func should_show_character_selection() -> bool:
	return not config.skip_character_selection

# ==================== CONDICIONES DE VICTORIA/DERROTA ====================

## Verificar si el jugador ganó
func check_victory_condition() -> bool:
	# Override en subclases para lógica específica
	if config.victory_on_rounds_complete:
		var round_manager = _get_round_manager()
		if round_manager:
			return round_manager.get_rounds_completed() >= round_manager.total_rounds
	
	return false

## Verificar si el jugador perdió
func check_defeat_condition() -> bool:
	# Override en subclases para lógica específica
	if config.game_over_on_player_death:
		var player = _get_local_player()
		if player and player.is_dead:
			return true
	
	return false

# ==================== HELPERS ====================

func _get_round_manager() -> RoundManager:
	return get_tree().get_first_node_in_group("round_manager") as RoundManager

func _get_enemy_spawner() -> Node:
	return get_tree().get_first_node_in_group("enemy_spawner")

func _get_local_player() -> Character:
	if has_node("/root/CharacterSpawner"):
		var spawner = get_node("/root/CharacterSpawner")
		if spawner and spawner.has_method("get_local_character"):
			return spawner.get_local_character()
	return null

# ==================== DEBUG ====================

func print_status() -> void:
	print("╔═══════════════════════════════════════╗")
	print("Mode: ", config.mode_name, " (", config.mode_id, ")")
	print("Active: ", is_active)
	print("Allows AI: ", config.allows_ai_companions)
	print("Is Multiplayer: ", config.is_multiplayer)
	print("Difficulty: ", config.difficulty_multiplier, "x")
	print("╚═══════════════════════════════════════╝")
