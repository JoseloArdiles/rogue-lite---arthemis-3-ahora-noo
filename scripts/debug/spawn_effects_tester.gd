extends Control

## 🧪 SPAWN EFFECTS TESTER
## Herramienta de debug para probar todos los efectos de spawn
## Agregar como escena independiente para testing

# Referencias UI
var entry_option: OptionButton
var shield_option: OptionButton
var spawn_button: Button
var color_picker: ColorPickerButton
var duration_slider: HSlider
var immunity_slider: HSlider
var info_label: Label

# Test character
var test_character_scene = preload("res://scenes/characters/knight.tscn")
var current_test_character: Character = null

func _ready() -> void:
	_create_ui()
	print("🧪 Spawn Effects Tester Ready")

func _create_ui() -> void:
	# Panel principal
	var panel = PanelContainer.new()
	panel.size = Vector2(400, 600)
	panel.position = Vector2(50, 50)
	add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)
	
	# Título
	var title = Label.new()
	title.text = "🎨 SPAWN EFFECTS TESTER"
	title.add_theme_font_size_override("font_size", 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	
	# Separador
	vbox.add_child(HSeparator.new())
	
	# Entry Effect
	var entry_label = Label.new()
	entry_label.text = "🌟 Entry Effect:"
	vbox.add_child(entry_label)
	
	entry_option = OptionButton.new()
	entry_option.add_item("None", 0)
	entry_option.add_item("Portal Mágico", 1)
	entry_option.add_item("Caída Meteórica", 2)
	entry_option.add_item("Materialización Digital", 3)
	entry_option.add_item("Invocación Épica", 4)
	entry_option.selected = 1
	vbox.add_child(entry_option)
	
	# Shield Effect
	var shield_label = Label.new()
	shield_label.text = "🛡️ Shield Effect:"
	vbox.add_child(shield_label)
	
	shield_option = OptionButton.new()
	shield_option.add_item("None", 0)
	shield_option.add_item("Escudo Hexagonal", 1)
	shield_option.add_item("Aura Brillante", 2)
	shield_option.add_item("Escudo Fantasma", 3)
	shield_option.add_item("Campo de Energía", 4)
	shield_option.selected = 1
	vbox.add_child(shield_option)
	
	# Color Picker
	var color_label = Label.new()
	color_label.text = "🎨 Effect Color:"
	vbox.add_child(color_label)
	
	color_picker = ColorPickerButton.new()
	color_picker.color = Color(0.3, 0.8, 1.0)
	vbox.add_child(color_picker)
	
	# Duration
	var duration_label = Label.new()
	duration_label.text = "⏱️ Entry Duration: 1.5s"
	vbox.add_child(duration_label)
	
	duration_slider = HSlider.new()
	duration_slider.min_value = 0.5
	duration_slider.max_value = 3.0
	duration_slider.value = 1.5
	duration_slider.step = 0.1
	duration_slider.value_changed.connect(func(val):
		duration_label.text = "⏱️ Entry Duration: %.1fs" % val
	)
	vbox.add_child(duration_slider)
	
	# Immunity Duration
	var immunity_label = Label.new()
	immunity_label.text = "🛡️ Immunity: 3.0s"
	vbox.add_child(immunity_label)
	
	immunity_slider = HSlider.new()
	immunity_slider.min_value = 1.0
	immunity_slider.max_value = 10.0
	immunity_slider.value = 3.0
	immunity_slider.step = 0.5
	immunity_slider.value_changed.connect(func(val):
		immunity_label.text = "🛡️ Immunity: %.1fs" % val
	)
	vbox.add_child(immunity_slider)
	
	# Spawn Button
	spawn_button = Button.new()
	spawn_button.text = "✨ SPAWN TEST CHARACTER"
	spawn_button.pressed.connect(_on_spawn_pressed)
	vbox.add_child(spawn_button)
	
	# Quick Test Buttons
	vbox.add_child(HSeparator.new())
	
	var quick_label = Label.new()
	quick_label.text = "⚡ Quick Tests:"
	vbox.add_child(quick_label)
	
	var quick_hbox = HBoxContainer.new()
	vbox.add_child(quick_hbox)
	
	var btn_knight = Button.new()
	btn_knight.text = "⚔️ Knight"
	btn_knight.pressed.connect(_quick_test_knight)
	quick_hbox.add_child(btn_knight)
	
	var btn_archer = Button.new()
	btn_archer.text = "🏹 Archer"
	btn_archer.pressed.connect(_quick_test_archer)
	quick_hbox.add_child(btn_archer)
	
	var btn_cleric = Button.new()
	btn_cleric.text = "✨ Cleric"
	btn_cleric.pressed.connect(_quick_test_cleric)
	quick_hbox.add_child(btn_cleric)
	
	# Clear Button
	var clear_button = Button.new()
	clear_button.text = "🗑️ Clear Test Character"
	clear_button.pressed.connect(_on_clear_pressed)
	vbox.add_child(clear_button)
	
	# Info
	vbox.add_child(HSeparator.new())
	
	info_label = Label.new()
	info_label.text = "ℹ️ Press spawn to test current settings"
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(info_label)

func _on_spawn_pressed() -> void:
	_clear_test_character()
	
	# Crear config custom
	var config = SpawnEffectsConfig.new()
	
	# Entry effect
	config.entry_effect = entry_option.selected
	config.entry_duration = duration_slider.value
	config.entry_color = color_picker.color
	
	# Shield effect
	config.shield_effect = shield_option.selected
	config.immunity_duration = immunity_slider.value
	config.shield_color = color_picker.color
	
	# Spawn test character
	_spawn_test_character(config)
	
	info_label.text = "✅ Spawned with:\n%s\n%s" % [
		config.get_entry_effect_name(),
		config.get_shield_effect_name()
	]

func _spawn_test_character(config: SpawnEffectsConfig) -> void:
	current_test_character = test_character_scene.instantiate()
	current_test_character.global_position = Vector2(640, 360)  # Centro pantalla
	
	# Agregar al árbol
	get_tree().root.add_child(current_test_character)
	
	# Esperar un frame
	await get_tree().process_frame
	
	# Aplicar efectos
	if CharacterSpawner and CharacterSpawner.spawn_effect_manager:
		CharacterSpawner.spawn_effect_manager.play_spawn_effects(current_test_character, config)
	else:
		push_error("CharacterSpawner or SpawnEffectManager not found!")

func _on_clear_pressed() -> void:
	_clear_test_character()
	info_label.text = "🗑️ Test character cleared"

func _clear_test_character() -> void:
	if is_instance_valid(current_test_character):
		current_test_character.queue_free()
		current_test_character = null

func _quick_test_knight() -> void:
	entry_option.selected = 2  # Caída Meteórica
	shield_option.selected = 4  # Campo Energía
	color_picker.color = Color(1.0, 0.3, 0.3)
	duration_slider.value = 1.2
	immunity_slider.value = 3.0
	_on_spawn_pressed()

func _quick_test_archer() -> void:
	entry_option.selected = 3  # Materialización Digital
	shield_option.selected = 2  # Aura Brillante
	color_picker.color = Color(0.3, 1.0, 0.3)
	duration_slider.value = 2.0
	immunity_slider.value = 2.5
	_on_spawn_pressed()

func _quick_test_cleric() -> void:
	entry_option.selected = 4  # Invocación Épica
	shield_option.selected = 1  # Escudo Hexagonal
	color_picker.color = Color(1.0, 0.9, 0.3)
	duration_slider.value = 2.5
	immunity_slider.value = 4.0
	_on_spawn_pressed()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				_quick_test_knight()
			KEY_2:
				_quick_test_archer()
			KEY_3:
				_quick_test_cleric()
			KEY_SPACE:
				_on_spawn_pressed()
			KEY_DELETE:
				_on_clear_pressed()

func _exit_tree() -> void:
	_clear_test_character()
