class_name RoomBuilder
extends RefCounted

## Genera habitaciones usando Binary Space Partitioning
func generate_rooms_bsp(space: Rect2i, min_size: int, max_size: int, depth: int = 0) -> Array[RoomData]:
	var result: Array[RoomData] = []
	
	# 🎯 REGLA 1: REDUCIR PROFUNDIDAD MÁXIMA
	if depth > 3:	# ANTES: 4 - Menos divisiones = habitaciones más grandes
		if space.size.x >= min_size and space.size.y >= min_size:
			var room = RoomData.new(space)
			room.create_standard_openings()
			result.append(room)
		return result
	
	# 🎯 REGLA 2: AUMENTAR EL UMBRAL MÍNIMO PARA DIVIDIR
	if space.size.x < min_size * 3 or space.size.y < min_size * 3:	# ANTES: * 2
		if space.size.x >= min_size and space.size.y >= min_size:
			var room = RoomData.new(space)
			room.create_standard_openings()
			result.append(room)
		return result
	
	# Decidir si dividir horizontal o verticalmente
	# 🎯 REGLA 3: PREFERIR DIVISIONES MÁS EQUILIBRADAS
	var split_horizontal = randf() > 0.5
	if space.size.x > space.size.y * 1.2:	# ANTES: 1.5 - Más sensible, prefiere dividir el lado largo (Vertical)
		split_horizontal = false
	elif space.size.y > space.size.x * 1.2:	# Prefrere dividir el lado largo (Horizontal)
		split_horizontal = true
	
	# Realizar la división
	if split_horizontal:
		# 🎯 REGLA 4: DEJAR MÁRGENES MÁS GRANDES AL DIVIDIR (Horizontal)
		var min_split = min_size + 2	# Margen adicional
		var max_split = space.size.y - min_size - 2
		
		# Asegurar que el rango de división es válido
		if min_split >= max_split:
			# Si no se puede dividir de manera segura con el margen, detener la recursión aquí
			if space.size.x >= min_size and space.size.y >= min_size:
				var room = RoomData.new(space)
				room.create_standard_openings()
				result.append(room)
			return result
			
		var split_y = randi_range(min_split, max_split)
		
		var space1 = Rect2i(space.position, Vector2i(space.size.x, split_y))
		var space2 = Rect2i(Vector2i(space.position.x, space.position.y + split_y), 
							Vector2i(space.size.x, space.size.y - split_y))
		result.append_array(generate_rooms_bsp(space1, min_size, max_size, depth + 1))
		result.append_array(generate_rooms_bsp(space2, min_size, max_size, depth + 1))
	else:
		# 🎯 REGLA 4: DEJAR MÁRGENES MÁS GRANDES AL DIVIDIR (Vertical)
		var min_split = min_size + 2
		var max_split = space.size.x - min_size - 2
		
		# Asegurar que el rango de división es válido
		if min_split >= max_split:
			# Si no se puede dividir de manera segura con el margen, detener la recursión aquí
			if space.size.x >= min_size and space.size.y >= min_size:
				var room = RoomData.new(space)
				room.create_standard_openings()
				result.append(room)
			return result
			
		var split_x = randi_range(min_split, max_split)
		
		var space1 = Rect2i(space.position, Vector2i(split_x, space.size.y))
		var space2 = Rect2i(Vector2i(space.position.x + split_x, space.position.y), 
							Vector2i(space.size.x - split_x, space.size.y))
		result.append_array(generate_rooms_bsp(space1, min_size, max_size, depth + 1))
		result.append_array(generate_rooms_bsp(space2, min_size, max_size, depth + 1))
	
	return result
