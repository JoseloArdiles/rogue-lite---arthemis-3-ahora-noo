extends Node

## Funciones de utilidad globales
## Helpers para matemáticas, strings, conversiones, etc.

# ==================== MATEMÁTICAS ====================

## Interpolar entre dos valores con suavizado
static func smooth_lerp(from: float, to: float, weight: float, delta: float) -> float:
	return lerp(from, to, 1.0 - pow(1.0 - weight, delta * 60.0))

## Interpolar Vector2 con suavizado
static func smooth_lerp_v2(from: Vector2, to: Vector2, weight: float, delta: float) -> Vector2:
	return from.lerp(to, 1.0 - pow(1.0 - weight, delta * 60.0))

## Clamp angle entre -PI y PI
static func clamp_angle(angle: float) -> float:
	while angle > PI:
		angle -= TAU
	while angle < -PI:
		angle += TAU
	return angle

## Distancia Manhattan (útil para pathfinding)
static func manhattan_distance(a: Vector2, b: Vector2) -> float:
	return abs(a.x - b.x) + abs(a.y - b.y)

## Verificar si un punto está dentro de un círculo
static func is_in_circle(point: Vector2, center: Vector2, radius: float) -> bool:
	return point.distance_squared_to(center) <= radius * radius

## Obtener dirección entre dos puntos
static func direction_between(from: Vector2, to: Vector2) -> Vector2:
	return (to - from).normalized()

## Rotar vector por ángulo
static func rotate_vector(vec: Vector2, angle: float) -> Vector2:
	var cos_a = cos(angle)
	var sin_a = sin(angle)
	return Vector2(
		vec.x * cos_a - vec.y * sin_a,
		vec.x * sin_a + vec.y * cos_a
	)

## Random con rango
static func random_range(min_val: float, max_val: float) -> float:
	return randf_range(min_val, max_val)

## Random Vector2 en círculo
static func random_in_circle(radius: float) -> Vector2:
	var angle = randf() * TAU
	var r = sqrt(randf()) * radius
	return Vector2(cos(angle), sin(angle)) * r

## Random Vector2 en rectángulo
static func random_in_rect(rect: Rect2) -> Vector2:
	return Vector2(
		randf_range(rect.position.x, rect.position.x + rect.size.x),
		randf_range(rect.position.y, rect.position.y + rect.size.y)
	)

# ==================== STRINGS ====================

## Formatear tiempo en MM:SS
static func format_time(seconds: float) -> String:
	var mins = float(seconds) / 60
	var secs = int(seconds) % 60
	return "%02d:%02d" % [mins, secs]

## Formatear tiempo con milisegundos
static func format_time_ms(seconds: float) -> String:
	var mins = float(seconds) / 60
	var secs = int(seconds) % 60
	var ms = int((seconds - int(seconds)) * 100)
	return "%02d:%02d.%02d" % [mins, secs, ms]

## Capitalizar primera letra
static func capitalize(text: String) -> String:
	if text.is_empty():
		return text
	return text[0].to_upper() + text.substr(1)

## Convertir snake_case a Title Case
static func snake_to_title(text: String) -> String:
	var words = text.split("_")
	var result = ""
	for word in words:
		result += capitalize(word) + " "
	return result.strip_edges()

## Truncar texto con elipsis
static func truncate(text: String, max_length: int) -> String:
	if text.length() <= max_length:
		return text
	return text.substr(0, max_length - 3) + "..."

## Formatear número con separadores de miles
static func format_number(num: int) -> String:
	var str_num = str(num)
	var result = ""
	var count = 0
	
	for i in range(str_num.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = str_num[i] + result
		count += 1
	
	return result

# ==================== CONVERSIONES ====================

## Convertir dB a linear
static func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)

## Convertir linear a dB
static func linear_to_db(linear: float) -> float:
	if linear <= 0:
		return -80.0
	return 20.0 * log(linear) / log(10.0)

## Convertir segundos a frames (60 FPS)
static func seconds_to_frames(seconds: float) -> int:
	return int(seconds * 60.0)

