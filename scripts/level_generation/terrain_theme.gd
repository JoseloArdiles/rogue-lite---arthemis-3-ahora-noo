extends Node
class_name TerrainTheme

## Theme system for terrains, colors, and visual customization
## Supports multiple themes and color overlays

# ==================== THEMES ====================

const THEMES: Dictionary = {
	"office": {
		"name": "Office",
		"floor_color": Color(0.78, 0.76, 0.74),
		"wall_color": Color(0.3, 0.3, 0.3),
		"accent_color": Color(0.88, 0.86, 0.84),
		"safe_zone_color": Color(0.3, 0.8, 0.3, 0.2),
		"description": "Corporate office linoleum"
	},
	
	"warehouse": {
		"name": "Warehouse",
		"floor_color": Color(0.4, 0.4, 0.4),
		"wall_color": Color(0.2, 0.2, 0.2),
		"accent_color": Color(0.6, 0.6, 0.6),
		"safe_zone_color": Color(0.5, 0.8, 0.3, 0.2),
		"description": "Industrial warehouse"
	},
	
	"neon": {
		"name": "Neon",
		"floor_color": Color(0.1, 0.1, 0.15),
		"wall_color": Color(0.05, 0.05, 0.1),
		"accent_color": Color(0.0, 1.0, 1.0),
		"safe_zone_color": Color(1.0, 0.0, 1.0, 0.2),
		"description": "Cyberpunk neon aesthetic"
	},
	
	"lab": {
		"name": "Laboratory",
		"floor_color": Color(0.85, 0.85, 0.88),
		"wall_color": Color(0.6, 0.6, 0.65),
		"accent_color": Color(0.9, 0.9, 0.95),
		"safe_zone_color": Color(0.3, 0.8, 0.3, 0.2),
		"description": "Clean lab environment"
	}
}

# ==================== STATE ====================

var current_theme: String = "office"
var custom_colors: Dictionary = {}

# ==================== INITIALIZATION ====================

func _ready() -> void:
	load_theme("office")

# ==================== THEME LOADING ====================

## Load theme by name
func load_theme(theme_name: String) -> bool:
	if not THEMES.has(theme_name):
		push_warning("Theme not found: ", theme_name)
		return false
	
	current_theme = theme_name
	print("🎨 Theme loaded: ", get_theme_display_name())
	return true

## Get current theme data
func get_current_theme() -> Dictionary:
	if THEMES.has(current_theme):
		return THEMES[current_theme].duplicate()
	return THEMES["office"].duplicate()

## Get all available themes
func get_available_themes() -> Array[String]:
	var themes_array: Array[String] = []
	for key in THEMES.keys():
		themes_array.append(key)
	return themes_array

func get_theme_display_name() -> String:
	if THEMES.has(current_theme):
		return THEMES[current_theme]["name"]
	return "Unknown"

# ==================== COLOR MANAGEMENT ====================

## Get color for tile type with theme applied
func get_tile_color(tile_type: int, config: LevelGeneratorConfig) -> Color:
	var theme = get_current_theme()
	var color = Color.WHITE
	
	match tile_type:
		0:  # Floor
			color = theme["floor_color"]
		1:  # Wall
			color = theme["wall_color"]
		2:  # Obstacle
			color = theme["accent_color"]
		3:  # Safe zone
			color = theme["safe_zone_color"]
	
	# Apply overlay if enabled
	if config.enable_color_overlay:
		color = _apply_color_overlay(color, config)
	
	return color

## Apply color overlay/filter
func _apply_color_overlay(base_color: Color, config: LevelGeneratorConfig) -> Color:
	var overlay_color = config.primary_color
	var strength = config.color_overlay_strength
	
	return base_color.lerp(overlay_color, strength)

## Create color variation (for visual interest)
func get_tile_color_variation(tile_type: int, config: LevelGeneratorConfig, variation: float = 0.05) -> Color:
	var base = get_tile_color(tile_type, config)
	
	# Add slight random variation
	var variation_amount = randf_range(-variation, variation)
	
	base.r = clamp(base.r + variation_amount, 0.0, 1.0)
	base.g = clamp(base.g + variation_amount, 0.0, 1.0)
	base.b = clamp(base.b + variation_amount, 0.0, 1.0)
	
	return base

# ==================== COLOR FILTERS ====================

## Apply brightness filter
func apply_brightness(color: Color, amount: float) -> Color:
	#  Godot 4 usa propiedades directas
	var hsv = color_to_hsv(color)
	hsv.z += amount  # Brightness (V)
	hsv.z = clamp(hsv.z, 0.0, 1.0)
	return Color.from_hsv(hsv.x, hsv.y, hsv.z, color.a)

