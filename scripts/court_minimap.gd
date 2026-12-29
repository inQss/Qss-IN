extends Control
## Top-down schematic. Local coordinates mirror the procedural court layout.
var player_position := Vector3.ZERO
var player_heading: float = 0.0
var collected: Array[bool] = [false, false, false]
var gate_open: bool = false
var north_open: bool = false
const STONE := Color(0.35, 0.50, 0.52, 0.95)
const GOLD := Color(0.88, 0.66, 0.36)
const TEAL := Color(0.45, 0.90, 0.79)

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _point(x: float, z: float) -> Vector2:
    return Vector2(9.0 + (x + 20.0) * (size.x - 18.0) / 40.0, 9.0 + (z + 64.0) * (size.y - 18.0) / 86.0)

func _wall(x1: float, z1: float, x2: float, z2: float, color: Color = STONE) -> void:
    draw_line(_point(x1, z1), _point(x2, z2), color, 2.0, true)

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.044, 0.055, 0.90))
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.37, 0.38, 0.8), false, 1.0)
    draw_rect(Rect2(_point(-19.5,-63.5),_point(19.5,-25.5)-_point(-19.5,-63.5)),STONE,false,2.0)
    draw_rect(Rect2(_point(-12,-60),_point(12,-38)-_point(-12,-60)),Color(0.38,0.24,0.22,0.8),false,1.5)
    _wall(12,-25.5,16,-25.5,TEAL if north_open else GOLD)
    draw_rect(Rect2(_point(-19.5, -25.5), _point(19.5, 21.5) - _point(-19.5, -25.5)), STONE, false, 2.0)
    for side in [-1.0, 1.0]:
        var x: float = side * 9.0
        for segment in [Vector2(7.6, 12.0), Vector2(-2.75, 2.75), Vector2(-12.1, -7.5)]:
            _wall(x, segment.x, x, segment.y)
    _wall(-9, 12, -2.3, 12)
    _wall(2.3, 12, 12.3, 12)
    _wall(16.2, 12, 19.5, 12)
    _wall(-9, -12, -2.3, -12)
    _wall(2.3, -12, 9, -12)
    _wall(12.3, 12, 16.2, 12, TEAL if gate_open else GOLD)
    draw_arc(_point(0, 0), 22, 0, TAU, 30, Color(0.4, 0.4, 0.29, 0.8), 1.0, true)
    draw_rect(Rect2(_point(-5, -25), _point(5, -17) - _point(-5, -25)), Color(0.2, 0.4, 0.4, 0.6))
    var markers := [Vector2(-14, 0), Vector2(14, -5.7), Vector2(0, -23.2)]
    for i in range(markers.size()):
        var p := _point(markers[i].x, markers[i].y)
        var color := Color(0.25, 0.44, 0.43) if collected[i] else TEAL
        draw_colored_polygon(PackedVector2Array([p + Vector2(0,-5), p + Vector2(5,0), p + Vector2(0,5), p + Vector2(-5,0)]), color)
    draw_circle(_point(0, 17), 3.2, GOLD)
    var pos := _point(clampf(player_position.x, -20.0, 20.0), clampf(player_position.z, -64.0, 22.0))
    var dir := Vector2(-sin(player_heading), -cos(player_heading))
    draw_circle(pos, 5.2, Color(0.04, 0.07, 0.08))
    draw_circle(pos, 3.3, Color.WHITE)
    draw_line(pos, pos + dir * 9.0, Color.WHITE, 2.0, true)
