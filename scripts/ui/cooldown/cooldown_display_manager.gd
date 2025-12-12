extends CanvasLayer
class_name CooldownDisplayManager

## 🎯 MANAGER DE INDICADORES DE COOLDOWN
## Gestiona todos los indicadores de cooldown visibles en pantalla

# ==================== 📦 CONFIGURACIONES ====================
@export_group("Cooldown Configs")
## Configuración para ataque básico (todos los personajes)
@export var basic_attack_config: CooldownIndicatorConfig

## Configuración específica para Knight
@export var knight_config: CooldownIndicatorConfig

## Configuración específica para Archer
@export var archer_config: CooldownIndicatorConfig

## Configuración específica para Cleric
@export var cleric_config: CooldownIndicatorConfig

@export_group("Settings")
## Activar indicadores de cooldown
@export var enabled: bool = true

## Actualizar posiciones en resize de ventana
@export var responsive: bool = true

# ==================== 📊 ESTADO ====================
var active_indicators: Dictionary = {}  # {ability_name: CooldownIndicator}
var monitored_character: Character = null

# ==================== ⚙️ SETUP ====================

func _ready() -> void:
	add_to_group("cooldown_manager")
	await get_tree().create_timer(16.0).timeout
	# Conectar a resize de viewport
	if responsive:
		get_viewport().size_changed.connect(_on_viewport_resized)
	
	# Buscar personaje activo
	call_deferred("_find_active_character")
	
	print("CooldownDisplayManager initialized")



func _find_active_character() -> void:
	await get_tree().create_timer(0.5).timeout
	
	# Intentar PlayerManager
	if has_node("/root/PlayerManager"):
		var player_manager = get_node("/root/PlayerManager")
		monitored_character = player_manager.get_active_character()
	
	# Fallback: buscar manualmente
	if not monitored_character:
		var characters = get_tree().get_nodes_in_group("playable_character")
		for c in characters:
			if c.is_in_group("playable_character") and not c.is_in_group("ai_character"):
				monitored_character = c
				break
	
	if monitored_character:
		_setup_character_indicators()
		print("✅ CooldownDisplayManager: Monitoring ", monitored_character.name)
	else:
		push_error("CooldownDisplayManager: No character found to monitor")

# ==================== 🎭 CHARACTER SETUP ====================

func _setup_character_indicators() -> void:
	if not monitored_character or not enabled:
		return
	
	# Determinar configuración según tipo de personaje
	var char_config: CooldownIndicatorConfig
	
	if monitored_character is Knight:
		char_config = knight_config if knight_config else basic_attack_config
		_create_indicator("sword_attack", char_config, "Sword Attack")
	
	elif monitored_character is Archer:
		char_config = archer_config if archer_config else basic_attack_config
		_create_indicator("arrow_attack", char_config, "Arrow")
	
	elif monitored_character is Cleric:
		char_config = cleric_config if cleric_config else basic_attack_config
		_create_indicator("healing_cup", char_config, "Heal")
	
	else:
		# Personaje genérico
		char_config = basic_attack_config
		_create_indicator("basic_attack", char_config, "Attack")

# ==================== 🏗️ CREAR INDICADORES ====================

func _create_indicator(
	ability_name: String,
	indicator_config: CooldownIndicatorConfig,
	display_name: String = ""
) -> CooldownIndicator:
	
	if not indicator_config:
		push_warning("CooldownDisplayManager: No config for ", ability_name)
		return null
	
	var indicator: CooldownIndicator
	
	# Crear indicador según tipo
	match indicator_config.type:
		CooldownIndicatorConfig.IndicatorType.RADIAL:
			indicator = RadialCooldownIndicator.new()
		CooldownIndicatorConfig.IndicatorType.BAR:
			indicator = BarCooldownIndicator.new()
		CooldownIndicatorConfig.IndicatorType.NUMBER:
			indicator = NumberCooldownIndicator.new()
		CooldownIndicatorConfig.IndicatorType.PULSE:
			var pulse_class = load("res://scripts/ui/cooldown/number_and_pulse_indicators.gd")
			indicator = pulse_class.PulseCooldownIndicator.new()
		CooldownIndicatorConfig.IndicatorType.COMBINED:
			indicator = _create_combined_indicator(indicator_config)
	
	if not indicator:
		push_error("Failed to create indicator for ", ability_name)
		return null
	
	# Configurar
	indicator.config = indicator_config
	indicator.name = ability_name + "_indicator"
	
	# Añadir al árbol
	add_child(indicator)
	
	# Configurar nombre
	if not display_name.is_empty():
		indicator.set_ability_name(display_name)
	
	# Registrar
	active_indicators[ability_name] = indicator
	
	print("✅ Created cooldown indicator: ", ability_name)
	
	return indicator

