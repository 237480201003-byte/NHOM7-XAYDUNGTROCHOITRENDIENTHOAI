extends Node2D

## Một quả pháo hoa nhỏ: bay lên rồi nổ thành các vòng tròn sáng.

const RISE_TIME := 0.7
const BURST_TIME := 1.6
const COLOR := Color(1.0, 0.75, 0.35)

var t := 0.0
var burst_hue := 0.0


func _ready() -> void:
	burst_hue = randf()


func _process(delta: float) -> void:
	t += delta
	if t > RISE_TIME + BURST_TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if t <= RISE_TIME:
		var pos := Vector2(0, 60 - t / RISE_TIME * 60)
		draw_circle(pos, 2.5, COLOR)
	else:
		var bt := (t - RISE_TIME) / BURST_TIME
		var radius := 40.0 * bt
		var alpha := 1.0 - bt
		var col := Color.from_hsv(burst_hue, 0.5, 1.0, alpha)
		for i in range(10):
			var angle := TAU * i / 10.0
			draw_circle(Vector2(0, -60) + Vector2(cos(angle), sin(angle)) * radius, 3.0, col)
		draw_circle(Vector2(0, -60), 6.0 * (1.0 - bt), Color(1, 1, 1, alpha))