## Apply contrast filter
func apply_contrast(color: Color, amount: float) -> Color:
	color.r = (color.r - 0.5) * amount + 0.5
	color.g = (color.g - 0.5) * amount + 0.5
	color.b = (color.b - 0.5) * amount + 0.5
	return color

## Apply saturation filter
func apply_saturation(color: Color, amount: float) -> Color:
	#   Conversión HSV manual
	var hsv = color_to_hsv(color)
	hsv.y *= amount  # Saturation (S)
	hsv.y = clamp(hsv.y, 0.0, 1.0)
	return Color.from_hsv(hsv.x, hsv.y, hsv.z, color.a)

## Apply hue shift
func apply_hue_shift(color: Color, shift: float) -> Color:
	#   Conversión HSV manual
	var hsv = color_to_hsv(color)
	hsv.x = fmod(hsv.x + shift, 1.0)
	if hsv.x < 0:
		hsv.x += 1.0
	return Color.from_hsv(hsv.x, hsv.y, hsv.z, color.a)

# ==================== HELPERS ====================

## Convertir Color a HSV (Vector3)
func color_to_hsv(color: Color) -> Vector3:
	var r = color.r
	var g = color.g
	var b = color.b
	
	var max_val = max(r, max(g, b))
	var min_val = min(r, min(g, b))
	var delta = max_val - min_val
	
	var h = 0.0
	var s = 0.0
	var v = max_val
	
	if delta > 0.00001:
		s = delta / max_val
		
		if r == max_val:
			h = (g - b) / delta
		elif g == max_val:
			h = 2.0 + (b - r) / delta
		else:
			h = 4.0 + (r - g) / delta
		
		h /= 6.0
		if h < 0:
			h += 1.0
	
	return Vector3(h, s, v)

# ==================== PRESET FILTERS ====================

## Apply cinematic color grading
func apply_cinematic_filter(color: Color) -> Color:
	color = apply_contrast(color, 1.1)
	color = apply_saturation(color, 1.15)
	return color

## Apply desaturated filter
func apply_desaturated_filter(color: Color) -> Color:
	return apply_saturation(color, 0.6)

## Apply warm filter
func apply_warm_filter(color: Color) -> Color:
	color = apply_hue_shift(color, 0.05)
	color = apply_saturation(color, 1.1)
	return color

## Apply cool filter
func apply_cool_filter(color: Color) -> Color:
	color = apply_hue_shift(color, -0.1)
	color = apply_saturation(color, 0.9)
	return color

# ==================== MATERIAL GENERATION ====================

## Create shader material for tileset (when available)
func create_theme_material() -> Material:
	# Godot 4: StandardMaterial3D es para 3D
	# Para 2D, usar CanvasItemMaterial
	var material = CanvasItemMaterial.new()
	return material

## Create overlay color rect for visual effect
func create_overlay_rect(size: Vector2, config: LevelGeneratorConfig) -> ColorRect:
	var rect = ColorRect.new()
	rect.size = size
	rect.color = config.primary_color
	rect.modulate.a = config.color_overlay_strength
	return rect

# ==================== PARTICLE COLORS ====================

## Get particle color for theme
func get_particle_color(particle_type: String = "default") -> Color:
	var theme = get_current_theme()
	
	match particle_type:
		"damage":
			return Color(1.0, 0.3, 0.3)
		"heal":
			return Color(0.3, 1.0, 0.3)
		"impact":
			return theme["accent_color"]
		_:
			return Color.WHITE

# ==================== DEBUG ====================

func print_theme_info() -> void:
	print("═══════════════════════════════════════")
	print("🎨 Current Theme: ", get_theme_display_name())
	var theme = get_current_theme()
	print("  Floor: ", theme["floor_color"])
	print("  Wall: ", theme["wall_color"])
	print("  Accent: ", theme["accent_color"])
	print("═══════════════════════════════════════")

## Generate preview image of theme colors
func generate_theme_preview() -> Image:
	var image = Image.create(4, 1, false, Image.FORMAT_RGB8)
	
	var theme = get_current_theme()
	image.set_pixel(0, 0, theme["floor_color"])
	image.set_pixel(1, 0, theme["wall_color"])
	image.set_pixel(2, 0, theme["accent_color"])
	image.set_pixel(3, 0, theme["safe_zone_color"])
	
	return image
