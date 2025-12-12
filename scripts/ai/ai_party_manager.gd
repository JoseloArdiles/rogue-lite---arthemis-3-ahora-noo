extends Node

## 🤖 AI PARTY MANAGER - ACTUALIZADO CON DATOS DE COMPAÑEROS
## Gestiona COMPOSICIÓN y datos de compañeros IA disponibles

# Límites de personajes
@export var max_ai_characters_solo: int = 2
@export var max_total_characters_multiplayer: int = 4
var lobby_bots: Array[Dictionary] = []
# Estado del equipo (solo composición, no instancias)
var ai_composition: Dictionary = {
	"knight": 0,
	"archer": 0,
	"cleric": 0
}

# 📋 DATOS DE COMPAÑEROS IA DISPONIBLES
const AI_COMPANIONS = {
	"knight": {
		"id": "tank-knight",
		"name": "Sir Reginald",
		"role": "Tanque",
		"avatar": "🛡️",
		"personality": "Protector",
		"description": "Veterano de seguridad. Prioriza la protección del equipo corporativo.",
		"stats": { "defensa": 90, "ataque": 40, "soporte": 30 },
		"color": Color(0.118, 0.227, 0.373),  # Azul oscuro
		"unlocked": true
	},
	"archer": {
		"id": "dps-archer",
		"name": "Diana Fletcher",
		"role": "DPS",
		"avatar": "🏹",
		"personality": "Agresiva",
		"description": "Experta en marketing directo. Elimina objetivos con precisión quirúrgica.",
		"stats": { "defensa": 20, "ataque": 95, "soporte": 15 },
		"color": Color(0.647, 0.027, 0),  # Rojo
		"unlocked": true
	},
	"cleric": {
		"id": "healer-cleric",
		"name": "Father Bennet",
		"role": "Soporte",
		"avatar": "✨",
		"personality": "Cuidador",
		"description": "Especialista en RRHH. Mantiene al equipo en óptimas condiciones.",
		"stats": { "defensa": 40, "ataque": 20, "soporte": 95 },
		"color": Color(0.2, 0.6, 1.0),  # Azul claro
		"unlocked": true
	},
	"balanced": {
		"id": "balanced-hybrid",
		"name": "Morgan Cross",
		"role": "Híbrido",
		"avatar": "⚖️",
		"personality": "Adaptable",
		"description": "Empleado versátil que se adapta a las necesidades del momento.",
		"stats": { "defensa": 60, "ataque": 60, "soporte": 60 },
		"color": Color(0.89, 0.75, 0.25),  # Dorado
		"unlocked": false  # 🔒 BLOQUEADO
	},
	"assassin": {
		"id": "assassin-rogue",
		"name": "Shadow",
		"role": "Asesino",
		"avatar": "🗡️",
		"personality": "Sigiloso",
		"description": "Especialista en auditorías sorpresa y eliminación discreta.",
		"stats": { "defensa": 25, "ataque": 85, "soporte": 20 },
		"color": Color(0.4, 0.2, 0.6),  # Morado oscuro
		"unlocked": false  # 🔒 BLOQUEADO
	},
	"buffer": {
		"id": "buffer-support",
		"name": "Luna Bright",
		"role": "Buffer",
		"avatar": "✨",
		"personality": "Motivadora",
		"description": "Coach ejecutiva. Mejora las capacidades del equipo con bonificaciones.",
		"stats": { "defensa": 35, "ataque": 30, "soporte": 85 },
		"color": Color(1.0, 0.6, 0.8),  # Rosa
		"unlocked": false  # 🔒 BLOQUEADO
	}
}

func _ready() -> void:
	print("AIPartyManager initialized with companion data")

# ==================== 📋 OBTENER DATOS DE COMPAÑEROS ====================

## Obtener lista de compañeros disponibles (ordenados: desbloqueados primero)
func get_available_companions() -> Array[Dictionary]:
	var companions: Array[Dictionary] = []
	
	for key in AI_COMPANIONS.keys():
		var companion = AI_COMPANIONS[key].duplicate()
		companion["type_key"] = key  # Agregar clave para referencia
		companions.append(companion)
	
	# Ordenar: desbloqueados primero
	companions.sort_custom(func(a, b): return a.unlocked and not b.unlocked)
	
	return companions

## Obtener datos de un compañero específico
func get_companion_data(type_key: String) -> Dictionary:
	if AI_COMPANIONS.has(type_key):
		var data = AI_COMPANIONS[type_key].duplicate()
		data["type_key"] = type_key
		return data
	return {}

## Verificar si un compañero está desbloqueado
func is_companion_unlocked(type_key: String) -> bool:
	if AI_COMPANIONS.has(type_key):
		return AI_COMPANIONS[type_key].unlocked
	return false

