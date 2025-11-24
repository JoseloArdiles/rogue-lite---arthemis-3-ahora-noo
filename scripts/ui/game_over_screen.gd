extends CanvasLayer
class_name GameOverScreen

# Referencias UI
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $Panel/VBoxContainer/SubtitleLabel
@onready var stats_container: VBoxContainer = $Panel/VBoxContainer/StatsContainer
@onready var rounds_label: Label = $Panel/VBoxContainer/StatsContainer/RoundsLabel
@onready var time_label: Label = $Panel/VBoxContainer/StatsContainer/TimeLabel
@onready var enemies_label: Label = $Panel/VBoxContainer/StatsContainer/EnemiesLabel
@onready var retry_button: Button = $Panel/VBoxContainer/ButtonsContainer/RetryButton
@onready var menu_button: Button = $Panel/VBoxContainer/ButtonsContainer/MenuButton
@onready var quit_button: Button = $Panel/VBoxContainer/ButtonsContainer/QuitButton

# Variables de estadísticas
var rounds_survived: int = 0
var time_survived: float = 0.0
var enemies_killed: int = 0
var is_victory: bool = false

# Rutas de escenas
## Ruta a la escena del menú principal
@export var main_menu_scene: String = "res://scenes/main_menu.tscn"

func _ready() -> void:
	# Ocultar por defecto
	visible = false
	
	# Conectar botones
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
	# Pausar el juego cuando se muestra
	process_mode = Node.PROCESS_MODE_ALWAYS

func show_game_over(rounds: int, time: float, enemies: int) -> void:
	is_victory = false
	rounds_survived = rounds
	time_survived = time
	enemies_killed = enemies
	
	# Configurar UI para Game Over
	title_label.text = "💀 GAME OVER 💀"
	title_label.modulate = Color.RED
	subtitle_label.text = "You have fallen in battle..."
	
	# Mostrar estadísticas
	update_stats()
	
	# Mostrar la pantalla
	visible = true
	get_tree().paused = true
	
	# Animación de entrada
	animate_entrance()
	
	# Enfocar botón de retry
	retry_button.grab_focus()

func show_victory(rounds: int, time: float, enemies: int) -> void:
	is_victory = true
	rounds_survived = rounds
	time_survived = time
	enemies_killed = enemies
	
	# Configurar UI para Victoria
	title_label.text = "🎉 VICTORY! 🎉"
	title_label.modulate = Color.GOLD
	subtitle_label.text = "You have conquered all rounds!"
	
	# Mostrar estadísticas
	update_stats()
	
	# Mostrar la pantalla
	visible = true
	get_tree().paused = true
	
	# Animación de entrada
	animate_entrance()
	
	# Enfocar botón de retry
	retry_button.grab_focus()

func update_stats() -> void:
	# Formatear tiempo
	var minutes = float(time_survived) / 60
	var seconds = int(time_survived) % 60
	
	rounds_label.text = "Rounds Survived: %d" % rounds_survived
	time_label.text = "Time Survived: %02d:%02d" % [minutes, seconds]
	enemies_label.text = "Enemies Defeated: %d" % enemies_killed

func animate_entrance() -> void:
	# Fade in del panel
	panel.modulate.a = 0
	panel.scale = Vector2(0.8, 0.8)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, 0.5)
	tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func animate_exit() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_property(panel, "scale", Vector2(0.8, 0.8), 0.3)

func _on_retry_pressed() -> void:
	print("Retrying...")
	
	animate_exit()
	await get_tree().create_timer(0.3).timeout
	
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_menu_pressed() -> void:
	print("Returning to main menu...")
	
	animate_exit()
	await get_tree().create_timer(0.3).timeout
	
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/menus/main_menu.tscn")

func _on_quit_pressed() -> void:
	print("Quitting game...")
	
	animate_exit()
	await get_tree().create_timer(0.3).timeout
	
	get_tree().quit()
