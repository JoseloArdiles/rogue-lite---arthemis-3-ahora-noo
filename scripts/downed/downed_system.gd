extends Node
class_name DownedSystem

## Sistema centralizado de gestión de personajes derribados
## Maneja: estado de derribado, reanimación, timers, condiciones de muerte

# Configuración
@export var config: DownedConfig
var character_original_speeds: Dictionary = {} 
var is_processing_enabled: bool = true
# Escena del indicador visual
const REVIVE_INDICATOR_SCENE = preload("res://scenes/ui/revive_indicator.tscn")

# Estructura de datos para trackear personajes derribados
class DownedCharacterData:
	var character: Character
	var bleedout_timer: float
	var times_downed: int
	var is_being_revived: bool
	var revive_progress: float
	var reviving_characters: Array[Character]
	var indicator: Node2D  
	var original_speed: int
	
	func _init(c: Character, time: float):
		character = c
		bleedout_timer = time
		times_downed = 0
		is_being_revived = false
		revive_progress = 0.0
		reviving_characters = []
		indicator = null
		original_speed = 0

# Diccionario de personajes derribados
var downed_characters: Dictionary = {}  # Character -> DownedCharacterData

# Señales
signal character_downed(character: Character)
signal character_reviving(character: Character, reviver: Character)
signal character_revived(character: Character)
signal character_bled_out(character: Character)
signal all_players_downed()

func _ready() -> void:
	# Cargar configuración por defecto si no está asignada
	if not config:
		var config_path = "res://resources/default_downed_config.tres"
		if ResourceLoader.exists(config_path):
			config = load(config_path)
		else:
			config = DownedConfig.new()
			push_warning("DownedSystem: Using default DownedConfig")
	
	add_to_group("downed_system")
	print("DownedSystem initialized with config")

func _process(delta: float) -> void:
	if not is_processing_enabled:
		return
	
	if not config.enable_downed_system:
		return
	
	# Actualizar todos los personajes derribados
	for character in downed_characters.keys():
		if not is_instance_valid(character):
			downed_characters.erase(character)
			continue
		
		var data: DownedCharacterData = downed_characters[character]
		_update_downed_character(character, data, delta)

func _update_downed_character(character: Character, data: DownedCharacterData, delta: float) -> void:
	# 1. Actualizar timer de desangrado
	data.bleedout_timer -= delta
	
	# 2. Verificar si murió por desangrado
	if data.bleedout_timer <= 0 and config.should_check_individual_timer():
		_character_bled_out(character, data)
		return
	
	# 3. Buscar aliados cercanos que puedan revivir
	_check_for_revivers(character, data)
	
	# 4. Actualizar progreso de reanimación
	if data.is_being_revived:
		data.revive_progress += delta / config.revive_time
		
		if data.revive_progress >= 1.0:
			_complete_revival(character, data)
	else:
		# Si no está siendo revivido, decrecer progreso gradualmente
		if config.reset_revive_progress_on_leave:
			data.revive_progress = max(0.0, data.revive_progress - delta * 2.0)
	
	# 5. Actualizar indicador visual
	if data.indicator and is_instance_valid(data.indicator):
		if data.indicator is ReviveIndicator:
			var bleedout_percent = data.bleedout_timer / config.get_adjusted_bleedout_time(data.times_downed)
			data.indicator.set_bleedout_progress(bleedout_percent)
			data.indicator.set_revive_progress(data.revive_progress)
	
	# 6. Aplicar movimiento de gateo
	if config.can_crawl:
		_apply_crawl_movement(character, data)


func stop_processing() -> void:
	"""Detener completamente el procesamiento del sistema"""
	is_processing_enabled = false
	set_process(false)
	
	# Detener todos los indicadores activos
	for character in downed_characters.keys():
		if downed_characters.has(character):
			var data: DownedCharacterData = downed_characters[character]
			if data.indicator and is_instance_valid(data.indicator):
				if data.indicator is ReviveIndicator:
					data.indicator.stop_processing()
	
	print("🛑 DownedSystem: Processing stopped")

