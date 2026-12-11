extends Node2D

## Bong bóng emote dùng chung: nổi lên rồi tự biến mất.
## Dùng cho cảm xúc động vật, nhân vật và hiệu ứng trái tim (M4).

var text := ""
var color := Color(1, 1, 1, 0.95)
var _life := 1.4
var _age := 0.0


static func spawn(parent: Node, global_pos: Vector2, bubble_text: String, bubble_color: Color = Color(1, 1, 1, 0.95)) -> void:
	var bubble: Node2D = new()
	bubble.text = bubble_text
	bubble.color = bubble_color
	bubble.global_position = global_pos
	bubble.z_index = 10
	parent.add_child(bubble)


func _process(delta: float) -> void:
	_age += delta
	position.y -= 12.0 * delta
	if _age >= _life:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var fade := clampf(1.0 - (_age / _life - 0.6) / 0.4, 0.0, 1.0)
	var col := Color(color.r, color.g, color.b, color.a * fade)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
	var half := Vector2(maxf(text_size.x * 0.5 + 6.0, 12.0), 9.0)
	# Vòng tròn trắng mờ làm nền bong bóng
	draw_circle(Vector2.ZERO, half.x, Color(1, 1, 1, 0.75 * fade))
	draw_arc(Vector2.ZERO, half.x, 0.0, TAU, 24, Color(0.2, 0.2, 0.2, 0.6 * fade), 1.0)
	draw_string(font, Vector2(-text_size.x * 0.5, 3.5), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10, col)
