extends Node

## 🎮 CHARACTER SPAWNER - SINCRONIZADO PARA MULTIPLAYER
## ✅ CORREGIDO: Sin call_local, servidor authoritative

# ==================== SEÑALES ====================

signal character_spawn_started(character_id: String)
signal character_spawned(character: Character, character_id: String)
signal character_ready(character: Character, character_id: String)
signal character_fully_initialized(character: Character, character_id: String)
signal all_characters_spawned()

# ==================== CONFIGURACIÓN ====================

@export var initialization_delay: float = 0.1
@export var verbose_logging: bool = true
@export var spawn_effects_config: SpawnEffectsConfig

# ==================== ESTADO ====================

class SpawnRequest:
	var character_type: PlayerManager.CharacterType
	var spawn_position: Vector2
	var character_id: String
	var is_ai: bool
	var is_local: bool
	var peer_id: int
	var callback: Callable
	
	func _init(
		p_type: PlayerManager.CharacterType,
		p_pos: Vector2,
		p_id: String,
		p_is_ai: bool = false,
		p_is_local: bool = true,
		p_peer_id: int = 1,
		p_callback: Callable = Callable()
	):
		character_type = p_type
		spawn_position = p_pos
		character_id = p_id
		is_ai = p_is_ai
		is_local = p_is_local
		peer_id = p_peer_id
		callback = p_callback

var spawned_characters: Dictionary = {}  # {character_id: Character}
var spawn_parent: Node = null
var total_expected_spawns: int = 0
var completed_spawns: int = 0
var spawn_effect_manager: SpawnEffectManager = null

# ==================== SETUP ====================

func _ready() -> void:
	_log("CharacterSpawner initialized")
	
	# Crear gestor de efectos
	spawn_effect_manager = SpawnEffectManager.new()
	add_child(spawn_effect_manager)
	
	# Cargar configuración por defecto si no existe
	if not spawn_effects_config:
		spawn_effects_config = _load_default_spawn_config()
		_log("  └─ Loaded default spawn effects config")
	
	# Conectar a señales de multiplayer
	if multiplayer.has_multiplayer_peer():
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func _load_default_spawn_config() -> SpawnEffectsConfig:
	var config_path = "res://resources/default_spawn_effects.tres"
	
	if ResourceLoader.exists(config_path):
		return load(config_path)
	else:
		var config = SpawnEffectsConfig.new()
		config.entry_effect = SpawnEffectsConfig.EntryEffect.PORTAL_MAGICO
		config.shield_effect = SpawnEffectsConfig.ShieldEffect.ESCUDO_HEXAGONAL
		return config

func set_spawn_parent(parent: Node) -> void:
	spawn_parent = parent
	_log("Spawn parent set: " + parent.name)

func _auto_setup_spawn_parent() -> void:
	var main_scene = get_tree().current_scene
	
	if main_scene:
		spawn_parent = main_scene
		_log("  └─ ✅ Auto-configured spawn_parent: " + main_scene.name)
	else:
		push_error("  └─ ❌ Could not find main scene for spawn_parent!")

# ==================== 🎯 API PRINCIPAL ====================

func spawn_local_player(
	character_type: PlayerManager.CharacterType,
	spawn_pos: Vector2,
	callback: Callable = Callable()
) -> Character:
	var character_id = "Player"
	
	if multiplayer.has_multiplayer_peer():
		character_id = str(multiplayer.get_unique_id())
	
	var request = SpawnRequest.new(
		character_type,
		spawn_pos,
		character_id,
		false,  # no es IA
		true,   # es local
		multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1,
		callback
	)
	
	_log("🎮 Queueing local player spawn: " + character_id)
	return await _spawn_character_immediate(request)

func spawn_ai_character(
	character_type: PlayerManager.CharacterType,
	spawn_pos: Vector2,
	ai_id: String,
	callback: Callable = Callable()
) -> Character:
	var request = SpawnRequest.new(
		character_type,
		spawn_pos,
		ai_id,
		true,   # es IA
		true,   # es "local" (controlado por este cliente/servidor)
		1,      # peer_id irrelevante para IA
		callback
	)
	
	_log("🤖 Queueing AI character spawn: " + ai_id)
	return await _spawn_character_immediate(request)

func spawn_remote_player(
	character_type: PlayerManager.CharacterType,
	spawn_pos: Vector2,
	peer_id: int,
	callback: Callable = Callable()
) -> Character:
	var character_id = str(peer_id)
	
	var request = SpawnRequest.new(
		character_type,
		spawn_pos,
		character_id,
		false,  # no es IA
		false,  # no es local
		peer_id,
		callback
	)
	
	_log("📡 Queueing remote player spawn: " + character_id)
	return await _spawn_character_immediate(request)

