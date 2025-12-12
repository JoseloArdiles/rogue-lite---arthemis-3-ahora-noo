extends Node
class_name OfficeNavigationBaker

## 🗺️ OFFICE NAVIGATION BAKER
## ✅ Usa NavigationServer2D para evitar warnings
## ✅ Mejorado con mejor manejo de errores

# ==================== 🔧 CONFIGURACIÓN ====================

@export var tile_size: int = 64
@export var navigation_margin: float = 16.0 
@export var verbose_logging: bool = false

# ==================== 🗺️ GENERACIÓN ====================

## Generar NavigationPolygon desde TileMaps
func bake_navigation_from_tilemaps(
	floor_tilemap: TileMapLayer,
	wall_tilemap: TileMapLayer,
	floor_size: Vector2i
) -> NavigationPolygon:
	
	if not floor_tilemap:
		push_error("NavigationBaker: floor_tilemap is null!")
		return _create_minimal_navigation(floor_size)
	
	if verbose_logging:
		print("🗺️ Baking navigation polygon...")
	
	var nav_poly = NavigationPolygon.new()
	nav_poly.agent_radius = 10.0 
	
	var outlines = _find_walkable_area(floor_tilemap, wall_tilemap, floor_size)
	
	if outlines.is_empty():
		push_warning("No walkable area found! Creating minimal navigation.")
		return _create_minimal_navigation(floor_size)
	
	var source_geometry = NavigationMeshSourceGeometryData2D.new()
	
	for outline in outlines:
		nav_poly.add_outline(outline)
		source_geometry.add_traversable_outline(outline)
	
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, source_geometry)
	
	if verbose_logging:
		print("  ✅ Navigation baked with ", outlines.size(), " outlines")
	
	return nav_poly

# ==================== 🎯 API SIMPLIFICADA ====================

## Crear NavigationPolygon en memoria (sin tocar NavigationRegion2D)
func create_nav_polygon(
	floor_tilemap: TileMapLayer,
	wall_tilemap: TileMapLayer,
	floor_size: Vector2i
) -> NavigationPolygon:
	
	if not floor_tilemap:
		push_error("NavigationBaker: floor_tilemap is null!")
		return NavigationPolygon.new()
	
	if verbose_logging:
		print("🗺️ Creating navigation polygon in memory...")
	
	var nav_poly = NavigationPolygon.new()
	nav_poly.agent_radius = 15.0
	
	var outlines = _find_walkable_area(floor_tilemap, wall_tilemap, floor_size)
	
	if outlines.is_empty():
		push_warning("⚠️ No walkable area found. Returning minimal polygon.")
		return _create_minimal_navigation(floor_size)
	
	var source_geometry = NavigationMeshSourceGeometryData2D.new()
	
	for outline in outlines:
		if outline.size() < 3:
			push_warning("Skipping invalid outline with ", outline.size(), " points")
			continue
		
		nav_poly.add_outline(outline)
		source_geometry.add_traversable_outline(outline)
	
	# ✅ Bake usando NavigationServer2D (API moderna)
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, source_geometry)
	
	if verbose_logging:
		print("  ✅ Navigation polygon created successfully")
		print("    ├─ Outlines: ", nav_poly.get_outline_count())
		print("    └─ Agent radius: ", nav_poly.agent_radius)
	
	return nav_poly

# ==================== MÉTODOS PRIVADOS ====================

func _find_walkable_area(
	floor_tilemap: TileMapLayer, 
	wall_tilemap: TileMapLayer, 
	floor_size: Vector2i
) -> Array[PackedVector2Array]:
	
	# Crear grid de caminabilidad
	var walkable_grid: Array = []
	walkable_grid.resize(floor_size.y)
	
	for y in floor_size.y:
		var row: Array = []
		row.resize(floor_size.x)
		row.fill(false)
		walkable_grid[y] = row
	
	# Marcar tiles caminables
	var walkable_count = 0
	for y in floor_size.y:
		for x in floor_size.x:
			var pos = Vector2i(x, y)
			var has_floor = floor_tilemap and floor_tilemap.get_cell_source_id(pos) != -1
			var has_wall = wall_tilemap and wall_tilemap.get_cell_source_id(pos) != -1
			
			var is_walkable = has_floor and not has_wall
			walkable_grid[y][x] = is_walkable
			
			if is_walkable:
				walkable_count += 1
	
	if verbose_logging:
		print("  ├─ Walkable tiles: ", walkable_count, "/", floor_size.x * floor_size.y)
	
	if walkable_count == 0:
		push_warning("No walkable tiles found!")
		return []
	
	return _generate_outlines_from_grid(walkable_grid, floor_size)

