extends Node2D

## Helper para dibujar círculos en el AimingIndicator
## Se adjunta dinámicamente a los nodos que necesitan dibujar círculos

var radius: float = 50.0
var fill_color: Color = Color(1, 1, 1, 0.3)
var border_color: Color = Color(1, 1, 1, 0.8)
var border_width: float = 2.0
var segments: int = 32

func set_draw_params(r: float, fill: Color, border: Color, width: float, segs: int = 32) -> void:
	radius = r
	fill_color = fill
	border_color = border
	border_width = width
	segments = segs
	queue_redraw()

func _draw() -> void:
	# Dibujar relleno
	if fill_color.a > 0:
		draw_circle(Vector2.ZERO, radius, fill_color)
	
	# Dibujar borde
	if border_color.a > 0 and border_width > 0:
		draw_arc(Vector2.ZERO, radius, 0, TAU, segments, border_color, border_width, true)
