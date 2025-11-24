extends Resource
class_name CombatStats

## Resource para estadísticas de combate
## Permite configurar stats en el inspector y reutilizar configuraciones

@export_group("Health")
## Puntos de vida máximos del personaje
@export var max_hp: int = 10

## Regeneración de HP por segundo (0 = sin regeneración)
@export var hp_regen_rate: float = 0.0

@export_group("Movement")
## Velocidad máxima de movimiento en píxeles por segundo
@export var move_speed: int = 100

## Aceleración del movimiento (qué tan rápido alcanza la velocidad máxima)
@export var acceleration: int = 40

@export_group("Combat")
## Daño base que inflige el personaje
@export var base_damage: int = 1

## Fuerza del empuje al golpear (knockback)
@export var knockback_force: int = 300

## Distancia máxima de ataque en píxeles
@export var attack_range: float = 100.0

## Tiempo de espera entre ataques en segundos
@export var attack_cooldown: float = 1.0

@export_group("Defense")
## Tiempo de recuperación tras recibir knockback en segundos
@export var knockback_recovery: float = 0.3

## Tiempo de invulnerabilidad tras recibir daño (0 = ninguna)
@export var invulnerability_time: float = 0.0

## Crear una copia del resource
func duplicate_stats() -> CombatStats:
	var new_stats = CombatStats.new()
	
	new_stats.max_hp = max_hp
	new_stats.hp_regen_rate = hp_regen_rate
	new_stats.move_speed = move_speed
	new_stats.acceleration = acceleration
	new_stats.base_damage = base_damage
	new_stats.knockback_force = knockback_force
	new_stats.attack_range = attack_range
	new_stats.attack_cooldown = attack_cooldown
	new_stats.knockback_recovery = knockback_recovery
	new_stats.invulnerability_time = invulnerability_time
	
	return new_stats

## Aplicar multiplicadores (para buffs/debuffs)
func apply_multiplier(stat_name: String, multiplier: float) -> void:
	match stat_name:
		"move_speed":
			move_speed = int(move_speed * multiplier)
		"base_damage":
			base_damage = int(base_damage * multiplier)
		"attack_cooldown":
			attack_cooldown = attack_cooldown * multiplier
		"knockback_force":
			knockback_force = int(knockback_force * multiplier)
		_:
			push_warning("Unknown stat: ", stat_name)
