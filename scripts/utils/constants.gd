extends Node

## Constantes globales del juego - SISTEMA DE COLISIONES MEJORADO

# ==================== 🎯 CAPAS DE COLISIÓN (BITS) ====================

## Definición de bits individuales (0-31)
const LAYER_BITS = {
	"WORLD": 0,        # Bit 0 (valor: 1)
	"PLAYERS": 1,      # Bit 1 (valor: 2)
	"ENEMIES": 2,      # Bit 2 (valor: 4)
	"PROJECTILES": 3,  # Bit 3 (valor: 8)
	"PICKUPS": 4,      # Bit 4 (valor: 16)
	"TRIGGERS": 5      # Bit 5 (valor: 32)
}

## Valores de las capas (powers of 2)
const LAYERS = {
	"WORLD": 1,        # 2^0 = 1
	"PLAYERS": 2,      # 2^1 = 2
	"ENEMIES": 4,      # 2^2 = 4
	"PROJECTILES": 8,  # 2^3 = 8
	"PICKUPS": 16,     # 2^4 = 16
	"TRIGGERS": 32     # 2^5 = 32
}

# ==================== 🎭 CONFIGURACIONES DE COLISIÓN POR TIPO ====================

## Configuración para cada tipo de entidad
const COLLISION_CONFIG = {
	# JUGADORES (Knight, Archer, Cleric)
	"player": {
		"layer": LAYERS.PLAYERS,                              # Está en: Players
		"mask": LAYERS.WORLD | LAYERS.ENEMIES | LAYERS.PICKUPS  # Colisiona con: World + Enemies + Pickups
	},
	
	# HITBOX DE JUGADOR (espadas, etc)
	"player_hitbox": {
		"layer": 0,                      # No está en ninguna capa física
		"mask": LAYERS.ENEMIES           # Solo detecta: Enemies
	},
	
	# PROYECTILES DE JUGADOR (flechas)
	"player_projectile": {
		"layer": LAYERS.PROJECTILES,                # Está en: Projectiles
		"mask": LAYERS.WORLD | LAYERS.ENEMIES       # Colisiona con: World + Enemies
	},
	
	# PROYECTILES DE CURACIÓN (healing cup)
	"healing_projectile": {
		"layer": LAYERS.PROJECTILES,                # Está en: Projectiles
		"mask": LAYERS.WORLD | LAYERS.PLAYERS       # Colisiona con: World + Players
	},
	
	# ENEMIGOS
	"enemy": {
		"layer": LAYERS.ENEMIES,                    # Está en: Enemies
		"mask": LAYERS.WORLD | LAYERS.PLAYERS       # Colisiona con: World + Players
	},
	
	# HITBOX DE ENEMIGO
	"enemy_hitbox": {
		"layer": 0,                      # No está en ninguna capa física
		"mask": LAYERS.PLAYERS           # Solo detecta: Players
	},
	
	# PROYECTILES DE ENEMIGO (clips, papers del boss)
	"enemy_projectile": {
		"layer": LAYERS.PROJECTILES,                # Está en: Projectiles
		"mask": LAYERS.WORLD | LAYERS.PLAYERS       # Colisiona con: World + Players
	},
	
	# BOSS (extensión de enemy)
	"boss": {
		"layer": LAYERS.ENEMIES,                    # Está en: Enemies
		"mask": LAYERS.WORLD | LAYERS.PLAYERS       # Colisiona con: World + Players
	},
	
	# HITBOX DEL BOSS (body slam, etc)
	"boss_hitbox": {
		"layer": 0,                      # No está en ninguna capa física
		"mask": LAYERS.PLAYERS           # Solo detecta: Players
	}
}

# ==================== 🛠️ FUNCIONES HELPER DE COLISIÓN ====================

## Configurar collision_layer y collision_mask de un nodo
static func setup_collision(node: CollisionObject2D, config_name: String) -> void:
	if not COLLISION_CONFIG.has(config_name):
		push_error("Collision config '%s' no existe!" % config_name)
		return
	
	var config = COLLISION_CONFIG[config_name]
	node.collision_layer = config.layer
	node.collision_mask = config.mask
	
	print(" Collision configured: %s | Layer: %d | Mask: %d" % [node.name, config.layer, config.mask])

## Habilitar una capa específica (por bit)
static func enable_layer(current: int, layer_name: String) -> int:
	if not LAYERS.has(layer_name):
		push_error("Layer '%s' no existe!" % layer_name)
		return current
	return current | LAYERS[layer_name]