func spawn_ai_party(
	composition: Dictionary,
	base_spawn_pos: Vector2,
	callback: Callable = Callable()
) -> Array[Character]:
	_log("👥 Spawning AI party...")
	
	var characters: Array[Character] = []
	var spawn_offset = Vector2.ZERO
	var ai_index = 0
	
	# Knight
	for i in range(composition.get("knight", 0)):
		var char_type = PlayerManager.CharacterType.KNIGHT
		var pos = base_spawn_pos + spawn_offset
		var ai_id = "AI_Knight_" + str(ai_index)
		
		var character = await spawn_ai_character(char_type, pos, ai_id)
		if character:
			characters.append(character)
		
		spawn_offset += Vector2(100, 0)
		ai_index += 1
	
	# Archer
	for i in range(composition.get("archer", 0)):
		var char_type = PlayerManager.CharacterType.ARCHER
		var pos = base_spawn_pos + spawn_offset
		var ai_id = "AI_Archer_" + str(ai_index)
		
		var character = await spawn_ai_character(char_type, pos, ai_id)
		if character:
			characters.append(character)
		
		spawn_offset += Vector2(100, 0)
		ai_index += 1
	
	# Cleric
	for i in range(composition.get("cleric", 0)):
		var char_type = PlayerManager.CharacterType.CLERIC
		var pos = base_spawn_pos + spawn_offset
		var ai_id = "AI_Cleric_" + str(ai_index)
		
		var character = await spawn_ai_character(char_type, pos, ai_id)
		if character:
			characters.append(character)
		
		spawn_offset += Vector2(100, 0)
		ai_index += 1
	
	_log("✅ AI party spawned: " + str(characters.size()) + " characters")
	
	if callback.is_valid():
		callback.call(characters)
	
	return characters

# ==================== 🔧 SPAWN INTERNO ====================

func _spawn_character_immediate(request: SpawnRequest) -> Character:
	if not spawn_parent:
		push_error("CharacterSpawner: No spawn parent set!")
		return null
	
	character_spawn_started.emit(request.character_id)
	
	# 🆕 FASE 0: Si es servidor, sincronizar ANTES de spawnear
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_log("  📡 [SERVER] Syncing spawn to all clients...")
		# ✅ SIN call_local - solo envía a clientes
		_sync_character_spawn_to_clients(
			request.character_type,
			request.spawn_position,
			request.character_id,
			request.is_ai,
			request.peer_id
		)
	
	# FASE 1: Instanciar escena
	var character = _instantiate_character(request)
	if not character:
		push_error("Failed to instantiate character: " + request.character_id)
		return null
	
	# FASE 2: Configurar propiedades ANTES de agregar al árbol
	_configure_character_pre_tree(character, request)
	
	# FASE 3: Agregar al árbol
	spawn_parent.add_child(character, true)
	_log("  ├─ Added to tree: " + character.name)
	
	# Esperar a que el personaje esté completamente en el árbol
	if not character.is_inside_tree():
		await character.tree_entered
	
	character_spawned.emit(character, request.character_id)
	
	# FASE 4: Configuración post-tree
	await _configure_character_post_tree(character, request)
	
	# FASE 5: Inicialización de IA (si aplica)
	if request.is_ai:
		await _initialize_ai_controller(character, request)
	
	# FASE 6: EFECTOS DE SPAWN
	if spawn_effects_config and spawn_effect_manager:
		_log("  ├─ Playing spawn effects...")
		spawn_effect_manager.play_spawn_effects(character, spawn_effects_config)
	
	# Registrar
	spawned_characters[request.character_id] = character
	completed_spawns += 1
	
	_log("✅ Character fully initialized: " + request.character_id)
	character_fully_initialized.emit(character, request.character_id)
	
	# Callback personalizado
	if request.callback.is_valid():
		request.callback.call(character)
	
	# Verificar si terminamos todos los spawns
	if completed_spawns >= total_expected_spawns and total_expected_spawns > 0:
		_log("🎉 All characters spawned!")
		all_characters_spawned.emit()
	
	return character

func _instantiate_character(request: SpawnRequest) -> Character:
	_log("  ├─ Instantiating: " + request.character_id)
	
	var scene_path = PlayerManager.CHARACTER_SCENES[request.character_type]
	var character_scene = load(scene_path)
	
	if not character_scene:
		push_error("Failed to load scene: " + scene_path)
		return null
	
	var character: Character = character_scene.instantiate()
	character.global_position = request.spawn_position
	
	return character

