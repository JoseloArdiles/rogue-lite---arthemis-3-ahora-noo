class_name HallwayGenerator
extends RefCounted

## Genera pasillos entre habitaciones
func generate_hallways(rooms: Array[RoomData], center_room: RoomData) -> Array[Rect2i]:
	var hallways: Array[Rect2i] = []
	var connected_pairs: Dictionary = {}
	
	# Paso 1: Conectar cada habitación con su vecino más cercano
	for i in range(rooms.size()):
		var room = rooms[i]
		var room_center = room.rect.get_center()
		var closest_rooms: Array = []
		
		for j in range(rooms.size()):
			if i == j:
				continue
			
			var other = rooms[j]
			var other_center = other.rect.get_center()
			var distance = room_center.distance_to(other_center)
			
			closest_rooms.append({"room": other, "distance": distance, "index": j})
		
		closest_rooms.sort_custom(func(a, b): return a.distance < b.distance)
		
		if closest_rooms.size() > 0:
			var closest = closest_rooms[0]["room"]
			var pair_key = _get_pair_key(i, closest_rooms[0]["index"])
			
			if not connected_pairs.has(pair_key):
				var new_hallways = _create_hallway_between(room, closest)
				hallways.append_array(new_hallways)
				connected_pairs[pair_key] = true
	
	# Paso 2: Conectar habitaciones lejanas con el centro
	for i in range(rooms.size()):
		var room = rooms[i]
		if room.is_central:
			continue
		
		var center_index = rooms.find(center_room)
		var pair_key = _get_pair_key(i, center_index)
		
		if not connected_pairs.has(pair_key):
			var distance_to_center = room.rect.get_center().distance_to(center_room.rect.get_center())
			if distance_to_center > 15:
				var new_hallways = _create_hallway_between(room, center_room)
				hallways.append_array(new_hallways)
				connected_pairs[pair_key] = true
	
	return hallways

func _get_pair_key(index1: int, index2: int) -> String:
	var min_idx = mini(index1, index2)
	var max_idx = maxi(index1, index2)
	return str(min_idx) + "-" + str(max_idx)

func _create_hallway_between(room1: RoomData, room2: RoomData) -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	
	var center1 = room1.rect.get_center()
	var center2 = room2.rect.get_center()
	
	# 🎯 AUMENTA EL ANCHO DE PASILLOS: De 6 a 8 tiles
	var hallway_width = 8	# Más espacio para moverse
	
	# Pasillo Horizontal (Rectángulo que cubre el rango X, centrado en Y de room1)
	var hallway_h = Rect2i(
		mini(center1.x, center2.x) - (hallway_width / 2),
		center1.y - (hallway_width / 2),
		absi(center2.x - center1.x) + hallway_width,
		hallway_width
	)
	result.append(hallway_h)
	
	# Pasillo Vertical (Rectángulo que cubre el rango Y, centrado en X de room2)
	var hallway_v = Rect2i(
		center2.x - (hallway_width / 2),
		mini(center1.y, center2.y) - (hallway_width / 2),
		hallway_width,
		absi(center2.y - center1.y) + hallway_width
	)
	result.append(hallway_v)
	
	return result
