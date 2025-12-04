## 📊 INDICADORES DE CARGA - TODOS LOS TIPOS
## Múltiples estilos de indicadores configurables

# ==================== 1️⃣ INDICADOR NUMÉRICO ====================

class NumericChargeIndicator extends ChargeIndicatorBase:

	var label: Label

	func _ready() -> void:
		super._ready()
		_create_label()

	func _create_label() -> void:
		label = Label.new()
		add_child(label)
		
		label.add_theme_font_size_override("font_size", 32)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 3)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	func _update_visual() -> void:
		if not label:
			return
		
		if is_ready:
			label.text = "READY!"
			label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.0))
		else:
			label.text = "%d/%d" % [current_charges, max_charges]
			label.add_theme_color_override("font_color", Color.WHITE)

	func _play_charge_animation() -> void:
		if not label:
			return
		
		var tween = create_tween()
		tween.tween_property(label, "scale", Vector2(1.3, 1.3), 0.1)
		tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.1)

# ==================== 2️⃣ INDICADOR DE BARRA ====================

class BarChargeIndicator extends ChargeIndicatorBase:
	
	var background: ColorRect
	var fill: ColorRect
	var border: Panel
	
	func _ready() -> void:
		super._ready()
		_create_bar()
	
	func _create_bar() -> void:
		# Borde
		border = Panel.new()
		add_child(border)
		border.size = Vector2(120, 20)
		
		var style = StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_color = Color.BLACK
		border.add_theme_stylebox_override("panel", style)
		
		# Fondo
		background = ColorRect.new()
		border.add_child(background)
		background.color = Color(0.2, 0.2, 0.2, 0.8)
		background.size = Vector2(116, 16)
		background.position = Vector2(2, 2)
		
		# Fill
		fill = ColorRect.new()
		background.add_child(fill)
		fill.color = Color(1.0, 0.8, 0.0)
		fill.position = Vector2(0, 0)
	
	func _update_visual() -> void:
		if not fill or not background:
			return
		
		var progress = float(current_charges) / float(max_charges)
		fill.size = Vector2(background.size.x * progress, background.size.y)
		
		if is_ready:
			fill.color = Color(0.2, 1.0, 0.2)
		else:
			fill.color = Color(1.0, 0.8, 0.0)
	
	func _play_charge_animation() -> void:
		if not fill:
			return
		
		var original_color = fill.color
		var tween = create_tween()
		tween.tween_property(fill, "color", Color.WHITE, 0.1)
		tween.tween_property(fill, "color", original_color, 0.1)

# ==================== 3️⃣ INDICADOR DE ICONOS ====================

class IconChargeIndicator extends ChargeIndicatorBase:
	
	var icons: Array[TextureRect] = []
	var icon_spacing: float = 40.0
	
	func _ready() -> void:
		super._ready()
		_create_icons()
	
	func _create_icons() -> void:
		for i in max_charges:
			var icon = TextureRect.new()
			add_child(icon)
			
			# Crear textura circular simple
			var circle = _create_circle_texture(16)
			icon.texture = circle
			
			icon.position = Vector2(i * icon_spacing, 0)
			icon.modulate = Color(0.3, 0.3, 0.3, 0.5)
			
			icons.append(icon)
	
	func _update_visual() -> void:
		for i in icons.size():
			if i < current_charges:
				icons[i].modulate = Color(1.0, 0.8, 0.0, 1.0)
				icons[i].scale = Vector2(1.2, 1.2)
			else:
				icons[i].modulate = Color(0.3, 0.3, 0.3, 0.5)
				icons[i].scale = Vector2(1.0, 1.0)
	
	func _play_charge_animation() -> void:
		if current_charges > 0 and current_charges <= icons.size():
			var icon = icons[current_charges - 1]
			
			var tween = icon.create_tween()
			tween.tween_property(icon, "scale", Vector2(1.5, 1.5), 0.15).set_ease(Tween.EASE_OUT)
			tween.tween_property(icon, "scale", Vector2(1.2, 1.2), 0.15).set_ease(Tween.EASE_IN)
	
	func _create_circle_texture(radius_size: int) -> ImageTexture:
		var img = Image.create(radius_size * 2, radius_size * 2, false, Image.FORMAT_RGBA8)
		
		for x in radius_size * 2:
			for y in radius_size * 2:
				var dx = x - radius_size
				var dy = y - radius_size
				var distance = sqrt(dx * dx + dy * dy)
				
				if distance <= radius_size:
					img.set_pixel(x, y, Color.WHITE)
		
		return ImageTexture.create_from_image(img)