## Deshabilitar una capa específica (por bit)
static func disable_layer(current: int, layer_name: String) -> int:
	if not LAYERS.has(layer_name):
		push_error("Layer '%s' no existe!" % layer_name)
		return current
	return current & ~LAYERS[layer_name]

## Verificar si una capa está habilitada
static func has_layer(mask: int, layer_name: String) -> bool:
	if not LAYERS.has(layer_name):
		return false
	return (mask & LAYERS[layer_name]) != 0

## Verificar si dos objetos pueden colisionar
static func can_collide(obj_a: CollisionObject2D, obj_b: CollisionObject2D) -> bool:
	return (obj_a.collision_mask & obj_b.collision_layer) != 0 and \
		   (obj_a.collision_layer & obj_b.collision_mask) != 0

## Imprimir configuración de colisión (debug)
static func debug_collision(node: CollisionObject2D) -> void:
	print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
	print("🔍 Collision Debug: %s" % node.name)
	print("  Layer: %d (binary: %s)" % [node.collision_layer, _int_to_binary(node.collision_layer)])
	print("  Mask:  %d (binary: %s)" % [node.collision_mask, _int_to_binary(node.collision_mask)])
	print("  Layer names: %s" % _get_layer_names(node.collision_layer))
	print("  Mask names:  %s" % _get_layer_names(node.collision_mask))
	print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")

## Helper: Convertir int a binario legible
static func _int_to_binary(value: int) -> String:
	var binary = ""
	for i in range(32):
		binary = str(value & 1) + binary
		value >>= 1
		if i % 8 == 7 and i < 31:
			binary = "_" + binary
	return "0b" + binary

## Helper: Obtener nombres de las capas activas
static func _get_layer_names(mask: int) -> Array[String]:
	var names: Array[String] = []
	for layer_name in LAYERS:
		if (mask & LAYERS[layer_name]) != 0:
			names.append(layer_name)
	return names

# ==================== RESTO DE CONSTANTES (mantenidas) ====================

const GROUPS = {
	"playable_character": "playable_character",
	"enemies": "enemies",
	"projectiles": "projectiles",
	"knight": "knight",
	"archer": "archer",
	"cleric": "cleric",
	"ui_layer": "ui_layer",
	"hud_manager": "hud_manager",
	"round_manager": "round_manager",
	"enemy_spawner": "enemy_spawner"
}

const COMBAT = {
	"default_damage": 1,
	"default_knockback": 300,
	"default_speed": 100,
	"invulnerability_time": 0.0,
	"knockback_recovery": 0.3
}

const ROUNDS = {
	"total_rounds": 10,
	"boss_round": 11,
	"base_duration": 60.0,
	"duration_increase": 5.0,
	"break_duration": 10.0
}

const SPAWNING = {
	"base_spawn_rate": 2.0,
	"spawn_rate_increase": 0.5,
	"base_max_enemies": 20,
	"max_enemies_increase": 5,
	"spawn_margin": 100.0,
	"min_distance_from_player": 300.0
}

const AI = {
	"max_ai_solo": 2,
	"max_total_multiplayer": 4,
	"reaction_time": 0.2,
	"update_interval": 0.1,
	"target_search_radius": 500.0
}

const NETWORK = {
	"default_port": 3500,
	"broadcast_port": 3501,
	"max_players": 4,
	"server_timeout": 3.0,
	"sync_interval": 0.1,
	"position_threshold": 1.0,
	"velocity_threshold": 5.0
}

const UI = {
	"fade_duration": 0.3,
	"animation_duration": 0.3,
	"message_lifetime": 5.0,
	"max_messages": 5,
	"health_bar_drain_speed": 20.0,
	"health_bar_delay": 0.5
}

const COLORS = {
	"knight": Color(1.0, 0.3, 0.3),
	"archer": Color(0.3, 1.0, 0.3),
	"cleric": Color(0.3, 0.8, 1.0),
	"common": Color(1.0, 1.0, 1.0),
	"health_full": Color(0.0, 1.0, 0.0),
	"health_mid": Color(1.0, 1.0, 0.0),
	"health_low": Color(1.0, 0.0, 0.0),
	"ui_accent": Color(0.8, 0.6, 0.3),
	"ui_bg": Color(0.1, 0.1, 0.1, 0.9),
	"ui_border": Color(0.8, 0.6, 0.3)
}

static func get_health_color(hp_percent: float) -> Color:
	if hp_percent > 0.6:
		return COLORS.health_full
	elif hp_percent > 0.3:
		return COLORS.health_mid
	else:
		return COLORS.health_low

static func get_character_color(character_type: String) -> Color:
	return COLORS.get(character_type, COLORS.common)
