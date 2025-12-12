@tool
extends EditorScript

## 🛠️ GENERADOR DE RECURSOS DE COOLDOWN
## Ejecuta este script en el editor para crear automáticamente los .tres
## Editor → Run Script → Seleccionar este archivo

const OUTPUT_DIR = "res://resources/cooldown_configs/"

func _run() -> void:

	
	# Crear directorio si no existe
	_ensure_directory_exists(OUTPUT_DIR)
	
	# Generar configs
	_generate_knight_config()
	_generate_archer_config()
	_generate_cleric_config()
	_generate_basic_config()
	
	print("\n✅ Generation Complete!")
	print("📁 Files saved to: ", OUTPUT_DIR)

# ==================== 🗡️ KNIGHT CONFIG ====================

func _generate_knight_config() -> void:
	var config = CooldownIndicatorConfig.new()
	
	# Tipo
	config.type = CooldownIndicatorConfig.IndicatorType.RADIAL
	config.show_combined = false
	
	# Posicionamiento
	config.anchor = CooldownIndicatorConfig.AnchorPosition.BOTTOM_RIGHT
	config.offset = Vector2(-100, -100)
	config.scale = 1.2
	
	# Radial
	config.radial_radius = 45.0
	config.radial_thickness = 8.0
	config.radial_cooldown_color = Color(0.9, 0.15, 0.15, 0.8)
	config.radial_ready_color = Color(1.0, 0.8, 0.0, 1.0)
	config.radial_clockwise = true
	config.radial_show_background = true
	config.radial_background_color = Color(0.15, 0.15, 0.15, 0.6)
	
	# Labels
	config.show_ability_name = true
	config.custom_ability_name = "SWORD"
	config.label_font_size = 14
	config.label_color = Color(1, 1, 1, 0.9)
	config.label_position = CooldownIndicatorConfig.LabelPosition.BELOW
	
	# Comportamiento
	config.hide_when_ready = false
	config.hide_when_dead = true
	config.use_fade_transition = true
	config.fade_duration = 0.25
	
	# Efectos
	config.show_ready_animation = true
	config.ready_animation = CooldownIndicatorConfig.ReadyAnimation.FLASH
	config.ready_animation_duration = 0.4
	
	_save_resource(config, "knight_cooldown.tres")

# ==================== 🏹 ARCHER CONFIG ====================

func _generate_archer_config() -> void:
	var config = CooldownIndicatorConfig.new()
	
	# Tipo
	config.type = CooldownIndicatorConfig.IndicatorType.BAR
	config.show_combined = false
	
	# Posicionamiento
	config.anchor = CooldownIndicatorConfig.AnchorPosition.BOTTOM_RIGHT
	config.offset = Vector2(-140, -60)
	config.scale = 1.0
	
	# Bar
	config.bar_orientation = CooldownIndicatorConfig.BarOrientation.HORIZONTAL
	config.bar_size = Vector2(100, 10)
	config.bar_cooldown_color = Color(0.3, 0.7, 0.2, 1.0)
	config.bar_ready_color = Color(0.2, 1.0, 0.3, 1.0)
	config.bar_background_color = Color(0.15, 0.15, 0.15, 0.8)
	config.bar_show_border = true
	config.bar_border_color = Color(0, 0, 0, 1)
	config.bar_border_width = 2
	
	# Labels
	config.show_ability_name = true
	config.custom_ability_name = "ARROW"
	config.label_font_size = 12
	config.label_position = CooldownIndicatorConfig.LabelPosition.ABOVE
	
	# Comportamiento
	config.hide_when_ready = false
	config.hide_when_dead = true
	config.use_fade_transition = true
	config.fade_duration = 0.3
	
	# Efectos
	config.show_ready_animation = true
	config.ready_animation = CooldownIndicatorConfig.ReadyAnimation.PULSE
	config.ready_animation_duration = 0.5
	
	_save_resource(config, "archer_cooldown.tres")

# ==================== 💙 CLERIC CONFIG ====================

func _generate_cleric_config() -> void:
	var config = CooldownIndicatorConfig.new()
	
	# Tipo
	config.type = CooldownIndicatorConfig.IndicatorType.COMBINED
	config.show_combined = true
	config.combined_types = 5  # RADIAL (1) + NUMBER (4)
	
	# Posicionamiento
	config.anchor = CooldownIndicatorConfig.AnchorPosition.BOTTOM_LEFT
	config.offset = Vector2(100, -100)
	config.scale = 1.1
	
	# Radial
	config.radial_radius = 40.0
	config.radial_thickness = 6.0
	config.radial_cooldown_color = Color(0.3, 0.5, 0.9, 0.75)
	config.radial_ready_color = Color(0.4, 0.8, 1.0, 0.95)
	config.radial_clockwise = false
	config.radial_show_background = true
	config.radial_background_color = Color(0.1, 0.1, 0.2, 0.6)
	
	# Number
	config.number_font_size = 28
	config.number_cooldown_color = Color(0.8, 0.9, 1.0, 1.0)
	config.number_ready_color = Color(0.3, 1.0, 0.8, 1.0)
	config.number_ready_text = "✓"
	config.number_show_decimals = false
	config.number_show_unit = true
	config.number_animate_scale = true
	
	# Labels
	config.show_ability_name = true
	config.custom_ability_name = "HEAL"
	config.label_font_size = 14
	config.label_position = CooldownIndicatorConfig.LabelPosition.BELOW
	
	# Comportamiento
	config.hide_when_ready = false
	config.hide_when_dead = true
	config.use_fade_transition = true
	config.fade_duration = 0.3
	
	# Efectos
	config.show_ready_animation = true
	config.ready_animation = CooldownIndicatorConfig.ReadyAnimation.GROW
	config.ready_animation_duration = 0.6
	
	_save_resource(config, "cleric_cooldown.tres")