## Convertir frames a segundos (60 FPS)
static func frames_to_seconds(frames: int) -> float:
	return float(frames) / 60.0

## Convertir porcentaje (0-100) a factor (0-1)
static func percent_to_factor(percent: float) -> float:
	return percent / 100.0

## Convertir factor (0-1) a porcentaje (0-100)
static func factor_to_percent(factor: float) -> float:
	return factor * 100.0

# ==================== COLORES ====================

## Interpolar entre dos colores
static func lerp_color(from: Color, to: Color, weight: float) -> Color:
	return Color(
		lerp(from.r, to.r, weight),
		lerp(from.g, to.g, weight),
		lerp(from.b, to.b, weight),
		lerp(from.a, to.a, weight)
	)

## Crear color aleatorio
static func random_color() -> Color:
	return Color(randf(), randf(), randf())

## Crear color aleatorio con tono específico
static func random_color_hue(hue: float, saturation: float = 0.7, value: float = 1.0) -> Color:
	return Color.from_hsv(hue, saturation, value)

## Oscurecer color
static func darken_color(color: Color, amount: float) -> Color:
	return Color(
		color.r * (1.0 - amount),
		color.g * (1.0 - amount),
		color.b * (1.0 - amount),
		color.a
	)

## Aclarar color
static func lighten_color(color: Color, amount: float) -> Color:
	return Color(
		color.r + (1.0 - color.r) * amount,
		color.g + (1.0 - color.g) * amount,
		color.b + (1.0 - color.b) * amount,
		color.a
	)

# ==================== NODOS ====================

## Buscar nodo hijo por clase
static func find_child_of_type(parent: Node, type: Variant) -> Node:
	for child in parent.get_children():
		if is_instance_of(child, type):
			return child
	return null

## Buscar todos los nodos hijos por clase
static func find_children_of_type(parent: Node, type: Variant) -> Array[Node]:
	var result: Array[Node] = []
	for child in parent.get_children():
		if is_instance_of(child, type):
			result.append(child)
	return result

## Buscar nodo recursivamente por nombre
static func find_node_recursive(parent: Node, node_name: String) -> Node:
	if parent.name == node_name:
		return parent
	
	for child in parent.get_children():
		var found = find_node_recursive(child, node_name)
		if found:
			return found
	
	return null

## Eliminar todos los hijos de un nodo
static func clear_children(parent: Node) -> void:
	for child in parent.get_children():
		child.queue_free()

## Contar hijos de un tipo específico
static func count_children_of_type(parent: Node, type: Variant) -> int:
	var count = 0
	for child in parent.get_children():
		if is_instance_of(child, type):
			count += 1
	return count

# ==================== ARRAYS ====================

## Verificar si array contiene algún elemento de otro array
static func array_contains_any(array: Array, elements: Array) -> bool:
	for element in elements:
		if element in array:
			return true
	return false

## Obtener elemento aleatorio de array
static func random_element(array: Array) -> Variant:
	if array.is_empty():
		return null
	return array[randi() % array.size()]

## Mezclar array (Fisher-Yates shuffle)
static func shuffle_array(array: Array) -> Array:
	var shuffled = array.duplicate()
	var n = shuffled.size()
	
	for i in range(n - 1, 0, -1):
		var j = randi() % (i + 1)
		var temp = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = temp
	
	return shuffled

## Eliminar elementos duplicados
static func array_unique(array: Array) -> Array:
	var unique = []
	for element in array:
		if element not in unique:
			unique.append(element)
	return unique

# ==================== VALIDACIÓN ====================

## Verificar si un nodo es válido y está en el árbol
static func is_valid_node(node: Node) -> bool:
	return node != null and is_instance_valid(node) and node.is_inside_tree()

## Verificar si un objeto tiene un método
static func has_method_safe(obj: Object, method: String) -> bool:
	return obj != null and is_instance_valid(obj) and obj.has_method(method)

