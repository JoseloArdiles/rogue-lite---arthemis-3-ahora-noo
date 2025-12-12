extends Node2D
class_name HealthBarManager

## Gestor centralizado de todas las barras de vida del mundo
## Crea y maneja barras para bosses, IAs y otros jugadores

# Escenas de barras de vida
const WORLD_HEALTH_BAR_SCENE = preload("res://scenes/ui/world_health_bar.tscn")
const BOSS_HEALTH_BAR_SCENE = preload("res://scenes/ui/boss_health_bar.tscn")

# Diccionarios para trackear barras activas
var world_health_bars: Dictionary = {}  # Character -> WorldHealthBar
var boss_health_bar: BossHealthBar = null

# Referencias
var local_player: Character = null
var canvas_layer: CanvasLayer = null

# Configuración
@export var show_ai_health_bars: bool = true
@export var show_other_players_health_bars: bool = true
@export var show_boss_world_bar: bool = false  # Barra sobre cabeza del boss (además de la grande)

# Timers para búsqueda
var character_search_timer: float = 0.0
var character_search_interval: float = 1.0

func _ready() -> void:
	add_to_group("health_bar_manager")
	canvas_layer = CanvasLayer.new()
	canvas_layer.name = "HealthBarsLayer"
	canvas_layer.layer = 100 
	canvas_layer.follow_viewport_enabled = false 
	add_child(canvas_layer)
	# Esperar a que la escena esté lista
	await get_tree().create_timer(0.1).timeout
	
	# Buscar jugador local
	_find_local_player()
	
	# Comenzar a monitorear personajes
	call_deferred("_setup_initial_health_bars")
	
	print("HealthBarManager initialized")

func _find_local_player() -> void:
	# Intentar PlayerManager primero
	if has_node("/root/PlayerManager"):
		var player_manager = get_node("/root/PlayerManager")
		if player_manager.has_method("get_active_character"):
			local_player = player_manager.get_active_character()
	
	# Buscar en grupo si no se encontró
	if not local_player:
		var characters = get_tree().get_nodes_in_group("playable_character")
		for x in characters:
			if x is PlayerCharacter and x.is_local_player:
				local_player = x
				break
	
	if local_player:
		print("HealthBarManager: Local player found: ", local_player.name)
	else:
		print("HealthBarManager: No local player found yet")

func _setup_initial_health_bars() -> void:
	await get_tree().create_timer(0.5).timeout
	
	# Buscar todos los personajes existentes
	_scan_for_characters()
	
	# Conectar señales de spawn
	get_tree().node_added.connect(_on_node_added)
	
	# 🆕 Buscar jefe específicamente después de un breve retraso
	call_deferred("_find_boss_delayed")
func _find_boss_delayed() -> void:
	await get_tree().create_timer(1.0).timeout  # Esperar más tiempo para que el jefe cargue
	
	# Buscar el jefe de manera más específica
	var bosses = get_tree().get_nodes_in_group("boss")  # Grupo específico para jefes
	if bosses.size() > 0:
		print("HealthBarManager: Boss found via 'boss' group")
		_create_boss_health_bars(bosses[0] as Character)
	else:
		# Fallback: buscar cualquier DeadlineBoss en la escena
		var all_nodes = get_tree().get_nodes_in_group(".")
		for node in all_nodes:
			if node is DeadlineBoss:
				print("HealthBarManager: DeadlineBoss found via type check")
				_create_boss_health_bars(node)
				break
func _process(delta: float) -> void:
	# Buscar nuevo jugador local si se perdió
	if not local_player or not is_instance_valid(local_player):
		character_search_timer += delta
		if character_search_timer >= character_search_interval:
			character_search_timer = 0.0
			_find_local_player()
	
	# Limpiar barras de personajes muertos/eliminados
	_cleanup_invalid_bars()

