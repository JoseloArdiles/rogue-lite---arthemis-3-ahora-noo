extends Control

## 🧪 MULTIPLAYER TESTING SCRIPT
## Script para probar funcionalidad multiplayer fácilmente

# Referencias UI
@onready var status_label: Label = $MainContainer/StatusLabel
@onready var info_text: RichTextLabel = $MainContainer/HBoxContainer/RightPanel/InfoPanel/InfoText

# Botones de red
@onready var host_button: Button = $MainContainer/HBoxContainer/LeftPanel/ServerButtons/HostButton
@onready var host_websocket_button: Button = $MainContainer/HBoxContainer/LeftPanel/ServerButtons/HostWebSocketButton
@onready var join_button: Button = $MainContainer/HBoxContainer/LeftPanel/ClientButtons/JoinButton
@onready var join_websocket_button: Button = $MainContainer/HBoxContainer/LeftPanel/ClientButtons/JoinWebSocketButton
@onready var disconnect_button: Button = $MainContainer/HBoxContainer/LeftPanel/DisconnectButton

# Botones de personajes
@onready var spawn_player_button: Button = $MainContainer/HBoxContainer/LeftPanel/SpawnPlayerButton
@onready var spawn_ai_button: Button = $MainContainer/HBoxContainer/LeftPanel/SpawnAIButton
@onready var clear_characters_button: Button = $MainContainer/HBoxContainer/LeftPanel/ClearCharactersButton

# Botones de enemigos
@onready var spawn_enemy_button: Button = $MainContainer/HBoxContainer/LeftPanel/SpawnEnemyButton
@onready var start_spawning_button: Button = $MainContainer/HBoxContainer/LeftPanel/StartSpawningButton
@onready var stop_spawning_button: Button = $MainContainer/HBoxContainer/LeftPanel/StopSpawningButton
@onready var clear_enemies_button: Button = $MainContainer/HBoxContainer/LeftPanel/ClearEnemiesButton

# Botones de rondas
@onready var start_game_button: Button = $MainContainer/HBoxContainer/RightPanel/StartGameButton
@onready var complete_round_button: Button = $MainContainer/HBoxContainer/RightPanel/CompleteRoundButton
@onready var skip_to_boss_button: Button = $MainContainer/HBoxContainer/RightPanel/SkipToBossButton

# Botones de debug
@onready var print_status_button: Button = $MainContainer/HBoxContainer/RightPanel/PrintStatusButton
@onready var simulate_lag_button: Button = $MainContainer/HBoxContainer/RightPanel/SimulateLagButton

# Managers
var network_manager: NetworkManager = null
var character_spawner: Node = null
var enemy_spawner: EnemySpawner = null
var round_manager: RoundManager = null

# Variables
var test_world: Node2D = null
var camera: Camera2D = null

func _ready() -> void:
	print("╔═══════════════════════════════════════╗")
	print("  🧪 MULTIPLAYER TESTING LOADED")
	print("╚═══════════════════════════════════════╝")
	
	# Obtener NetworkManager del autoload
	network_manager = get_node("/root/NetworkManager")
	
	# Conectar señales de NetworkManager
	network_manager.connection_established.connect(_on_connection_established)
	network_manager.connection_failed.connect(_on_connection_failed)
	network_manager.peer_connected.connect(_on_peer_connected)
	network_manager.peer_disconnected.connect(_on_peer_disconnected)
	
	# Crear mundo de prueba
	_create_test_world()
	
	# Conectar botones
	_connect_buttons()
	
	# Actualizar info inicial
	_update_info()
	update_status("Ready - Select Host or Join")

func _connect_buttons() -> void:
	# Red
	host_button.pressed.connect(_on_host_button_pressed)
	host_websocket_button.pressed.connect(_on_host_websocket_button_pressed)
	join_button.pressed.connect(_on_join_button_pressed)
	join_websocket_button.pressed.connect(_on_join_websocket_button_pressed)
	disconnect_button.pressed.connect(_on_disconnect_button_pressed)
	
	# Personajes
	spawn_player_button.pressed.connect(_on_spawn_player_button_pressed)
	spawn_ai_button.pressed.connect(_on_spawn_ai_button_pressed)
	clear_characters_button.pressed.connect(_on_clear_characters_button_pressed)
	
	# Enemigos
	spawn_enemy_button.pressed.connect(_on_spawn_enemy_button_pressed)
	start_spawning_button.pressed.connect(_on_start_spawning_button_pressed)
	stop_spawning_button.pressed.connect(_on_stop_spawning_button_pressed)
	clear_enemies_button.pressed.connect(_on_clear_enemies_button_pressed)
	
	# Rondas
	start_game_button.pressed.connect(_on_start_game_button_pressed)
	complete_round_button.pressed.connect(_on_complete_round_button_pressed)
	skip_to_boss_button.pressed.connect(_on_skip_to_boss_button_pressed)
	
	# Debug
	print_status_button.pressed.connect(_on_print_status_button_pressed)
	simulate_lag_button.pressed.connect(_on_simulate_lag_button_pressed)