func resume_processing() -> void:
	"""Reanudar el procesamiento del sistema"""
	is_processing_enabled = true
	set_process(true)
	print("▶️ DownedSystem: Processing resumed")
## Poner a un personaje en estado derribado
func down_character(character: Character) -> void:
	print("🔻 down_character() called for: ", character.name)
	print("   ↳ Config enabled: ", config.enable_downed_system)
	
	# ✅ CORREGIDO: Usar AudioManager.config en lugar de AudioManager.audio_config
	AudioManager.play_sfx_at_position(
		"downed/player_downed",
		character.global_position,
		AudioManager.config.vol_downed,  # ✅ Correcto
		"downed"
	)

	if not config.enable_downed_system:
		print("   ↳ System disabled, killing character")
		character.die()
		return
	
	# Verificar si ya está derribado
	if is_character_downed(character):
		print("   ↳ Already downed, ignoring")
		return
	
	print("   ↳ Proceeding with downed state...")
	
	# Verificar si puede ser derribado nuevamente
	var times_downed = 0
	if downed_characters.has(character):
		times_downed = downed_characters[character].times_downed
	
	if not config.can_be_downed_again(times_downed):
		print("   ↳ Max downs reached, dying permanently")
		character.die()
		return
	
	# 🔴 CRÍTICO: Setear HP a 1 INMEDIATAMENTE para evitar muerte
	character.current_hp = 1
	print("   ↳ HP set to 1 to prevent death")
	
	# 🔴 CRÍTICO: Marcar como derribado ANTES de cualquier otra cosa
	character.set_meta("is_downed", true)
	print("   ↳ Marked as downed")
	
	# 🔴 NUEVO: Guardar la velocidad original SOLO la primera vez
	if not character_original_speeds.has(character):
		character_original_speeds[character] = character.combat_stats.move_speed
		print("   ↳ Saved original speed: ", character_original_speeds[character])
	
	# Crear datos del personaje derribado
	var bleedout_time = config.get_adjusted_bleedout_time(times_downed)
	var data = DownedCharacterData.new(character, bleedout_time)
	data.times_downed = times_downed + 1
	data.original_speed = character_original_speeds[character]
	
	downed_characters[character] = data
	
	# Aplicar efectos visuales
	_apply_downed_visuals(character, data)
	
	# Crear indicador
	_create_indicator(character, data)
	
	# Emitir señal de HP cambiado
	character.health_changed.emit(character.current_hp, character.combat_stats.max_hp)
	
	# Emitir señal
	character_downed.emit(character)
	
	# Enviar mensaje contextual
	if config.send_downed_message:
		_send_downed_message(character)
	
	# Verificar si todos están derribados
	if config.should_check_team_wipe():
		_check_team_wipe()
	
	print("    ", character.name, " is now downed (", data.times_downed, " times)")

func _check_for_revivers(character: Character, data: DownedCharacterData) -> void:
	if data.reviving_characters.size() > 0:
		print("💚 ", character.name, " being revived by: ", data.reviving_characters.size(), " allies")
		print("   Progress: ", data.revive_progress * 100, "%")
	data.reviving_characters.clear()
	
	# Buscar aliados vivos cercanos
	var allies = get_tree().get_nodes_in_group("playable_character")
	allies = allies.filter(func(ally): return not ally is Enemy)
	
	for ally in allies:
		if not ally is Character or not is_instance_valid(ally):
			continue
		
		# No puede revivirlo si está muerto o derribado
		if ally.is_dead or is_character_downed(ally):
			continue
		
		# No puede revivirse a sí mismo
		if ally == character:
			continue
		
		# Verificar distancia
		var distance = character.global_position.distance_to(ally.global_position)
		
		if distance <= config.revive_distance:
			data.reviving_characters.append(ally)
	
	# Actualizar estado de reanimación
	var was_being_revived = data.is_being_revived
	data.is_being_revived = not data.reviving_characters.is_empty()
	
	# Emitir señal si empezó a ser revivido
	if data.is_being_revived and not was_being_revived:
		for reviver in data.reviving_characters:
			character_reviving.emit(character, reviver)

