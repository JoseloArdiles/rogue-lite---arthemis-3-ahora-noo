extends Node

## 🎨 GRAPHICS MANAGER - Sistema de Configuración Gráfica
## Maneja resolución, calidad gráfica, y optimización

# ==================== 📊 CONFIGURACIONES DISPONIBLES ====================

const RESOLUTIONS = {
	"800x600": Vector2i(800, 600),
	"1024x768": Vector2i(1024, 768),
	"1280x720": Vector2i(1280, 720),
	"1366x768": Vector2i(1366, 768),
	"1600x900": Vector2i(1600, 900),
	"1920x1080": Vector2i(1920, 1080),
	"2560x1440": Vector2i(2560, 1440)
}

const QUALITY_PRESETS = {
	"low": {
		"name": "Bajo (Mejor rendimiento)",
		"msaa": Viewport.MSAA_DISABLED,
		"shadow_atlas_size": 1024,
		"shadow_atlas_quad_0": 1,
		"shadow_atlas_quad_1": 1,
		"shadow_atlas_quad_2": 2,
		"shadow_atlas_quad_3": 2,
		"reflection_probe_size": 128,
		"ssao_enabled": false,
		"glow_enabled": false,
		"screen_space_roughness": false
	},
	"medium": {
		"name": "Medio",
		"msaa": Viewport.MSAA_2X,
		"shadow_atlas_size": 2048,
		"shadow_atlas_quad_0": 2,
		"shadow_atlas_quad_1": 2,
		"shadow_atlas_quad_2": 3,
		"shadow_atlas_quad_3": 3,
		"reflection_probe_size": 256,
		"ssao_enabled": false,
		"glow_enabled": true,
		"screen_space_roughness": false
	},
	"high": {
		"name": "Alto",
		"msaa": Viewport.MSAA_4X,
		"shadow_atlas_size": 4096,
		"shadow_atlas_quad_0": 3,
		"shadow_atlas_quad_1": 3,
		"shadow_atlas_quad_2": 4,
		"shadow_atlas_quad_3": 4,
		"reflection_probe_size": 512,
		"ssao_enabled": true,
		"glow_enabled": true,
		"screen_space_roughness": true
	},
	"ultra": {
		"name": "Ultra (Mejor calidad)",
		"msaa": Viewport.MSAA_8X,
		"shadow_atlas_size": 8192,
		"shadow_atlas_quad_0": 4,
		"shadow_atlas_quad_1": 4,
		"shadow_atlas_quad_2": 5,
		"shadow_atlas_quad_3": 5,
		"reflection_probe_size": 1024,
		"ssao_enabled": true,
		"glow_enabled": true,
		"screen_space_roughness": true
	}
}

# ==================== 📝 ESTADO ACTUAL ====================

var current_resolution: String = "1920x1080"
var current_quality: String = "high"
var is_fullscreen: bool = false
var vsync_enabled: bool = true

# ==================== 🚀 INICIALIZACIÓN ====================

func _ready() -> void:
	print("🎨 GraphicsManager initialized")
	_detect_current_settings()

func _detect_current_settings() -> void:
	# Detectar resolución actual
	var window_size = DisplayServer.window_get_size()
	var resolution_key = "%dx%d" % [window_size.x, window_size.y]
	
	if RESOLUTIONS.has(resolution_key):
		current_resolution = resolution_key
	else:
		current_resolution = "1920x1080"  # Default
	
	# Detectar fullscreen
	is_fullscreen = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	
	# Detectar VSync
	vsync_enabled = DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED
	
	print("  ├─ Current Resolution: ", current_resolution)
	print("  ├─ Fullscreen: ", is_fullscreen)
	print("  ├─ VSync: ", vsync_enabled)
	print("  └─ Quality: ", current_quality)

# ==================== 🖥️ RESOLUCIÓN ====================

func set_resolution(resolution_key: String) -> void:
	if not RESOLUTIONS.has(resolution_key):
		push_error("Invalid resolution: ", resolution_key)
		return
	
	var new_size = RESOLUTIONS[resolution_key]
	
	print("🖥️ Setting resolution to: ", resolution_key, " (", new_size, ")")
	
	# Aplicar resolución
	if not is_fullscreen:
		DisplayServer.window_set_size(new_size)
		
		# Centrar ventana
		var screen_size = DisplayServer.screen_get_size()
		var window_pos = (screen_size - new_size) / 2
		DisplayServer.window_set_position(window_pos)
	else:
		# En fullscreen, solo guardamos la preferencia
		print("  ℹ️ Fullscreen active, resolution will apply when windowed")
	
	current_resolution = resolution_key
	print("  ✅ Resolution applied")

func get_resolution_index() -> int:
	var list: Array[String] = []
	for key in RESOLUTIONS.keys():
		list.append(key)
	return list.find(current_resolution)

func get_resolution_list() -> Array[String]:
	var list: Array[String] = []
	for key in RESOLUTIONS.keys():
		list.append(key)
	return list

# ==================== 🎨 CALIDAD GRÁFICA ====================