func _create_test_world() -> void:
	# Crear nodo de mundo
	test_world = Node2D.new()
	test_world.name = "TestWorld"
	add_child(test_world)
	
	# Crear cámara
	camera = Camera2D.new()
	camera.enabled = true
	camera.position = Vector2(576, 324)  # Centro de 1152x648
	test_world.add_child(camera)
	
	# Configurar CharacterSpawner
	if has_node("/root/CharacterSpawner"):
		character_spawner = get_node("/root/CharacterSpawner")
		character_spawner.set_spawn_parent(test_world)
		print("✅ CharacterSpawner configured")
	
	# Crear EnemySpawner
	enemy_spawner = EnemySpawner.new()
	enemy_spawner.name = "EnemySpawner"
	
	# Cargar escenas de enemigos
	enemy_spawner.enemy_scenes = [
		load("res://enemies/flying_creatura.tscn"),
		load("res://enemies/flying_creatura2.tscn"),
		load("res://enemies/3.tscn")
	]
	
	enemy_spawner.spawn_rate = 2.0
	enemy_spawner.max_enemies = 50
	test_world.add_child(enemy_spawner)
	print("✅ EnemySpawner created")
	
	# Crear RoundManager
	round_manager = RoundManager.new()
	round_manager.name = "RoundManager"
	test_world.add_child(round_manager)
	print("✅ RoundManager created")

func _process(_delta: float) -> void:
	_update_info()

# ==================== CALLBACKS DE RED ====================

func _on_host_button_pressed() -> void:
	print("🎮 Hosting ENet server...")
	network_manager.setup_local_testing(true, 3500)

func _on_host_websocket_button_pressed() -> void:
	print("🌐 Hosting WebSocket server...")
	network_manager.setup_cloud_server(8080)

func _on_join_button_pressed() -> void:
	print("🎮 Joining ENet server...")
	network_manager.setup_local_testing(false, 3500)

func _on_join_websocket_button_pressed() -> void:
	print("🌐 Joining WebSocket server...")
	network_manager.setup_web_client("localhost", 8080)

func _on_disconnect_button_pressed() -> void:
	print("🔌 Disconnecting...")
	network_manager.disconnect_from_network()
	update_status("Disconnected")

func _on_connection_established() -> void:
	var mode = "SERVER" if network_manager.is_server() else "CLIENT"
	update_status("Connected as " + mode)
	print("✅ Connection established: ", mode)

func _on_connection_failed(error: String) -> void:
	update_status("Connection failed: " + error)
	print("❌ Connection failed: ", error)

func _on_peer_connected(peer_id: int) -> void:
	print("📡 Peer connected: ", peer_id)
	update_status("Peer " + str(peer_id) + " connected")

func _on_peer_disconnected(peer_id: int) -> void:
	print("📡 Peer disconnected: ", peer_id)
	update_status("Peer " + str(peer_id) + " disconnected")

# ==================== CALLBACKS DE PERSONAJES ====================

func _on_spawn_player_button_pressed() -> void:
	if not character_spawner:
		push_error("CharacterSpawner not found!")
		return
	
	print("👤 Spawning local player...")
	var spawn_pos = Vector2(500, 300) + Vector2(randf_range(-100, 100), randf_range(-100, 100))
	await character_spawner.spawn_local_player(
		PlayerManager.CharacterType.KNIGHT,
		spawn_pos
	)
	update_status("Player spawned")

func _on_spawn_ai_button_pressed() -> void:
	if not character_spawner:
		push_error("CharacterSpawner not found!")
		return
	
	print("🤖 Spawning AI character...")
	var spawn_pos = Vector2(500, 300) + Vector2(randf_range(-100, 100), randf_range(-100, 100))
	await character_spawner.spawn_ai_character(
		PlayerManager.CharacterType.ARCHER,
		spawn_pos,
		"AI_Test_" + str(randi() % 1000)
	)
	update_status("AI character spawned")

