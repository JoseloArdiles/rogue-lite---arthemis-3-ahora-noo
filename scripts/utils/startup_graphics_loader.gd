extends Node

## 🚀 STARTUP GRAPHICS LOADER
## Script opcional para cargar configuración gráfica al iniciar el juego
## Adjúntalo al main_menu.tscn o main.tscn para cargar configuración guardada

const SETTINGS_PATH = "user://settings.cfg"

func _ready() -> void:
	print("🚀 Loading saved graphics settings on startup...")
	_load_and_apply_graphics_settings()

func _load_and_apply_graphics_settings() -> void:
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_PATH)
	
	if err == OK:
		print("  ├─ Settings file found")
		
		# Cargar en GraphicsManager
		GraphicsManager.load_settings(config)
		
		# Aplicar configuración
		GraphicsManager.apply_loaded_settings()
		
		print("  └─ ✅ Graphics settings applied")
	else:
		print("  ├─ No settings file found")
		print("  └─ ℹ️ Using default graphics settings")
		
		# Aplicar configuración por defecto
		GraphicsManager.set_resolution("1920x1080")
		GraphicsManager.set_quality("high")
		GraphicsManager.set_fullscreen(false)
		GraphicsManager.set_vsync(true)