# ==================== ⚔️ BASIC CONFIG ====================

func _generate_basic_config() -> void:
	var config = CooldownIndicatorConfig.new()
	
	# Tipo
	config.type = CooldownIndicatorConfig.IndicatorType.RADIAL
	config.show_combined = false
	
	# Posicionamiento
	config.anchor = CooldownIndicatorConfig.AnchorPosition.BOTTOM_CENTER
	config.offset = Vector2(0, -80)
	config.scale = 1.0
	
	# Radial
	config.radial_radius = 40.0
	config.radial_thickness = 6.0
	config.radial_cooldown_color = Color(0.8, 0.3, 0.3, 0.7)
	config.radial_ready_color = Color(0.3, 1.0, 0.3, 0.9)
	config.radial_clockwise = true
	config.radial_show_background = true
	config.radial_background_color = Color(0.2, 0.2, 0.2, 0.5)
	
	# Labels
	config.show_ability_name = true
	config.custom_ability_name = "ATTACK"
	config.label_font_size = 12
	config.label_position = CooldownIndicatorConfig.LabelPosition.BELOW
	
	# Comportamiento
	config.hide_when_ready = false
	config.hide_when_dead = true
	config.use_fade_transition = true
	config.fade_duration = 0.3
	
	# Efectos
	config.show_ready_animation = true
	config.ready_animation = CooldownIndicatorConfig.ReadyAnimation.FLASH
	config.ready_animation_duration = 0.5
	
	_save_resource(config, "basic_attack_cooldown.tres")

# ==================== 🛠️ UTILITIES ====================

func _ensure_directory_exists(path: String) -> void:
	var dir = DirAccess.open("res://")
	if not dir.dir_exists(path):
		dir.make_dir_recursive(path)
		print("📁 Created directory: ", path)

func _save_resource(resource: Resource, filename: String) -> void:
	var full_path = OUTPUT_DIR + filename
	var error = ResourceSaver.save(resource, full_path)
	
	if error == OK:
		print("✅ Created: ", filename)
	else:
		push_error("❌ Failed to save: ", filename, " Error: ", error)

# ==================== 🎨 BONUS: PRESET GENERATOR ====================

## Genera una config de prueba rápida
func generate_test_config() -> CooldownIndicatorConfig:
	var config = CooldownIndicatorConfig.new()
	
	config.type = CooldownIndicatorConfig.IndicatorType.RADIAL
	config.anchor = CooldownIndicatorConfig.AnchorPosition.CENTER
	config.offset = Vector2.ZERO
	config.scale = 2.0
	
	config.radial_radius = 60.0
	config.radial_thickness = 12.0
	config.radial_cooldown_color = Color.RED
	config.radial_ready_color = Color.GREEN
	config.radial_show_background = true
	
	config.hide_when_ready = false
	config.show_ready_animation = true
	config.ready_animation = CooldownIndicatorConfig.ReadyAnimation.FLASH
	
	config.show_ability_name = false
	
	return config

## Genera configs de todos los estilos para comparación
func generate_all_styles_for_testing() -> void:
	var styles = [
		"radial",
		"bar_horizontal",
		"bar_vertical",
		"number",
		"combined"
	]
	
	for i in range(styles.size()):
		var config = CooldownIndicatorConfig.new()
		var style = styles[i]
		
		# Posicionar en fila horizontal
		config.anchor = CooldownIndicatorConfig.AnchorPosition.CUSTOM
		config.custom_position = Vector2(150 + (i * 150), 100)
		
		match style:
			"radial":
				config.type = CooldownIndicatorConfig.IndicatorType.RADIAL
				config.radial_radius = 40.0
				config.radial_thickness = 8.0
			
			"bar_horizontal":
				config.type = CooldownIndicatorConfig.IndicatorType.BAR
				config.bar_orientation = CooldownIndicatorConfig.BarOrientation.HORIZONTAL
				config.bar_size = Vector2(100, 12)
			
			"bar_vertical":
				config.type = CooldownIndicatorConfig.IndicatorType.BAR
				config.bar_orientation = CooldownIndicatorConfig.BarOrientation.VERTICAL
				config.bar_size = Vector2(12, 100)
			
			"number":
				config.type = CooldownIndicatorConfig.IndicatorType.NUMBER
				config.number_font_size = 32
			
			"combined":
				config.type = CooldownIndicatorConfig.IndicatorType.COMBINED
				config.combined_types = 7  # Radial + Bar + Number
		
		config.custom_ability_name = style.to_upper()
		config.show_ability_name = true
		
		_save_resource(config, "test_" + style + ".tres")