func _on_node_added(node: Node) -> void:
	# Esperar un frame para que el nodo esté completamente inicializado
	await get_tree().process_frame
	
	if not is_instance_valid(node):
		return
	
	# Verificar si es un personaje que necesita barra
	if node is PlayerCharacter:
		var pc = node as PlayerCharacter
		
		# Crear barra para IA
		if pc.is_ai_controlled and show_ai_health_bars:
			print("HealthBarManager: AI character added: ", pc.name)
			_check_and_create_health_bar(pc)
		
		# Crear barra para otros jugadores en multiplayer
		elif not pc.is_local_player and show_other_players_health_bars and multiplayer.has_multiplayer_peer():
			_check_and_create_health_bar(pc)
	
	# Verificar explícitamente si es el jefe
	if node is DeadlineBoss or (node.has_method("get_class") and node.get_class() == "DeadlineBoss"):
		print("HealthBarManager: DeadlineBoss added to scene!")
		_create_boss_health_bars(node as Character)

func _scan_for_characters() -> void:
	# Buscar todos los personajes jugables y filtrar por IA
	var all_characters = get_tree().get_nodes_in_group("playable_character")
	
	for character in all_characters:
		if character is PlayerCharacter:
			var pc = character as PlayerCharacter
			
			# Crear barra para IA
			if pc.is_ai_controlled and show_ai_health_bars:
				_check_and_create_health_bar(pc)
			
			# Crear barra para otros jugadores en multiplayer
			elif not pc.is_local_player and show_other_players_health_bars and multiplayer.has_multiplayer_peer():
				_check_and_create_health_bar(pc)
	
	# Buscar bosses
	var bosses = get_tree().get_nodes_in_group("boss")
	if bosses.size() > 0:
		print("HealthBarManager: Boss found via 'boss' group")
		_create_boss_health_bars(bosses[0] as Character)
	else:
		# Fallback: buscar cualquier DeadlineBoss
		var all_nodes = get_tree().get_nodes_in_group(".")
		for node in all_nodes:
			if node is DeadlineBoss or (node.has_method("get_class") and node.get_class() == "DeadlineBoss"):
				print("HealthBarManager: DeadlineBoss found via type check")
				_create_boss_health_bars(node as Character)
				break

func _check_and_create_health_bar(character: Character) -> void:
	# No crear barra si ya existe
	if world_health_bars.has(character):
		return
	
	# No crear barra para el jugador local (ya tiene su barra en el HUD)
	if character == local_player:
		return
	
	# Verificar tipo de personaje
	var should_create = false
	
	if character is PlayerCharacter:
		var pc = character as PlayerCharacter
		
		# Crear para IAs
		if pc.is_ai_controlled and show_ai_health_bars:
			should_create = true
		
		# Crear para otros jugadores en multiplayer
		elif not pc.is_local_player and show_other_players_health_bars:
			should_create = true
	
	# Crear para enemigos que NO sean bosses
	elif character is Enemy and not character is DeadlineBoss:
		# Por ahora no mostramos barras de enemigos comunes
		# Puedes cambiar esto si quieres
		should_create = false
	
	if should_create:
		_create_world_health_bar(character)

func _create_world_health_bar(character: Character) -> void:
	if not is_instance_valid(character):
		return
	
	# Crear barra mundial
	var health_bar = WORLD_HEALTH_BAR_SCENE.instantiate()
	
	# ✅ AÑADIR AL CANVASLAYER, NO AL PERSONAJE
	canvas_layer.add_child(health_bar)
	
	# ✅ CONFIGURAR como nodo Control normal (sin top_level)
	health_bar.top_level = false
	health_bar.z_index = 100
	
	# Determinar nombre a mostrar
	var display_name = _get_display_name(character)
	
	# Inicializar
	health_bar.initialize(character, display_name)
	
	# Guardar referencia
	world_health_bars[character] = health_bar
	
	print("HealthBarManager: Created health bar for ", character.name, " in CanvasLayer")

