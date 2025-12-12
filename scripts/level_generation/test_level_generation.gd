extends Node2D

## 🧪 TEST SCENE - Level Generation Testing
## Escena mínima para probar generación de niveles sin gameplay

# ==================== CONFIGURACIÓN ====================

@export_group("Test Settings")
## Regenerar nivel al presionar F5
@export var regenerate_on_f5: bool = true

## Mostrar información de debug en pantalla
@export var show_debug_info: bool = true

## Mostrar grid de tiles
@export var show_tile_grid: bool = true

## Mostrar spawn points
@export var show_spawn_points: bool = true

## Mostrar light points
@export var show_light_points: bool = true

## Color de los spawn points
@export var spawn_point_color: Color = Color.GREEN

## Color de los light points
@export var light_point_color: Color = Color.YELLOW

@export_group("Camera")
## Velocidad de movimiento de cámara (píxeles/segundo)
@export var camera_speed: float = 400.0

## Velocidad de zoom
@export var zoom_speed: float = 0.1

# ==================== REFERENCIAS ====================

@onready var camera: Camera2D = $Camera2D
@onready var level_generator: LevelGenerator = $LevelGenerator
@onready var debug_label: Label = $CanvasLayer/DebugLabel

# ==================== ESTADO ====================

var current_zoom: float = 1.0
var generation_count: int = 0
var last_generation_time: float = 0.0

# ==================== LIFECYCLE ====================

func _ready() -> void:
	print("╔════════════════════════════════════════════╗")
	print("║  🧪 TEST LEVEL GENERATION                 ║")
	print("╚════════════════════════════════════════════╝")
	print("")
	print("  Controls:")
	print("  ├─ F5: Regenerate level")
	print("  ├─ WASD/Arrows: Move camera")
	print("  ├─ Q/E: Zoom in/out")
	print("  ├─ F1: Toggle debug info")
	print("  ├─ F2: Toggle spawn points")
	print("  ├─ F3: Toggle light points")
	print("  └─ ESC: Quit")
	print("")
	
	# Configurar cámara inicial
	camera.zoom = Vector2(current_zoom, current_zoom)
	
	# Generar nivel inicial
	_generate_test_level()
	
	# Centrar cámara
	_center_camera()

func _process(delta: float) -> void:
	_handle_input(delta)
	
	if show_debug_info and debug_label:
		_update_debug_info()

# ==================== INPUT ====================

func _handle_input(delta: float) -> void:
	# Regenerar nivel
	if Input.is_action_just_pressed("ui_page_up") or (regenerate_on_f5 and Input.is_key_pressed(KEY_F5)):
		_generate_test_level()
	
	# Toggle debug info
	if Input.is_key_pressed(KEY_F1):
		show_debug_info = not show_debug_info
		if debug_label:
			debug_label.visible = show_debug_info
	
	# Toggle spawn points
	if Input.is_key_pressed(KEY_F2):
		show_spawn_points = not show_spawn_points
		queue_redraw()
	
	# Toggle light points
	if Input.is_key_pressed(KEY_F3):
		show_light_points = not show_light_points
		queue_redraw()
	
	# Salir
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()
	
	# Movimiento de cámara
	var camera_movement = Vector2.ZERO
	
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		camera_movement.y -= 1
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		camera_movement.y += 1
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		camera_movement.x -= 1
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		camera_movement.x += 1
	
	if camera_movement.length() > 0:
		camera.position += camera_movement.normalized() * camera_speed * delta
	
	# Zoom
	if Input.is_key_pressed(KEY_Q):
		current_zoom = min(current_zoom + zoom_speed * delta * 2, 3.0)
		camera.zoom = Vector2(current_zoom, current_zoom)
	
	if Input.is_key_pressed(KEY_E):
		current_zoom = max(current_zoom - zoom_speed * delta * 2, 0.3)
		camera.zoom = Vector2(current_zoom, current_zoom)

# ==================== GENERACIÓN ====================

func _generate_test_level() -> void:
	print("╔════════════════════════════════════════════╗")
	print("║  🔨 GENERATING TEST LEVEL                 ║")
	print("╚════════════════════════════════════════════╝")
	
	var start_time = Time.get_ticks_msec()
	
	# Limpiar nivel anterior
	if level_generator:
		level_generator._cleanup_level()
	
	# Generar nuevo nivel
	var level_data = level_generator.generate_level(1, 1)
	
	var elapsed = Time.get_ticks_msec() - start_time
	last_generation_time = elapsed / 1000.0
	generation_count += 1
	
	print("")
	print("✅ Level generated in ", elapsed, " ms")
	print("  ├─ Dimensions: ", level_data.get("dimensions", Vector2i.ZERO))
	print("  ├─ Seed: ", level_data.get("seed", 0))
	print("  ├─ Office Layout: ", level_data.get("is_office_layout", false))
	
	if level_data.has("spawn_points"):
		print("  ├─ Spawn points: ", level_data["spawn_points"].size())
	
	if level_data.has("light_points"):
		print("  └─ Light points: ", level_data["light_points"].size())
	
	print("")
	
	# Forzar redibujado
	queue_redraw()
	
	# Centrar cámara después de un frame
	await get_tree().process_frame
	_center_camera()

