extends Control

const Operations := preload("res://data/store/operations.gd")
const COLORS := [Color("#82e9fb"), Color("#f7bc6c"), Color("#baa1ff"), Color("#f591cb")]
var _angle := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(188, 206)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func spin_to(index: int) -> void:
	if index < 0 or index >= Operations.WHEEL.size():
		return
	var between := 0.0
	for prior in index:
		between += int(Operations.WHEEL[prior].chance)
	between += int(Operations.WHEEL[index].chance) * 0.5
	var stop := TAU * (3.0 - between / 100.0)
	var spin := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	spin.tween_method(_set_angle, _angle, stop, 1.15)


func _set_angle(value: float) -> void:
	_angle = value
	queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, 107)
	var radius := 85.0
	draw_circle(center, radius + 8.0, Color("#243754"), true, -1.0, true)
	var start := _angle - PI * 0.5
	for index in Operations.WHEEL.size():
		var sweep: float = int(Operations.WHEEL[index].chance) * TAU / 100.0
		var wedge := PackedVector2Array([center])
		for step in range(41):
			wedge.append(center + Vector2.from_angle(start + sweep * step / 40.0) * radius)
		draw_colored_polygon(wedge, COLORS[index].darkened(0.35))
		draw_line(center, wedge[1], Color("#10192a"), 2.0, true)
		start += sweep
	draw_arc(center, radius, 0.0, TAU, 100, Color("#e8f3ff"), 2.0, true)
	draw_circle(center, 18.0, Color("#152844"), true, -1.0, true)
	draw_circle(center, 8.0, Color("#e8f3ff"), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([center + Vector2(-11, -101), center + Vector2(11, -101),
		center + Vector2(0, -75)]), Color("#f5fbff"))