## Verificar si un objeto tiene una señal
static func has_signal_safe(obj: Object, signal_name: String) -> bool:
	return obj != null and is_instance_valid(obj) and obj.has_signal(signal_name)

# ==================== DEBUGGING ====================

## Imprimir línea de separación
static func print_separator(length: int = 50) -> void:
	print("═" .repeat(length))

## Imprimir con prefijo
static func print_debug(category: String, message: String) -> void:
	print("[", category, "] ", message)

## Imprimir advertencia con formato
static func print_warning(message: String) -> void:
	push_warning("⚠️ ", message)

## Imprimir error con formato
static func print_error(message: String) -> void:
	push_error("❌ ", message)

## Imprimir info de un nodo
static func print_node_info(node: Node) -> void:
	print_separator()
	print("Node Info:")
	print("  Name: ", node.name)
	print("  Type: ", node.get_class())
	print("  Path: ", node.get_path())
	print("  Children: ", node.get_child_count())
	print("  Groups: ", node.get_groups())
	print_separator()

## Medir tiempo de ejecución de una función
static func measure_time(callable: Callable) -> float:
	var start_time = Time.get_ticks_usec()
	callable.call()
	var end_time = Time.get_ticks_usec()
	return (end_time - start_time) / 1000000.0  # Convertir a segundos

# ==================== INPUT ====================

## Obtener dirección de input (WASD/Arrows)
static func get_movement_input() -> Vector2:
	var direction = Vector2.ZERO
	
	if Input.is_action_pressed("move_up"):
		direction.y -= 1
	if Input.is_action_pressed("move_down"):
		direction.y += 1
	if Input.is_action_pressed("move_left"):
		direction.x -= 1
	if Input.is_action_pressed("move_right"):
		direction.x += 1
	
	return direction.normalized()

## Verificar si alguna tecla de movimiento está presionada
static func is_moving() -> bool:
	return Input.is_action_pressed("move_up") or \
		   Input.is_action_pressed("move_down") or \
		   Input.is_action_pressed("move_left") or \
		   Input.is_action_pressed("move_right")

# ==================== TWEENS ====================

## Crear tween con configuración común
static func create_tween_smooth(node: Node, _duration: float = 0.3) -> Tween:
	var tween = node.create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	return tween

## Fade in de un nodo
static func fade_in(node: CanvasItem, duration: float = 0.3) -> void:
	node.modulate.a = 0.0
	var tween = create_tween_smooth(node, duration)
	tween.tween_property(node, "modulate:a", 1.0, duration)

## Fade out de un nodo
static func fade_out(node: CanvasItem, duration: float = 0.3) -> void:
	var tween = create_tween_smooth(node, duration)
	tween.tween_property(node, "modulate:a", 0.0, duration)

## Scale bounce effect
static func bounce_scale(node: Node2D, target_scale: float = 1.2, duration: float = 0.2) -> void:
	var original_scale = node.scale
	var tween = create_tween_smooth(node, duration)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(node, "scale", original_scale * target_scale, duration)
	tween.tween_property(node, "scale", original_scale, duration)

# ==================== VIEWPORT ====================

## Obtener tamaño del viewport
static func get_viewport_size() -> Vector2:
	return DisplayServer.window_get_size()

## Obtener centro del viewport
static func get_viewport_center() -> Vector2:
	return get_viewport_size() / 2.0

## Verificar si un punto está dentro del viewport
static func is_in_viewport(point: Vector2, margin: float = 0.0) -> bool:
	var size = get_viewport_size()
	return point.x >= -margin and point.y >= -margin and \
		   point.x <= size.x + margin and point.y <= size.y + margin

# ==================== RECURSOS ====================

## Cargar escena de forma segura
static func load_scene_safe(path: String) -> PackedScene:
	if not ResourceLoader.exists(path):
		push_error("Scene not found: ", path)
		return null
	
	var scene = load(path) as PackedScene
	if not scene:
		push_error("Failed to load scene: ", path)
		return null
	
	return scene

## Verificar si un recurso existe
static func resource_exists(path: String) -> bool:
	return ResourceLoader.exists(path)