func _configure_character_pre_tree(character: Character, request: SpawnRequest) -> void:
	_log("  ├─ Configuring (pre-tree): " + request.character_id)
	
	# Nombre (importante para multiplayer authority)
	character.name = request.character_id
	
	# Configurar control
	character.is_ai_controlled = request.is_ai
	
	# Multiplayer authority
	if multiplayer.has_multiplayer_peer():
		character.set_multiplayer_authority(request.peer_id)
		_log("    ├─ Authority set to: " + str(request.peer_id))
	
	# Grupos
	if request.is_ai:
		character.add_to_group("ai_character")
	
	character.add_to_group("playable_character")

func _configure_character_post_tree(character: Character, request: SpawnRequest) -> void:
	_log("  ├─ Configuring (post-tree): " + request.character_id)
	
	# Esperar un frame para que todos los nodos internos se inicialicen
	await get_tree().process_frame
	
	# Configurar colisiones
	if character.has_method("_setup_control"):
		character._setup_control()
	
	# Aplicar color en multiplayer
	if multiplayer.has_multiplayer_peer() and not request.is_local:
		if character.has_method("_apply_player_color"):
			character._apply_player_color()
	
	character_ready.emit(character, request.character_id)

func _initialize_ai_controller(character: Character, request: SpawnRequest) -> void:
	_log("  ├─ Initializing AI controller...")
	
	var controller: AIController = _create_ai_controller(request.character_type)
	
	if not controller:
		push_error("Failed to create AI controller for: " + request.character_id)
		return
	
	# 1. Agregar controlador como hijo del personaje
	controller.name = "AIController"
	character.add_child(controller)
	
	# 2. Esperar a que esté en el árbol
	if not controller.is_inside_tree():
		await controller.tree_entered
	
	# 3. Asignar referencia en el personaje
	character.ai_controller = controller
	
	# 4. Esperar un frame adicional
	await get_tree().process_frame
	
	# 5. Inicializar
	controller.initialize(character)
	
	_log("    └─ AI controller initialized: " + controller.get_class())

func _create_ai_controller(character_type: PlayerManager.CharacterType) -> AIController:
	match character_type:
		PlayerManager.CharacterType.KNIGHT:
			return AIKnightController.new()
		PlayerManager.CharacterType.ARCHER:
			return AIArcherController.new()
		PlayerManager.CharacterType.CLERIC:
			return AIClericController.new()
		_:
			push_error("Unknown character type for AI: " + str(character_type))
			return null

# ==================== 🌐 MULTIPLAYER RPCS ====================

## 🆕 HELPER: Enviar RPC solo a clientes (sin call_local)
func _sync_character_spawn_to_clients(
	char_type: int,
	pos: Vector2,
	char_id: String,
	is_ai: bool,
	peer_id: int
) -> void:
	# Enviar a TODOS los peers conectados (excepto nosotros)
	for connected_peer in multiplayer.get_peers():
		sync_character_spawn.rpc_id(connected_peer, char_type, pos, char_id, is_ai, peer_id)

## 🆕 RPC: Sincronizar spawn de personaje (SIN call_local)
@rpc("authority", "reliable")
func sync_character_spawn(
	char_type: int,
	pos: Vector2,
	char_id: String,
	is_ai: bool,
	peer_id: int
) -> void:
	_log("📥 [CLIENT] Received sync_character_spawn: " + char_id)
	
	# 🔴 IMPORTANTE: Solo los clientes ejecutan esto
	if multiplayer.is_server():
		_log("  └─ [SERVER] Ignoring own RPC (no call_local)")
		return
	
	# 🆕 CRÍTICO: Verificar spawn_parent en cliente
	if not spawn_parent:
		_log("  └─ ⚠️ No spawn_parent, attempting auto-setup...")
		_auto_setup_spawn_parent()
		
		if not spawn_parent:
			push_error("  └─ ❌ Failed to setup spawn_parent on client!")
			return
	
	# Verificar si ya existe
	if spawned_characters.has(char_id):
		_log("  └─ Character already exists, skipping")
		return
	
	# Crear request para spawn remoto
	var request = SpawnRequest.new(
		char_type as PlayerManager.CharacterType,
		pos,
		char_id,
		is_ai,
		false,  # NO es local para clientes
		peer_id
	)
	
	# Spawnear localmente en el cliente
	await _spawn_character_immediate(request)
	_log("  └─ [CLIENT] Character spawned locally: " + char_id)

## 🆕 RPC: Sincronizar despawn de personaje
@rpc("authority", "reliable")
func sync_character_despawn(char_id: String) -> void:
	_log("📥 Received sync_character_despawn: " + char_id)
	remove_character(char_id)

# ==================== 🌐 MULTIPLAYER CALLBACKS ====================