func _center_camera() -> void:
	if not level_generator or not level_generator.config:
		return
	
	var dims = level_generator.get_level_dimensions()
	var tile_size = level_generator.config.tile_size
	
	var center = Vector2(
		dims.x * tile_size / 2.0,
		dims.y * tile_size / 2.0
	)
	
	camera.position = center
	print("📷 Camera centered at: ", center)

# ==================== DEBUG DRAWING ====================

func _draw() -> void:
	if not level_generator:
		return
	
	# Dibujar spawn points
	if show_spawn_points:
		_draw_spawn_points()
	
	# Dibujar light points
	if show_light_points:
		_draw_light_points()
	
	# Dibujar grid de tiles
	if show_tile_grid:
		_draw_tile_grid()

func _draw_spawn_points() -> void:
	var spawn_points = level_generator.get_spawn_points()
	var tile_size = level_generator.config.tile_size
	
	for spawn in spawn_points:
		var world_pos = Vector2(spawn.x * tile_size, spawn.y * tile_size)
		
		# Cruz
		draw_line(world_pos + Vector2(-8, 0), world_pos + Vector2(8, 0), spawn_point_color, 2.0)
		draw_line(world_pos + Vector2(0, -8), world_pos + Vector2(0, 8), spawn_point_color, 2.0)
		
		# Círculo
		draw_circle(world_pos, 12, Color(spawn_point_color, 0.3))
		draw_arc(world_pos, 12, 0, TAU, 32, spawn_point_color, 2.0)

func _draw_light_points() -> void:
	var light_points = level_generator.get_light_points()
	var tile_size = level_generator.config.tile_size
	
	for light in light_points:
		var world_pos = Vector2(light.x * tile_size, light.y * tile_size)
		
		# Estrella
		for i in range(8):
			var angle = (TAU / 8) * i
			var start = world_pos + Vector2(cos(angle), sin(angle)) * 6
			var end = world_pos + Vector2(cos(angle + TAU/16), sin(angle + TAU/16)) * 12
			draw_line(start, end, light_point_color, 2.0)
		
		# Círculo de luz
		draw_circle(world_pos, 40, Color(light_point_color, 0.1))

func _draw_tile_grid() -> void:
	if not level_generator or not level_generator.config:
		return
	
	var dims = level_generator.get_level_dimensions()
	var tile_size = level_generator.config.tile_size
	
	var grid_color = Color(0.5, 0.5, 0.5, 0.2)
	
	# Líneas verticales
	for x in range(0, dims.x + 1, 5):  # Cada 5 tiles
		var start = Vector2(x * tile_size, 0)
		var end = Vector2(x * tile_size, dims.y * tile_size)
		draw_line(start, end, grid_color, 1.0)
	
	# Líneas horizontales
	for y in range(0, dims.y + 1, 5):
		var start = Vector2(0, y * tile_size)
		var end = Vector2(dims.x * tile_size, y * tile_size)
		draw_line(start, end, grid_color, 1.0)

# ==================== DEBUG INFO ====================

func _update_debug_info() -> void:
	if not debug_label or not level_generator:
		return
	
	var dims = level_generator.get_level_dimensions()
	var tile_size = level_generator.config.tile_size
	var destructibles = level_generator.destructible_objects.size()
	
	var info_text = ""
	info_text += "🧪 TEST LEVEL GENERATION\n"
	info_text += "━━━━━━━━━━━━━━━━━━━━━━━━\n"
	info_text += "Generation #%d\n" % generation_count
	info_text += "Time: %.2f ms\n" % (last_generation_time * 1000)
	info_text += "\n"
	info_text += "📐 Dimensions: %dx%d tiles\n" % [dims.x, dims.y]
	info_text += "📏 Size: %dx%d px\n" % [dims.x * tile_size, dims.y * tile_size]
	info_text += "🪑 Destructibles: %d\n" % destructibles
	info_text += "\n"
	info_text += "📷 Camera:\n"
	info_text += "  Pos: (%.0f, %.0f)\n" % [camera.position.x, camera.position.y]
	info_text += "  Zoom: %.2fx\n" % current_zoom
	info_text += "\n"
	info_text += "🎮 Controls:\n"
	info_text += "  F5: Regenerate\n"
	info_text += "  WASD: Move camera\n"
	info_text += "  Q/E: Zoom\n"
	info_text += "  F1/F2/F3: Toggles\n"
	info_text += "  ESC: Quit\n"
	
	debug_label.text = info_text

# ==================== UTILIDADES ====================

## Exportar captura del nivel como imagen
func export_level_screenshot(filename: String = "level_screenshot.png") -> void:
	var viewport = get_viewport()
	var image = viewport.get_texture().get_image()
	
	var path = "user://" + filename
	image.save_png(path)
	
	print("📸 Screenshot saved to: ", path)
	print("  → ", ProjectSettings.globalize_path(path))

## Imprimir estadísticas completas del nivel
func print_full_level_stats() -> void:
	if not level_generator:
		return
	
	level_generator.print_level_info()
	
	print("\n📊 Extended Statistics:")
	print("  ├─ Destructibles by type:")
	var type_counts: Dictionary = {}
	for obj in level_generator.destructible_objects:
		if is_instance_valid(obj):
			var obj_type = obj.object_type
			type_counts[obj_type] = type_counts.get(obj_type, 0) + 1
	
	for type in type_counts:
		print("  │  ├─ ", type, ": ", type_counts[type])
	
	print("  └─ Total: ", level_generator.destructible_objects.size())