# ==================== 4️⃣ INDICADOR RADIAL ====================

class RadialChargeIndicator extends ChargeIndicatorBase:
	
	var radius: float = 30.0
	
	func _ready() -> void:
		super._ready()
		custom_minimum_size = Vector2(radius * 2, radius * 2)
	
	func _draw() -> void:
		var center = Vector2(radius, radius)
		var progress = float(current_charges) / float(max_charges)
		
		# Fondo
		draw_circle(center, radius, Color(0.2, 0.2, 0.2, 0.6))
		
		# Progreso
		if progress > 0:
			var color = Color(0.2, 1.0, 0.2) if is_ready else Color(1.0, 0.8, 0.0)
			_draw_arc_custom(center, radius - 3, -PI/2, -PI/2 + (TAU * progress), color, 6.0)
		
		# Borde
		draw_arc(center, radius, 0, TAU, 32, Color.BLACK, 2.0, true)
	
	func _update_visual() -> void:
		queue_redraw()
	
	# ✅ CORREGIDO: Renombrar parámetro para evitar conflicto con variable miembro
	# Función personalizada para dibujar arcos con grosor
	func _draw_arc_custom(center: Vector2, arc_radius: float, angle_from: float, angle_to: float, color: Color, width: float) -> void:
		var segments = int(abs(angle_to - angle_from) / (PI / 32.0))
		segments = max(segments, 8)
		
		var points = PackedVector2Array()
		
		for i in range(segments + 1):
			var angle = lerp(angle_from, angle_to, float(i) / segments)
			var point = center + Vector2(cos(angle), sin(angle)) * arc_radius
			points.append(point)
		
		# Dibujar líneas conectando los puntos
		for i in range(points.size() - 1):
			draw_line(points[i], points[i + 1], color, width, true)

# ==================== 5️⃣ INDICADOR COMBINADO ====================

class ComboChargeIndicator extends ChargeIndicatorBase:
	
	var radial_indicator: RadialChargeIndicator
	var numeric_label: Label
	
	func _ready() -> void:
		super._ready()
		_create_combined()
	
	func _create_combined() -> void:
		# Radial en el fondo
		radial_indicator = RadialChargeIndicator.new()
		add_child(radial_indicator)
		radial_indicator.radius = 35.0
		
		# Número encima
		numeric_label = Label.new()
		add_child(numeric_label)
		numeric_label.add_theme_font_size_override("font_size", 24)
		numeric_label.add_theme_color_override("font_color", Color.WHITE)
		numeric_label.add_theme_color_override("font_outline_color", Color.BLACK)
		numeric_label.add_theme_constant_override("outline_size", 2)
		numeric_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		numeric_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		numeric_label.position = Vector2(15, 15)
		numeric_label.size = Vector2(40, 40)
	
	func initialize(character: Character, combo_system: ComboChargeSystem) -> void:
		super.initialize(character, combo_system)
		if radial_indicator:
			radial_indicator.initialize(character, combo_system)
	
	func _update_visual() -> void:
		if numeric_label:
			if is_ready:
				numeric_label.text = "✓"
				numeric_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2))
			else:
				numeric_label.text = str(current_charges)
				numeric_label.add_theme_color_override("font_color", Color.WHITE)