func _on_peer_connected(peer_id: int) -> void:
	_log("📡 Peer connected: " + str(peer_id))
	
	# Solo el servidor maneja spawns de nuevos peers
	if not multiplayer.is_server():
		return
	
	# 🆕 MEJORADO: Notificar al nuevo cliente sobre TODOS los personajes existentes
	_log("  └─ Syncing existing characters to new peer...")
	for character_id in spawned_characters.keys():
		var character = spawned_characters[character_id]
		if not is_instance_valid(character):
			continue
		
		# Determinar tipo de personaje
		var char_type = _get_character_type(character)
		
		# Sincronizar con el nuevo cliente
		sync_character_spawn.rpc_id(
			peer_id,
			char_type,
			character.global_position,
			character_id,
			character.is_ai_controlled,
			character.get_multiplayer_authority()
		)
		
		_log("    ├─ Synced " + character_id + " to peer " + str(peer_id))

func _on_peer_disconnected(peer_id: int) -> void:
	_log("📡 Peer disconnected: " + str(peer_id))
	
	var character_id = str(peer_id)
	
	if spawned_characters.has(character_id):
		var character = spawned_characters[character_id]
		if is_instance_valid(character):
			character.queue_free()
		spawned_characters.erase(character_id)
		_log("  └─ Removed character: " + character_id)
		
		# Sincronizar despawn con todos
		if multiplayer.is_server():
			for connected_peer in multiplayer.get_peers():
				sync_character_despawn.rpc_id(connected_peer, character_id)

func _get_character_type(character: Character) -> PlayerManager.CharacterType:
	if character is Knight:
		return PlayerManager.CharacterType.KNIGHT
	elif character is Archer:
		return PlayerManager.CharacterType.ARCHER
	elif character is Cleric:
		return PlayerManager.CharacterType.CLERIC
	else:
		return PlayerManager.CharacterType.KNIGHT  # Default

# ==================== 🔍 QUERIES ====================

func get_character(character_id: String) -> Character:
	if spawned_characters.has(character_id):
		var character = spawned_characters[character_id]
		if is_instance_valid(character):
			return character
	return null

func get_all_characters() -> Array[Character]:
	var result: Array[Character] = []
	for character in spawned_characters.values():
		if is_instance_valid(character):
			result.append(character)
	return result

func get_ai_characters() -> Array[Character]:
	var result: Array[Character] = []
	for character in get_all_characters():
		if character.is_ai_controlled:
			result.append(character)
	return result

func get_local_character() -> Character:
	if multiplayer.has_multiplayer_peer():
		return get_character(str(multiplayer.get_unique_id()))
	else:
		return get_character("Player")

func get_character_count() -> int:
	return spawned_characters.size()

func has_character(character_id: String) -> bool:
	return spawned_characters.has(character_id) and is_instance_valid(spawned_characters[character_id])

# ==================== 🧹 LIMPIEZA ====================

func clear_all_characters() -> void:
	_log("🧹 Clearing all characters...")
	
	for character in spawned_characters.values():
		if is_instance_valid(character):
			character.queue_free()
	
	spawned_characters.clear()
	completed_spawns = 0
	total_expected_spawns = 0
	
	_log("  └─ All characters cleared")

func remove_character(character_id: String) -> void:
	if spawned_characters.has(character_id):
		var character = spawned_characters[character_id]
		if is_instance_valid(character):
			character.queue_free()
		spawned_characters.erase(character_id)
		_log("🗑️ Removed character: " + character_id)

# ==================== 📊 DEBUG ====================

func _log(message: String) -> void:
	if verbose_logging:
		print("[CharacterSpawner] " + message)

func print_status() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  CharacterSpawner Status")
	print("  Characters: ", get_character_count())
	print("  AI Characters: ", get_ai_characters().size())
	print("  Completed: ", completed_spawns, "/", total_expected_spawns)
	print("  Spawn Effects: ", "ENABLED" if spawn_effects_config else "DISABLED")
	print("────────────────────────────────────────")
	for character_id in spawned_characters.keys():
		var character = spawned_characters[character_id]
		var status = "VALID" if is_instance_valid(character) else "INVALID"
		var ai_marker = " [AI]" if character.is_ai_controlled else ""
		print("  - ", character_id, ": ", status, ai_marker)
	print("╚═══════════════════════════════════════╝")

func set_expected_spawn_count(count: int) -> void:
	total_expected_spawns = count
	_log("📊 Expected spawn count set to: " + str(count))

func set_spawn_effects_config(config: SpawnEffectsConfig) -> void:
	spawn_effects_config = config
	_log("✨ Spawn effects config updated")

func get_spawn_effects_config() -> SpawnEffectsConfig:
	return spawn_effects_config

func disable_spawn_effects() -> void:
	spawn_effects_config = null
	_log("✨ Spawn effects disabled")

func enable_spawn_effects() -> void:
	if not spawn_effects_config:
		spawn_effects_config = _load_default_spawn_config()
		_log("✨ Spawn effects enabled with default config")
