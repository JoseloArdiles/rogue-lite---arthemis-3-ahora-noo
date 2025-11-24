extends Node

## Singleton para gestionar el personaje seleccionado y spawning

# Tipo de personaje seleccionado
enum CharacterType {
	KNIGHT,
	ARCHER,
	CLERIC
}

# Variable global del personaje seleccionado
var selected_character: CharacterType = CharacterType.KNIGHT

# Rutas a las escenas de personajes
const CHARACTER_SCENES = {
	CharacterType.KNIGHT: "res://scenes/characters/knight.tscn",
	CharacterType.ARCHER: "res://scenes/characters/archer.tscn",
	CharacterType.CLERIC: "res://scenes/characters/cleric.tscn"
}

# Nombres de personajes para UI
const CHARACTER_NAMES = {
	CharacterType.KNIGHT: "Knight",
	CharacterType.ARCHER: "Archer",
	CharacterType.CLERIC: "Cleric"
}

# Tipos de comunicación para cada personaje
const CHARACTER_COMM_TYPES = {
	CharacterType.KNIGHT: "player",  # Mantiene "player" para compatibilidad con MESSAGES
	CharacterType.ARCHER: "archer",
	CharacterType.CLERIC: "cleric"
}

func _ready() -> void:
	# Este nodo debería ser autoload
	print("PlayerManager initialized - Default character: ", get_character_name())

## Seleccionar personaje
func select_character(type: CharacterType) -> void:
	selected_character = type
	print("Character selected: ", get_character_name())

## Obtener el personaje seleccionado
func get_selected_character() -> CharacterType:
	return selected_character

## Obtener nombre del personaje
func get_character_name() -> String:
	return CHARACTER_NAMES[selected_character]

## Obtener tipo de comunicación
func get_character_comm_type() -> String:
	return CHARACTER_COMM_TYPES[selected_character]

## Instanciar el personaje seleccionado
func spawn_character(spawn_position: Vector2 = Vector2.ZERO) -> Character:
	var scene_path = CHARACTER_SCENES[selected_character]
	var character_scene = load(scene_path)
	
	if not character_scene:
		push_error("PlayerManager: No se pudo cargar la escena: ", scene_path)
		return null
	
	var character = character_scene.instantiate()
	character.global_position = spawn_position
	
	print("PlayerManager: Spawned ", get_character_name(), " at ", spawn_position)
	return character

## Obtener personaje activo (jugador local)
func get_active_character() -> Character:
	var characters = get_tree().get_nodes_in_group("playable_character")
	
	for c in characters:
		if c is Character and c.has_method("get_player_id"):
			if multiplayer.has_multiplayer_peer():
				if str(c.name) == str(multiplayer.get_unique_id()):
					return c
			else:
				return c

	
	return null

## Obtener todos los personajes jugables (para multiplayer)
func get_all_characters() -> Array[Character]:
	var result: Array[Character] = []
	var characters = get_tree().get_nodes_in_group("playable_character")
	
	for c in characters:
		if c is Character:
			result.append(c)

	return result

## Verificar si un nodo es el personaje local
func is_local_character(node: Node) -> bool:
	if not node is Character:
		return false
	
	if not multiplayer.has_multiplayer_peer():
		# En single player, todos son locales
		return true
	
	# En multiplayer, verificar por nombre/ID
	return str(node.name) == str(multiplayer.get_unique_id())

## Convertir string a CharacterType (útil para configuración)
func string_to_character_type(type_str: String) -> CharacterType:
	match type_str.to_lower():
		"knight":
			return CharacterType.KNIGHT
		"archer":
			return CharacterType.ARCHER
		"cleric":
			return CharacterType.CLERIC
		_:
			push_warning("Unknown character type: ", type_str, " - defaulting to KNIGHT")
			return CharacterType.KNIGHT


## Convertir CharacterType a string
func character_type_to_string(type: CharacterType) -> String:
	return CHARACTER_NAMES[type].to_lower()