func set_quality(quality_key: String) -> void:
	if not QUALITY_PRESETS.has(quality_key):
		push_error("Invalid quality preset: ", quality_key)
		return
	
	print("🎨 Setting graphics quality to: ", quality_key)
	
	var preset = QUALITY_PRESETS[quality_key]
	var viewport = get_viewport()
	
	if not viewport:
		push_error("Cannot get viewport!")
		return
	
	# Aplicar MSAA (Anti-aliasing)
	viewport.msaa_2d = preset.msaa
	viewport.msaa_3d = preset.msaa
	print("  ├─ MSAA: ", _get_msaa_name(preset.msaa))
	
	# Aplicar configuración de sombras
	var world_env = _get_world_environment()
	if world_env and world_env.environment:
		var env = world_env.environment
		
		# Glow (Resplandor)
		env.glow_enabled = preset.glow_enabled
		print("  ├─ Glow: ", "Enabled" if preset.glow_enabled else "Disabled")
		
		# SSAO (Screen Space Ambient Occlusion)
		env.ssao_enabled = preset.ssao_enabled
		print("  ├─ SSAO: ", "Enabled" if preset.ssao_enabled else "Disabled")
		
		# Screen Space Reflections
		env.ssr_enabled = preset.screen_space_roughness
		print("  ├─ SSR: ", "Enabled" if preset.screen_space_roughness else "Disabled")
	
	# Configurar atlas de sombras (si hay DirectionalLight3D en la escena)
	_configure_shadow_atlas(preset)
	
	current_quality = quality_key
	print("  ✅ Quality preset applied")

func get_quality_index() -> int:
	var list: Array[String] = []
	for key in QUALITY_PRESETS.keys():
		list.append(key)
	return list.find(current_quality)

func get_quality_list() -> Array[String]:
	var list: Array[String] = []
	var keys = QUALITY_PRESETS.keys()
	for key in keys:
		list.append(QUALITY_PRESETS[key].name)
	return list

func get_quality_key_from_index(index: int) -> String:
	var list: Array[String] = []
	for key in QUALITY_PRESETS.keys():
		list.append(key)
	if index >= 0 and index < list.size():
		return list[index]
	return "medium"

# ==================== 🔧 HELPERS INTERNOS ====================

func _get_world_environment() -> WorldEnvironment:
	# Buscar WorldEnvironment en la escena actual
	var tree = get_tree()
	if not tree:
		return null
	
	var current_scene = tree.current_scene
	if not current_scene:
		return null
	
	# Buscar recursivamente
	return _find_world_environment_recursive(current_scene)

func _find_world_environment_recursive(node: Node) -> WorldEnvironment:
	if node is WorldEnvironment:
		return node
	
	for child in node.get_children():
		var result = _find_world_environment_recursive(child)
		if result:
			return result
	
	return null

func _configure_shadow_atlas(preset: Dictionary) -> void:
	# En Godot 4.x, las sombras se configuran por viewport
	var viewport = get_viewport()
	
	if viewport:
		# Configurar quality de sombras positional
		viewport.positional_shadow_atlas_size = preset.shadow_atlas_size
		viewport.positional_shadow_atlas_quad_0 = preset.shadow_atlas_quad_0
		viewport.positional_shadow_atlas_quad_1 = preset.shadow_atlas_quad_1
		viewport.positional_shadow_atlas_quad_2 = preset.shadow_atlas_quad_2
		viewport.positional_shadow_atlas_quad_3 = preset.shadow_atlas_quad_3
		
		print("  ├─ Shadow Atlas: ", preset.shadow_atlas_size)

func _get_msaa_name(msaa_value: int) -> String:
	match msaa_value:
		Viewport.MSAA_DISABLED:
			return "Disabled"
		Viewport.MSAA_2X:
			return "2X"
		Viewport.MSAA_4X:
			return "4X"
		Viewport.MSAA_8X:
			return "8X"
		_:
			return "Unknown"

# ==================== 🔄 FULLSCREEN Y VSYNC ====================

func set_fullscreen(enabled: bool) -> void:
	print("🖥️ Setting fullscreen: ", enabled)
	
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		
		# Restaurar resolución cuando salimos de fullscreen
		set_resolution(current_resolution)
	
	is_fullscreen = enabled
	print("  ✅ Fullscreen applied")

func set_vsync(enabled: bool) -> void:
	print("🔄 Setting VSync: ", enabled)
	
	if enabled:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	
	vsync_enabled = enabled
	print("  ✅ VSync applied")

# ==================== 💾 GUARDAR/CARGAR ====================

func save_settings(config: ConfigFile) -> void:
	config.set_value("display", "resolution", current_resolution)
	config.set_value("display", "quality", current_quality)
	config.set_value("display", "fullscreen", is_fullscreen)
	config.set_value("display", "vsync", vsync_enabled)
	
	print("💾 Graphics settings saved")

func load_settings(config: ConfigFile) -> void:
	current_resolution = config.get_value("display", "resolution", "1920x1080")
	current_quality = config.get_value("display", "quality", "high")
	is_fullscreen = config.get_value("display", "fullscreen", false)
	vsync_enabled = config.get_value("display", "vsync", true)
	
	print("📂 Graphics settings loaded")
	print("  ├─ Resolution: ", current_resolution)
	print("  ├─ Quality: ", current_quality)
	print("  ├─ Fullscreen: ", is_fullscreen)
	print("  └─ VSync: ", vsync_enabled)

func apply_loaded_settings() -> void:
	print("⚡ Applying loaded graphics settings...")
	
	# Aplicar en orden correcto
	set_vsync(vsync_enabled)
	set_fullscreen(is_fullscreen)
	set_resolution(current_resolution)
	set_quality(current_quality)
	
	print("  ✅ All settings applied")

# ==================== 📊 INFORMACIÓN ====================

func get_current_settings() -> Dictionary:
	return {
		"resolution": current_resolution,
		"quality": current_quality,
		"fullscreen": is_fullscreen,
		"vsync": vsync_enabled
	}

func print_current_settings() -> void:
	print("╔════════════════════════════════════════╗")
	print("  📊 CURRENT GRAPHICS SETTINGS")
	print("╠════════════════════════════════════════╣")
	print("  Resolution: ", current_resolution)
	print("  Quality: ", current_quality)
	print("  Fullscreen: ", is_fullscreen)
	print("  VSync: ", vsync_enabled)
	print("╚════════════════════════════════════════╝")