## Crear indicador combinado (múltiples tipos)
func _create_combined_indicator(indicator_config: CooldownIndicatorConfig) -> Control:
	var container = Control.new()
	
	# Crear sub-indicadores según flags
	if indicator_config.is_type_enabled(CooldownIndicatorConfig.IndicatorType.RADIAL):
		var radial = RadialCooldownIndicator.new()
		radial.config = indicator_config
		container.add_child(radial)
	
	if indicator_config.is_type_enabled(CooldownIndicatorConfig.IndicatorType.BAR):
		var bar = BarCooldownIndicator.new()
		bar.config = indicator_config
		container.add_child(bar)
	
	if indicator_config.is_type_enabled(CooldownIndicatorConfig.IndicatorType.NUMBER):
		var number = NumberCooldownIndicator.new()
		number.config = indicator_config
		container.add_child(number)
	
	return container

# ==================== 🔄 UPDATE ====================

func _process(_delta: float) -> void:
	if not monitored_character or not enabled:
		return
	
	_update_character_cooldowns()

func _update_character_cooldowns() -> void:
	# Actualizar cooldowns según tipo de personaje
	if monitored_character is Knight:
		_update_knight_cooldown()
	elif monitored_character is Archer:
		_update_archer_cooldown()
	elif monitored_character is Cleric:
		_update_cleric_cooldown()

func _update_knight_cooldown() -> void:
	if not active_indicators.has("sword_attack"):
		return
	
	var indicator = active_indicators["sword_attack"]
	
	# Knight usa can_attack + attack_cooldown_timer
	if not monitored_character.can_attack:
		var time_remaining = monitored_character.attack_cooldown_timer
		var max_cooldown = monitored_character.combat_stats.attack_cooldown
		
		indicator.force_update(time_remaining, max_cooldown)

func _update_archer_cooldown() -> void:
	if not active_indicators.has("arrow_attack"):
		return
	
	var indicator = active_indicators["arrow_attack"]
	
	# Verificar si tiene el timer expuesto
	if "shoot_cooldown_timer" in monitored_character:
		if not monitored_character.can_shoot and monitored_character.shoot_cooldown_timer > 0:
			var time_remaining = monitored_character.shoot_cooldown_timer
			var max_cooldown = monitored_character.combat_stats.attack_cooldown
			
			indicator.force_update(time_remaining, max_cooldown)
		elif monitored_character.can_shoot and not indicator.is_ready:
			indicator.reset()
	else:
		# Fallback: iniciar cuando detectemos que can_shoot cambió
		if not monitored_character.can_shoot and indicator.is_ready:
			indicator.start_cooldown(monitored_character.combat_stats.attack_cooldown)
		elif monitored_character.can_shoot and not indicator.is_ready:
			indicator.reset()

func _update_cleric_cooldown() -> void:
	if not active_indicators.has("healing_cup"):
		return
	
	var indicator = active_indicators["healing_cup"]
	
	# Verificar si tiene el timer expuesto
	if "throw_cooldown_timer" in monitored_character:
		if not monitored_character.can_throw and monitored_character.throw_cooldown_timer > 0:
			var time_remaining = monitored_character.throw_cooldown_timer
			var max_cooldown = monitored_character.combat_stats.attack_cooldown
			
			indicator.force_update(time_remaining, max_cooldown)
		elif monitored_character.can_throw and not indicator.is_ready:
			indicator.reset()
	else:
		# Fallback: iniciar cuando detectemos que can_throw cambió
		if not monitored_character.can_throw and indicator.is_ready:
			indicator.start_cooldown(monitored_character.combat_stats.attack_cooldown)
		elif monitored_character.can_throw and not indicator.is_ready:
			indicator.reset()

# ==================== 🎯 API PÚBLICA ====================

## Iniciar cooldown manualmente
func start_cooldown(ability_name: String, duration: float) -> void:
	if not active_indicators.has(ability_name):
		push_warning("No indicator for ability: ", ability_name)
		return
	
	var indicator = active_indicators[ability_name]
	indicator.start_cooldown(duration)

## Resetear cooldown (marcar como listo)
func reset_cooldown(ability_name: String) -> void:
	if not active_indicators.has(ability_name):
		return
	
	var indicator = active_indicators[ability_name]
	indicator.reset()

## Ocultar indicador
func hide_indicator(ability_name: String) -> void:
	if not active_indicators.has(ability_name):
		return
	
	var indicator = active_indicators[ability_name]
	indicator.hide()

## Mostrar indicador
func show_indicator(ability_name: String) -> void:
	if not active_indicators.has(ability_name):
		return
	
	var indicator = active_indicators[ability_name]
	indicator.show()

## Remover indicador
func remove_indicator(ability_name: String) -> void:
	if not active_indicators.has(ability_name):
		return
	
	var indicator = active_indicators[ability_name]
	indicator.queue_free()
	active_indicators.erase(ability_name)

## Cambiar personaje monitoreado
func set_monitored_character(character: Character) -> void:
	# Limpiar indicadores anteriores
	for indicator in active_indicators.values():
		if is_instance_valid(indicator):
			indicator.queue_free()
	
	active_indicators.clear()
	
	# Configurar nuevo personaje
	monitored_character = character
	_setup_character_indicators()

# ==================== 🔄 RESPONSIVE ====================

func _on_viewport_resized() -> void:
	# Reposicionar todos los indicadores
	for indicator in active_indicators.values():
		if is_instance_valid(indicator) and indicator.config:
			indicator._setup_position()