func _generate_outlines_from_grid(
	walkable_grid: Array, 
	grid_size: Vector2i
) -> Array[PackedVector2Array]:
	
	var outlines: Array[PackedVector2Array] = []
	var main_outline = PackedVector2Array()
	
	# Encontrar bounds del área caminable
	var min_x = grid_size.x
	var max_x = 0
	var min_y = grid_size.y
	var max_y = 0
	
	for y in grid_size.y:
		for x in grid_size.x:
			if walkable_grid[y][x]:
				min_x = min(min_x, x)
				max_x = max(max_x, x)
				min_y = min(min_y, y)
				max_y = max(max_y, y)
	
	if min_x >= grid_size.x:
		push_warning("No valid bounds found for walkable area")
		return outlines
	
	# Aplicar margen
	var margin_tiles = int(navigation_margin / tile_size)
	var x1 = max(0, min_x - margin_tiles) * tile_size
	var y1 = max(0, min_y - margin_tiles) * tile_size
	var x2 = min(grid_size.x, max_x + margin_tiles + 1) * tile_size
	var y2 = min(grid_size.y, max_y + margin_tiles + 1) * tile_size
	
	# Crear outline rectangular
	main_outline.append(Vector2(x1, y1))
	main_outline.append(Vector2(x2, y1))
	main_outline.append(Vector2(x2, y2))
	main_outline.append(Vector2(x1, y2))
	
	outlines.append(main_outline)
	
	if verbose_logging:
		print("  ├─ Outline bounds: (", x1, ",", y1, ") to (", x2, ",", y2, ")")
		print("  └─ Outline area: ", (x2-x1) * (y2-y1), " pixels²")
	
	return outlines

func _create_minimal_navigation(floor_size: Vector2i) -> NavigationPolygon:
	if verbose_logging:
		print("  ⚠️ Creating minimal fallback navigation")
	
	var nav_poly = NavigationPolygon.new()
	nav_poly.agent_radius = 15.0
	
	var outline = PackedVector2Array([
		Vector2(navigation_margin, navigation_margin),
		Vector2(floor_size.x * tile_size - navigation_margin, navigation_margin),
		Vector2(floor_size.x * tile_size - navigation_margin, floor_size.y * tile_size - navigation_margin),
		Vector2(navigation_margin, floor_size.y * tile_size - navigation_margin)
	])
	
	var source = NavigationMeshSourceGeometryData2D.new()
	source.add_traversable_outline(outline)
	nav_poly.add_outline(outline)
	
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, source)
	
	return nav_poly

# ==================== 🔍 DEBUG ====================

func validate_nav_polygon(nav_poly: NavigationPolygon) -> bool:
	if not nav_poly:
		push_error("NavigationPolygon is null!")
		return false
	
	if nav_poly.get_outline_count() == 0:
		push_warning("NavigationPolygon has no outlines!")
		return false
	
	for i in range(nav_poly.get_outline_count()):
		var outline = nav_poly.get_outline(i)
		if outline.size() < 3:
			push_error("Outline ", i, " has less than 3 points!")
			return false
	
	if verbose_logging:
		print("✅ NavigationPolygon validated successfully")
		print("  ├─ Outlines: ", nav_poly.get_outline_count())
		print("  └─ Agent radius: ", nav_poly.agent_radius)
	
	return true

func print_polygon_info(nav_poly: NavigationPolygon) -> void:
	if not nav_poly:
		print("❌ NavigationPolygon is null")
		return
	
	print("╔═══════════════════════════════════════╗")
	print("║  🗺️ NAVIGATION POLYGON INFO          ║")
	print("╚═══════════════════════════════════════╝")
	print("  Outline count: ", nav_poly.get_outline_count())
	print("  Agent radius: ", nav_poly.agent_radius)
	
	for i in range(nav_poly.get_outline_count()):
		var outline = nav_poly.get_outline(i)
		print("  Outline ", i, ": ", outline.size(), " points")
		
		if outline.size() > 0:
			var min_point = outline[0]
			var max_point = outline[0]
			
			for point in outline:
				min_point.x = min(min_point.x, point.x)
				min_point.y = min(min_point.y, point.y)
				max_point.x = max(max_point.x, point.x)
				max_point.y = max(max_point.y, point.y)
			
			print("    └─ Bounds: ", min_point, " to ", max_point)
	
	print("═══════════════════════════════════════")