func _complete_revival(character: Character, data: DownedCharacterData) -> void:
	# Remover de la lista de derribados
	downed_characters.erase(character)
	
	# ✅ CORREGIDO: Usar AudioManager.config
	AudioManager.play_sfx_at_position(
		"downed/revive_complete",
		character.global_position,
		AudioManager.config.vol_downed,  # ✅ Correcto
		"downed"
	)
	
	# Restaurar HP
	var revive_hp = config.get_revive_hp(character.combat_stats.max_hp)
	character.current_hp = revive_hp
	character.health_changed.emit(character.current_hp, character.combat_stats.max_hp)
	
	# Remover meta
	character.remove_meta("is_downed")
	
	# 🔴 CRÍTICO: Restaurar velocidad a la ORIGINAL guardada globalmente
	character.combat_stats.move_speed = character_original_speeds[character]
	print("   ↳ Restored speed to: ", character_original_speeds[character])
	
	# Remover efectos visuales
	_remove_downed_visuals(character, data)
	
	# Destruir indicador
	if data.indicator and is_instance_valid(data.indicator):
		if data.indicator is ReviveIndicator:
			data.indicator.hide_indicator()
			await get_tree().create_timer(0.3).timeout
			if is_instance_valid(data.indicator):
				data.indicator.queue_free()
	
	# Aplicar invulnerabilidad temporal
	if config.invulnerability_after_revive:
		_apply_temporary_invulnerability(character)
	
	# Aplicar regeneración rápida
	if config.hp_regen_after_revive:
		_apply_hp_regeneration(character)
	
	# Emitir señal
	character_revived.emit(character)
	
	# Enviar mensaje
	if config.send_revived_message:
		_send_revived_message(character)
	
	print(character.name, " has been revived!")

func _character_bled_out(character: Character, data: DownedCharacterData) -> void:
	# Remover de derribados
	downed_characters.erase(character)
	
	# 🔴 NUEVO: Restaurar velocidad antes de morir
	character.combat_stats.move_speed = character_original_speeds.get(character, character.combat_stats.move_speed)
	print("   ↳ Restored speed before death: ", character.combat_stats.move_speed)
	
	# ✅ CORREGIDO: Usar AudioManager.config
	AudioManager.play_sfx_at_position(
		"downed/bleedout_death",
		character.global_position,
		AudioManager.config.vol_downed + 3.0,  # ✅ Correcto
		"downed"
	)
	
	# Matar definitivamente
	character.remove_meta("is_downed")
	character.die()
	
	# Limpiar indicador
	if data.indicator and is_instance_valid(data.indicator):
		data.indicator.queue_free()
	
	# 🔴 NUEVO: Limpiar velocidad guardada
	character_original_speeds.erase(character)
	
	# Emitir señal
	character_bled_out.emit(character)
	
	# Verificar team wipe
	if config.should_check_team_wipe():
		_check_team_wipe()
	
	print(character.name, " bled out and died permanently")

func _on_character_death(character: Character) -> void:
	"""Limpieza cuando un personaje muere por cualquier causa"""
	if character_original_speeds.has(character):
		character_original_speeds.erase(character)
		print("   ↳ Cleaned up original speed data for: ", character.name)
	
	if downed_characters.has(character):
		downed_characters.erase(character)

func _apply_downed_visuals(character: Character, _data: DownedCharacterData) -> void:
	# Tintar sprite
	if character.animated_sprite:
		character.animated_sprite.modulate = config.downed_tint_color
	
	# Reducir escala ligeramente (simular estar en el suelo)
	character.scale = Vector2(0.9, 0.9)

func _remove_downed_visuals(character: Character, _data: DownedCharacterData) -> void:
	var tween: Tween
	
	# Restaurar color
	if character.animated_sprite:
		tween = character.create_tween()
		tween.tween_property(character.animated_sprite, "modulate", Color.WHITE, 0.5)
	
	# Restaurar escala
	tween = character.create_tween()
	tween.tween_property(character, "scale", Vector2.ONE, 0.3)

