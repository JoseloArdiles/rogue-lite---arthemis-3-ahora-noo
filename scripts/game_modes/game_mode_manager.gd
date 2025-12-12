extends Node

## 🎮 GAME MODE MANAGER (Autoload)
## Gestiona el modo de juego activo y coordina su ejecución
## ✅ FIXED: Manejo correcto de modos como Nodes

# ==================== SEÑALES ====================

signal mode_changed(mode_id: String)
signal mode_registered(mode_id: String)

# ==================== ESTADO ====================

var registered_modes: Dictionary = {}  # {mode_id: GameModeBase}
var mode_configs: Dictionary = {}      # {mode_id: GameModeConfig}
var current_mode: GameModeBase = null
var current_mode_id: String = ""

# Contenedor para los modos en el árbol de escena
var modes_container: Node = null

# ==================== INICIALIZACIÓN ====================

func _ready() -> void:
	print("╔═══════════════════════════════════════╗")
	print("║  GameModeManager Initialized         ║")
	print("╚═══════════════════════════════════════╝")
	
	# Crear contenedor para modos
	modes_container = Node.new()
	modes_container.name = "ModesContainer"
	add_child(modes_container)
	
	# Registrar modos disponibles
	_register_default_modes()

func _process(delta: float) -> void:
	# Procesar modo activo
	if current_mode and current_mode.is_active:
		current_mode.process(delta)

# ==================== REGISTRO DE MODOS ====================

## Registrar un nuevo modo de juego
func register_mode(mode_id: String, mode_class: GDScript, config: GameModeConfig) -> void:
	if registered_modes.has(mode_id):
		push_warning("Mode already registered: ", mode_id)
		return
	
	if not config or not config.is_valid():
		push_error("Invalid config for mode: ", mode_id)
		return
	
	# Guardar config
	mode_configs[mode_id] = config
	
	# ✅ NUEVO: Crear instancia como Node y agregarla al contenedor
	var mode_instance: GameModeBase = mode_class.new(config)
	mode_instance.name = "Mode_" + mode_id
	modes_container.add_child(mode_instance)
	
	registered_modes[mode_id] = mode_instance
	
	mode_registered.emit(mode_id)
	print("✅ Registered mode: ", config.mode_name, " (", mode_id, ")")

## Cargar modos desde recursos
func _register_default_modes() -> void:
	# Solo registrar modos que existen
	# Los modos se registrarán cuando se implementen en FASE 2
	print("  ├─ Waiting for mode implementations...")
	print("  └─ Use register_mode() to add modes")

# ==================== ACTIVACIÓN DE MODO ====================

## Activar un modo de juego
func activate_mode(mode_id: String) -> bool:
	if not registered_modes.has(mode_id):
		push_error("Mode not registered: ", mode_id)
		return false
	
	var mode = registered_modes[mode_id] as GameModeBase
	var config = mode_configs[mode_id] as GameModeConfig
	
	# Verificar si se puede jugar
	if not config.can_be_played():
		push_warning("Mode cannot be played: ", mode_id)
		if not config.is_unlocked:
			print("  Reason: ", config.locked_message)
		elif config.is_in_development:
			print("  Reason: Mode is in development")
		return false
	
	# Desactivar modo anterior
	if current_mode:
		deactivate_current_mode()
	
	# Activar nuevo modo
	current_mode = mode
	current_mode_id = mode_id
	current_mode.on_mode_start()
	
	mode_changed.emit(mode_id)
	
	print("╔═══════════════════════════════════════╗")
	print("║  Mode Activated: ", config.mode_name)
	print("╚═══════════════════════════════════════╝")
	
	return true

## Desactivar modo actual
func deactivate_current_mode() -> void:
	if current_mode:
		current_mode.on_mode_complete()
		current_mode = null
		current_mode_id = ""

# ==================== NAVEGACIÓN ====================