func _create_boss_health_bars(boss: Character) -> void:
	print("HealthBarManager._create_boss_health_bars() called for: ", boss.name)
	
	if not is_instance_valid(boss):
		print("  ❌ Boss is invalid!")
		return
	
	# Buscar HUDManager
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	if not hud_manager:
		push_error("HealthBarManager: No HUDManager found")
		return
	
	# Buscar contenedor de barra de jefe en el HUD
	var boss_container = hud_manager.get_node_or_null("BossHealthBarContainer")
	if not boss_container:
		# Fallback: usar el HUDManager directamente
		boss_container = hud_manager
	
	# Crear barra grande del jefe
	if not boss_health_bar:
		print("  Creating BOSS health bar UI...")
		boss_health_bar = BOSS_HEALTH_BAR_SCENE.instantiate()
		
		if not boss_health_bar:
			push_error("  ❌ Failed to instantiate BOSS_HEALTH_BAR_SCENE!")
			return
		
		# Agregar al contenedor del HUD
		boss_container.add_child(boss_health_bar)
		print("  Boss health bar added to HUD")
		
		# Configurar para que ocupe todo el contenedor
		boss_health_bar.anchor_left = 0.0
		boss_health_bar.anchor_right = 1.0
		boss_health_bar.anchor_top = 0.0
		boss_health_bar.anchor_bottom = 1.0
		boss_health_bar.offset_left = 50.0
		boss_health_bar.offset_right = -50.0
		boss_health_bar.offset_top = 0.0
		boss_health_bar.offset_bottom = 0.0
		
		var boss_name = "DEADLINE - THE FINAL CRUNCH"
		boss_health_bar.initialize(boss, boss_name)
		
		print("   BOSS health bar initialized in HUD!")
	else:
		print("  Boss health bar already exists")

func _get_display_name(character: Character) -> String:
	# Determinar nombre a mostrar
	var display_name = character.name
	
	if character is PlayerCharacter:
		var pc = character as PlayerCharacter
		
		if pc.is_ai_controlled:
			# Formato: "AI Knight", "AI Archer", etc.
			var char_type = character.get_character_type().capitalize()
			display_name = "AI " + char_type
		else:
			# Otro jugador en multiplayer
			# Intentar obtener nombre del jugador o usar ID
			var peer_id = pc.get_player_id()
			display_name = "Player " + str(peer_id)
	
	elif character is Enemy:
		# Nombre del enemigo
		display_name = character.name.replace("_", " ").capitalize()
	
	return display_name

func _cleanup_invalid_bars() -> void:
	# Limpiar barras de personajes inválidos
	var to_remove: Array[Character] = []
	
	for character in world_health_bars.keys():
		if not is_instance_valid(character) or character.is_dead:
			to_remove.append(character)
	
	for character in to_remove:
		var bar = world_health_bars[character]
		if is_instance_valid(bar):
			bar.queue_free()
		world_health_bars.erase(character)
	
	# Limpiar barra de boss si murió
	if boss_health_bar and is_instance_valid(boss_health_bar):
		if not boss_health_bar.target_boss or not is_instance_valid(boss_health_bar.target_boss):
			boss_health_bar = null

## Método público para crear barra manualmente
func create_health_bar_for(character: Character, custom_name: String = "") -> void:
	if not character or world_health_bars.has(character):
		return
	
	if character is DeadlineBoss:
		_create_boss_health_bars(character)
	else:
		_create_world_health_bar(character)
		
		# Aplicar nombre personalizado si se proporcionó
		if not custom_name.is_empty() and world_health_bars.has(character):
			var bar = world_health_bars[character]
			if bar and bar.has_node("BackgroundPanel/VBoxContainer/NameLabel"):
				bar.get_node("BackgroundPanel/VBoxContainer/NameLabel").text = custom_name

## Método público para remover barra manualmente
func remove_health_bar_for(character: Character) -> void:
	if world_health_bars.has(character):
		var bar = world_health_bars[character]
		if is_instance_valid(bar):
			bar.queue_free()
		world_health_bars.erase(character)

func set_health_bars_visible(visible_flag: bool) -> void:
	for bar in world_health_bars.values():
		if is_instance_valid(bar):
			bar.visible = visible_flag
	
	if boss_health_bar and is_instance_valid(boss_health_bar):
		boss_health_bar.visible = visible_flag


## Obtener todas las barras activas
func get_active_health_bars() -> Array:
	var bars: Array = []
	
	for bar in world_health_bars.values():
		if is_instance_valid(bar):
			bars.append(bar)
	
	if boss_health_bar and is_instance_valid(boss_health_bar):
		bars.append(boss_health_bar)
	
	return bars