func _create_indicator(character: Character, data: DownedCharacterData) -> void:
	data.indicator = REVIVE_INDICATOR_SCENE.instantiate()
	
	if not data.indicator:
		push_warning("Failed to instantiate ReviveIndicator")
		return
	
	# Asignar config
	if data.indicator is ReviveIndicator:
		data.indicator.config = config
	
	character.add_child(data.indicator)
	
	# Mostrar indicador
	if data.indicator is ReviveIndicator:
		data.indicator.show_indicator()

func _apply_crawl_movement(character: Character, data: DownedCharacterData) -> void:
	# Reducir velocidad de movimiento
	var crawl_speed = int(data.original_speed * config.crawl_speed_multiplier)
	character.combat_stats.move_speed = crawl_speed

func _apply_temporary_invulnerability(character: Character) -> void:
	# Marcar como invulnerable temporalmente
	character.set_meta("is_invulnerable", true)
	
	# Efecto visual de invulnerabilidad (parpadeo)
	if character.animated_sprite:
		var tween = character.create_tween()
		tween.set_loops(int(config.invulnerability_duration * 4))
		tween.tween_property(character.animated_sprite, "modulate:a", 0.3, 0.125)
		tween.tween_property(character.animated_sprite, "modulate:a", 1.0, 0.125)
	
	# Timer para remover invulnerabilidad
	await get_tree().create_timer(config.invulnerability_duration).timeout
	
	if is_instance_valid(character):
		character.remove_meta("is_invulnerable")
		print(character.name, " invulnerability ended")

func _apply_hp_regeneration(character: Character) -> void:
	var regen_timer = 0.0
	var regen_interval = 1.0  # Cada segundo
	
	while regen_timer < config.hp_regen_duration:
		await get_tree().create_timer(regen_interval).timeout
		
		if not is_instance_valid(character) or character.is_dead:
			break
		
		character.heal(config.hp_regen_rate)
		regen_timer += regen_interval

func _check_team_wipe() -> void:
	var all_downed_or_dead = true
	var characters = get_tree().get_nodes_in_group("playable_character")
	
	for c in characters:
		if not c is Character or not is_instance_valid(c):
			continue
		
		# Si hay al menos un personaje vivo y no derribado, no es team wipe
		if not c.is_dead and not is_character_downed(c):
			all_downed_or_dead = false
			break
	
	if all_downed_or_dead:
		all_players_downed.emit()
		_trigger_game_over()

func _trigger_game_over() -> void:
	print("GAME OVER: All players downed!")
	
	# Notificar al RoundManager
	var round_manager = get_tree().get_first_node_in_group("round_manager")
	if round_manager and round_manager.has_method("_on_player_died"):
		round_manager._on_player_died()

func _send_downed_message(character: Character) -> void:
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	if not hud_manager or not hud_manager.has_method("send_message"):
		return
	
	var message = config.get_downed_message()
	var char_type = character.get_character_type()
	hud_manager.send_message(message, character.name, char_type, true)

func _send_revived_message(character: Character) -> void:
	var hud_manager = get_tree().get_first_node_in_group("hud_manager")
	if not hud_manager or not hud_manager.has_method("send_message"):
		return
	
	var message = config.get_revived_message()
	var char_type = character.get_character_type()
	hud_manager.send_message(message, character.name, char_type, true)

## Verificar si un personaje está derribado
func is_character_downed(character: Character) -> bool:
	return character.has_meta("is_downed") and character.get_meta("is_downed") == true

## Obtener datos de un personaje derribado
func get_downed_data(character: Character) -> DownedCharacterData:
	return downed_characters.get(character, null)

## Obtener lista de todos los personajes derribados
func get_all_downed_characters() -> Array[Character]:
	var result: Array[Character] = []
	for c in downed_characters.keys():
		if is_instance_valid(c):
			result.append(c)
	return result

## Obtener cantidad de personajes derribados
func get_downed_count() -> int:
	return downed_characters.size()

## Forzar revivir a un personaje (para debugging o eventos especiales)
func force_revive(character: Character) -> void:
	if not downed_characters.has(character):
		return
	
	var data = downed_characters[character]
	data.revive_progress = 1.0
	_complete_revival(character, data)
