extends Node

## Constantes globales del juego - ✅ ACTUALIZADO para nuevo sistema multiplayer

# ==================== 🎯 CAPAS DE COLISIÓN (BITS) ====================

const LAYER_BITS = {
	"WORLD": 0,
	"PLAYERS": 1,
	"ENEMIES": 2,
	"PROJECTILES": 3,
	"PICKUPS": 4,
	"TRIGGERS": 5
}

const LAYERS = {
	"WORLD": 1,
	"PLAYERS": 2,
	"ENEMIES": 4,
	"PROJECTILES": 8,
	"PICKUPS": 16,
	"TRIGGERS": 32
}

# ==================== 🎭 CONFIGURACIONES DE COLISIÓN POR TIPO ====================

const COLLISION_CONFIG = {
	"player": {
		"layer": LAYERS.PLAYERS,
		"mask": LAYERS.WORLD | LAYERS.ENEMIES | LAYERS.PICKUPS
	},
	"player_hitbox": {
		"layer": 0,
		"mask": LAYERS.ENEMIES
	},
	"player_projectile": {
		"layer": LAYERS.PROJECTILES,
		"mask": LAYERS.WORLD | LAYERS.ENEMIES
	},
	"healing_projectile": {
		"layer": LAYERS.PROJECTILES,
		"mask": LAYERS.WORLD | LAYERS.PLAYERS
	},
	"enemy": {
		"layer": LAYERS.ENEMIES,
		"mask": LAYERS.WORLD | LAYERS.PLAYERS | LAYERS.ENEMIES
	},
	"enemy_hitbox": {
		"layer": 0,
		"mask": LAYERS.PLAYERS
	},
	"enemy_projectile": {
		"layer": LAYERS.PROJECTILES,
		"mask": LAYERS.WORLD | LAYERS.PLAYERS
	},
	"boss": {
		"layer": LAYERS.ENEMIES,
		"mask": LAYERS.WORLD | LAYERS.PLAYERS
	},
	"boss_hitbox": {
		"layer": 0,
		"mask": LAYERS.PLAYERS
	}
}

# ==================== 🛠️ FUNCIONES HELPER DE COLISIÓN ====================

static func setup_collision(node: CollisionObject2D, config_name: String) -> void:
	if not COLLISION_CONFIG.has(config_name):
		push_error("Collision config '%s' no existe!" % config_name)
		return
	
	var config = COLLISION_CONFIG[config_name]
	node.collision_layer = config.layer
	node.collision_mask = config.mask

static func enable_layer(current: int, layer_name: String) -> int:
	if not LAYERS.has(layer_name):
		push_error("Layer '%s' no existe!" % layer_name)
		return current
	return current | LAYERS[layer_name]

static func disable_layer(current: int, layer_name: String) -> int:
	if not LAYERS.has(layer_name):
		push_error("Layer '%s' no existe!" % layer_name)
		return current
	return current & ~LAYERS[layer_name]

static func has_layer(mask: int, layer_name: String) -> bool:
	if not LAYERS.has(layer_name):
		return false
	return (mask & LAYERS[layer_name]) != 0

static func can_collide(obj_a: CollisionObject2D, obj_b: CollisionObject2D) -> bool:
	return (obj_a.collision_mask & obj_b.collision_layer) != 0 and \
		   (obj_a.collision_layer & obj_b.collision_mask) != 0

# ==================== 🌐 CONSTANTES DE RED (✅ ACTUALIZADO) ====================

const NETWORK = {
	# Puertos
	"default_port": 3500,
	"broadcast_port": 3501,
	"websocket_port": 8080,
	
	# Límites
	"max_players": 4,
	"server_timeout": 5.0,
	
	# Sincronización
	"sync_interval": 0.05,
	"position_threshold": 2.0,
	"velocity_threshold": 10.0,
	
	# Interpolación
	"interpolation_enabled": true,
	"interpolation_speed": 0.3,
	
	# Predicción del cliente
	"client_prediction": true,
	"reconciliation_threshold": 50.0
}

# ==================== 🖥️ DETECCIÓN DE PLATAFORMA (✅ ACTUALIZADO) ====================

## Detectar si estamos en headless server
static func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"

## Detectar si estamos en HTML5
static func is_web() -> bool:
	return OS.has_feature("web")

## ⚠️ DEPRECADO - Usar NetworkBridge en su lugar
static func should_use_websocket() -> bool:
	push_warning("should_use_websocket() is deprecated. Use NetworkBridge instead.")
	return is_web() or is_headless()

## Obtener tipo de deployment
static func get_deployment_mode() -> String:
	if is_headless():
		return "HEADLESS_SERVER"
	elif is_web():
		return "WEB_CLIENT"
	else:
		return "DESKTOP"

# ==================== 🆕 HELPERS PARA NETWORK BRIDGE ====================

## Determinar modo de red recomendado según plataforma
static func get_recommended_network_mode() -> int:  # NetworkTypes.NetworkMode
	if is_web():
		return 3  # NetworkTypes.NetworkMode.ONLINE_WEBSOCKET
	elif is_headless():
		return 3  # NetworkTypes.NetworkMode.ONLINE_WEBSOCKET
	else:
		return 1  # NetworkTypes.NetworkMode.LOCAL_LAN (default para desktop)

## Verificar si puede usar LAN Discovery
static func can_use_lan_discovery() -> bool:
	return not is_web() and not is_headless()

# ==================== RESTO DE CONSTANTES (sin cambios) ====================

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