## Desbloquear un compañero (para futuras actualizaciones)
func unlock_companion(type_key: String) -> void:
	if AI_COMPANIONS.has(type_key):
		AI_COMPANIONS[type_key].unlocked = true
		print("🔓 Companion unlocked: ", AI_COMPANIONS[type_key].name)

# ==================== 🎯 GESTIÓN DE COMPOSICIÓN ====================

## Agregar personaje IA a la composición
func add_ai_character(character_type: PlayerManager.CharacterType) -> bool:
	if not can_add_ai_character():
		push_warning("Cannot add AI character: limit reached")
		return false
	
	# En modo solo, no permitir el mismo tipo que el jugador
	if not multiplayer.has_multiplayer_peer():
		var player_type = PlayerManager.get_selected_character()
		if player_type == character_type:
			push_warning("Cannot add AI of same type as player in solo mode")
			return false
	
	var type_name = PlayerManager.character_type_to_string(character_type)
	
	# Verificar si está desbloqueado
	if not is_companion_unlocked(type_name):
		push_warning("Companion is locked: ", type_name)
		return false
	
	ai_composition[type_name] = ai_composition.get(type_name, 0) + 1
	
	print("✅ AI character added to composition: ", type_name)
	print("   Current composition: ", ai_composition)
	
	return true

## Agregar por type_key directamente
func add_ai_by_key(type_key: String) -> bool:
	# Mapear type_key a CharacterType
	match type_key:
		"knight":
			return add_ai_character(PlayerManager.CharacterType.KNIGHT)
		"archer":
			return add_ai_character(PlayerManager.CharacterType.ARCHER)
		"cleric":
			return add_ai_character(PlayerManager.CharacterType.CLERIC)
		_:
			push_warning("Unknown type_key: ", type_key)
			return false

## Remover personaje IA de la composición
func remove_ai_character(character_type: PlayerManager.CharacterType) -> bool:
	var type_name = PlayerManager.character_type_to_string(character_type)
	
	if ai_composition.get(type_name, 0) > 0:
		ai_composition[type_name] -= 1
		print("❌ AI character removed from composition: ", type_name)
		print("   Current composition: ", ai_composition)
		return true
	
	return false

## Remover por type_key
func remove_ai_by_key(type_key: String) -> bool:
	match type_key:
		"knight":
			return remove_ai_character(PlayerManager.CharacterType.KNIGHT)
		"archer":
			return remove_ai_character(PlayerManager.CharacterType.ARCHER)
		"cleric":
			return remove_ai_character(PlayerManager.CharacterType.CLERIC)
		_:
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

## Obtener lista de compañeros seleccionados con sus datos
func get_selected_companions() -> Array[Dictionary]:
	var selected: Array[Dictionary] = []
	
	for type_key in ai_composition.keys():
		var count = ai_composition[type_key]
		if count > 0:
			var companion_data = get_companion_data(type_key)
			if not companion_data.is_empty():
				selected.append(companion_data)
	
	return selected

# ==================== 🔍 QUERIES ====================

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

# ==================== 🧹 LIMPIEZA ====================

## Resetear composición (llamar al volver al menú)
func reset_composition() -> void:
	ai_composition = {
		"knight": 0,
		"archer": 0,
		"cleric": 0
	}
	print("🔄 AI composition reset")
func set_lobby_bots(bots_data: Array[Dictionary]) -> void:
	lobby_bots = bots_data
	print("🤖 Lobby bots set: ", lobby_bots.size(), " bots")
	
	# 🆕 IMPORTANTE: Actualizar composición automáticamente
	_update_composition_from_lobby_bots()

func _update_composition_from_lobby_bots() -> void:
	# Resetear composición actual
	ai_composition = {
		"knight": 0,
		"archer": 0,
		"cleric": 0
	}
	
	# Contar bots por tipo
	for bot in lobby_bots:
		var type = bot.get("type", "knight")
		if ai_composition.has(type):
			ai_composition[type] = ai_composition.get(type, 0) + 1
	
	print("  ├─ Updated AI composition from lobby bots: ", ai_composition)
	
func get_lobby_bots_for_spawning() -> Dictionary:
	print("🤖 Getting lobby bots for spawning: ", ai_composition)
	return ai_composition.duplicate()
func get_lobby_bots_data() -> Array[Dictionary]:
	return lobby_bots.duplicate()
# ==================== 🐛 DEBUG ====================

func print_party_status() -> void:
	print("╔═══════════════════════════════════════╗")
	print("║  AI Party Status                      ║")
	print("╠═══════════════════════════════════════╣")
	print("  Composition: ", ai_composition)
	print("  Total AI: ", get_total_ai_count(), "/", max_ai_characters_solo)
	print("  Active AI characters: ", get_ai_characters().size())
	print("  Selected companions: ")
	for companion in get_selected_companions():
		print("    - ", companion.name, " (", companion.role, ")")
	print("╚═══════════════════════════════════════╝")