## Obtener siguiente escena para el modo actual
func get_next_scene_for_mode() -> String:
	if not current_mode:
		push_error("No active mode")
		return ""
	
	return current_mode.get_next_scene()

## Verificar si debe mostrar party_composition
func should_show_party_composition() -> bool:
	if not current_mode:
		return false
	return current_mode.should_show_party_composition()

## Verificar si debe mostrar character_selection
func should_show_character_selection() -> bool:
	if not current_mode:
		return true
	return current_mode.should_show_character_selection()

# ==================== QUERIES ====================

## Obtener modo activo
func get_current_mode() -> GameModeBase:
	return current_mode

## Obtener ID del modo activo
func get_current_mode_id() -> String:
	return current_mode_id

## Obtener config del modo activo
func get_current_config() -> GameModeConfig:
	if current_mode_id.is_empty():
		return null
	return mode_configs.get(current_mode_id)

## Obtener todos los configs disponibles
func get_all_configs() -> Array[GameModeConfig]:
	var configs: Array[GameModeConfig] = []
	for config in mode_configs.values():
		configs.append(config)
	return configs

## Obtener configs desbloqueados
func get_unlocked_configs() -> Array[GameModeConfig]:
	var configs: Array[GameModeConfig] = []
	for config in mode_configs.values():
		if config.is_unlocked and not config.is_in_development:
			configs.append(config)
	return configs

## Verificar si un modo está registrado
func has_mode(mode_id: String) -> bool:
	return registered_modes.has(mode_id)

## Obtener config de un modo específico
func get_mode_config(mode_id: String) -> GameModeConfig:
	return mode_configs.get(mode_id)

# ==================== UTILIDADES ====================

## Resetear todo (llamar al volver al menú principal)
func reset() -> void:
	if current_mode:
		deactivate_current_mode()
	
	# No borrar modos registrados, solo resetear estado
	current_mode = null
	current_mode_id = ""
	
	print("🔄 GameModeManager reset")

## Verificar condiciones de victoria del modo actual
func check_victory() -> bool:
	if not current_mode:
		return false
	return current_mode.check_victory_condition()

## Verificar condiciones de derrota del modo actual
func check_defeat() -> bool:
	if not current_mode:
		return false
	return current_mode.check_defeat_condition()

# ==================== DEBUG ====================

func print_status() -> void:
	print("╔═══════════════════════════════════════╗")
	print("║  GameModeManager Status               ║")
	print("╠═══════════════════════════════════════╣")
	print("  Registered Modes: ", registered_modes.size())
	print("  Current Mode: ", current_mode_id if current_mode else "None")
	print("  Is Active: ", current_mode.is_active if current_mode else false)
	print("──────────────────────────────────────")
	print("  Available Modes:")
	for mode_id in mode_configs.keys():
		var config = mode_configs[mode_id] as GameModeConfig
		var status = "✅" if config.can_be_played() else "🔒"
		print("    ", status, " ", config.mode_name, " (", mode_id, ")")
	print("╚═══════════════════════════════════════╝")

func print_mode_details(mode_id: String) -> void:
	if not mode_configs.has(mode_id):
		print("Mode not found: ", mode_id)
		return
	
	var config = mode_configs[mode_id] as GameModeConfig
	
	print("╔═══════════════════════════════════════╗")
	print("║  Mode: ", config.mode_name)
	print("╠═══════════════════════════════════════╣")
	print("  ID: ", mode_id)
	print("  Subtitle: ", config.mode_subtitle)
	print("  Unlocked: ", config.is_unlocked)
	print("  In Dev: ", config.is_in_development)
	print("  Allows AI: ", config.allows_ai_companions)
	print("  Max AI: ", config.max_ai_companions)
	print("  Multiplayer: ", config.is_multiplayer)
	print("  Difficulty: ", config.difficulty_multiplier, "x")
	print("  Scene Flow: ", config.scene_flow)
	print("╚═══════════════════════════════════════╝")