func _on_clear_characters_button_pressed() -> void:
	if not character_spawner:
		return
	
	print("🧹 Clearing all characters...")
	character_spawner.clear_all_characters()
	update_status("Characters cleared")

# ==================== CALLBACKS DE ENEMIGOS ====================

func _on_spawn_enemy_button_pressed() -> void:
	if not enemy_spawner:
		push_error("EnemySpawner not found!")
		return
	
	print("👾 Spawning enemy manually...")
	enemy_spawner.spawn_enemy()
	update_status("Enemy spawned")

func _on_start_spawning_button_pressed() -> void:
	if not enemy_spawner:
		return
	
	print("▶️ Starting enemy spawning...")
	enemy_spawner.start_spawning()
	update_status("Enemy spawning started")

func _on_stop_spawning_button_pressed() -> void:
	if not enemy_spawner:
		return
	
	print("⏸️ Stopping enemy spawning...")
	enemy_spawner.stop_spawning()
	update_status("Enemy spawning stopped")

func _on_clear_enemies_button_pressed() -> void:
	if not enemy_spawner:
		return
	
	print("🧹 Clearing all enemies...")
	enemy_spawner.clear_all_enemies()
	update_status("Enemies cleared")

# ==================== CALLBACKS DE RONDAS ====================

func _on_start_game_button_pressed() -> void:
	if not round_manager:
		push_error("RoundManager not found!")
		return
	
	print("🎮 Starting game...")
	round_manager.start_game()
	update_status("Game started")

func _on_complete_round_button_pressed() -> void:
	if not round_manager:
		return
	
	print("✅ Completing current round...")
	round_manager.complete_round()
	update_status("Round completed")

func _on_skip_to_boss_button_pressed() -> void:
	if not round_manager:
		return
	
	print("⏩ Skipping to boss round...")
	round_manager.start_round(round_manager.boss_round)
	update_status("Boss round started")

# ==================== CALLBACKS DE DEBUG ====================

func _on_print_status_button_pressed() -> void:
	print("\n╔═══════════════════════════════════════╗")
	print("  📊 STATUS DUMP")
	print("╚═══════════════════════════════════════╝\n")
	
	if network_manager:
		network_manager.print_status()
	
	if character_spawner:
		character_spawner.print_status()
	
	if enemy_spawner:
		print("\n🔴 EnemySpawner:")
		print("  Active: ", enemy_spawner.is_active)
		print("  Spawned: ", enemy_spawner.enemies_spawned)
		print("  Current: ", enemy_spawner.get_enemy_count())
	
	if round_manager:
		print("\n⏱️ RoundManager:")
		print("  Active: ", round_manager.is_active)
		print("  Round: ", round_manager.get_current_round())
		print("  Time: ", round_manager.get_time_remaining())
	
	print("\n")

func _on_simulate_lag_button_pressed() -> void:
	print("⏳ Simulating 500ms lag...")
	update_status("Simulating lag...")
	await get_tree().create_timer(0.5).timeout
	update_status("Lag simulation complete")
	print("✅ Lag simulation complete")

# ==================== UI UPDATES ====================

func update_status(message: String) -> void:
	if status_label:
		status_label.text = "Status: " + message
	print("📊 Status: ", message)

func _update_info() -> void:
	if not info_text:
		return
	
	var platform = constants.get_deployment_mode()
	var mode = network_manager.get_network_mode_string() if network_manager else "NONE"
	var peers = network_manager.get_peer_count() if network_manager else 0
	var characters = character_spawner.get_character_count() if character_spawner else 0
	var enemies = enemy_spawner.get_enemy_count() if enemy_spawner else 0
	var current_round = round_manager.get_current_round() if round_manager else 0
	
	info_text.text = "[b]Platform:[/b] " + platform + "\n"
	info_text.text += "[b]Mode:[/b] " + mode + "\n"
	info_text.text += "[b]Peers:[/b] " + str(peers) + "\n"
	info_text.text += "[b]Characters:[/b] " + str(characters) + "\n"
	info_text.text += "[b]Enemies:[/b] " + str(enemies) + "\n"
	info_text.text += "[b]Round:[/b] " + str(current_round)
