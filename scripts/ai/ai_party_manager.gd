extends Node

##  AI PARTY MANAGER - REFACTORIZADO
## Ahora solo gestiona COMPOSICIÓN, el spawning lo hace CharacterSpawner

# Límites de personajes
@export var max_ai_characters_solo: int = 2
@export var max_total_characters_multiplayer: int = 4

# Estado del equipo (solo composición, no instancias)
var ai_composition: Dictionary = {
	"knight": 0,
	"archer": 0,
	"cleric": 0
}

func _ready() -> void:
	print("AIPartyManager initialized (composition-only mode)")

# ====================  GESTIÓN DE COMPOSICIÓN ====================

## Agregar personaje IA a la composición
func add_ai_character(character_type: PlayerManager.CharacterType) -> bool:
	if not can_add_ai_character():
		push_warning("Cannot add AI character: limit reached")
		return false
	
	if not multiplayer.has_multiplayer_peer():
		var player_type = PlayerManager.get_selected_character()
		if player_type == character_type:
			push_warning("Cannot add AI of same type as player in solo mode")
			return false
	
	var type_name = PlayerManager.character_type_to_string(character_type)
	ai_composition[type_name] = ai_composition.get(type_name, 0) + 1
	
	print("AI character added to composition: ", type_name)
	print("Current composition: ", ai_composition)
	
	return true

## Remover personaje IA de la composición
func remove_ai_character(character_type: PlayerManager.CharacterType) -> bool:
	var type_name = PlayerManager.character_type_to_string(character_type)
	
	if ai_composition.get(type_name, 0) > 0:
		ai_composition[type_name] -= 1
		print("AI character removed from composition: ", type_name)
		print("Current composition: ", ai_composition)
		return true
	
	return false

## Verificar si se puede agregar más personajes IA
func can_add_ai_character() -> bool:
	var current_ai_count = get_total_ai_count()
	
	if multiplayer.has_multiplayer_peer():
		var human_players = multiplayer.get_peers().size() + 1
		return (human_players + current_ai_count) < max_total_characters_multiplayer
	else:
		return current_ai_count < max_ai_characters_solo

## Obtener cuenta total de personajes IA
func get_total_ai_count() -> int:
	var total = 0
	for count in ai_composition.values():
		total += count
	return total

## Obtener composición actual
func get_composition() -> Dictionary:
	return ai_composition.duplicate()

# ====================  QUERIES ====================

## Obtener todos los personajes IA activos (delegado a CharacterSpawner)
func get_ai_characters() -> Array[Character]:
	return CharacterSpawner.get_ai_characters()

## Obtener estadísticas del equipo IA
func get_party_stats() -> Dictionary:
	var ai_chars = get_ai_characters()
	
	var alive_count = 0
	var total_hp = 0
	var max_total_hp = 0
	
	for character in ai_chars:
		if character and not character.get("is_dead"):
			alive_count += 1
		
		total_hp += character.current_hp
		
		if character.combat_stats:
			max_total_hp += character.combat_stats.max_hp
	
	return {
		"total": ai_chars.size(),
		"alive": alive_count,
		"total_hp": total_hp,
		"max_total_hp": max_total_hp
	}

# ====================  LIMPIEZA ====================

## Resetear composición (llamar al volver al menú)
func reset_composition() -> void:
	ai_composition = {
		"knight": 0,
		"archer": 0,
		"cleric": 0
	}
	print("AI composition reset")

# ====================  DEBUG ====================

func print_party_status() -> void:
	print("╔═══════════════════════════════════════════╗")
	print("  AI Party Status")
	print("  Composition: ", ai_composition)
	print("  Active AI characters: ", get_ai_characters().size())
	print("  Stats: ", get_party_stats())
	print("╚═══════════════════════════════════════════╝")
