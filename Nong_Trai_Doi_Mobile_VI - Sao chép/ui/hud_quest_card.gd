extends PanelContainer

## Thẻ nhiệm vụ góc trên trái, tự ẩn khi không có nhiệm vụ.
## Đuôi "(a/b)" của chuỗi nhiệm vụ được tách thành thanh tiến độ.

const ACCENT := Color("#e8c681")
const TRACK := Color("#241f19")
const PAPER := Color("#2c2a20")
const EDGE := Color("#6b5b3b")

var ui_font: Font
var title_label: Label
var count_label: Label
var bar: ProgressBar
var text: String = "":
	set(value):
		text = value
		_apply_text(value)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 1)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	add_child(box)

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 5)
	box.add_child(head)

	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(title_label, 8, Color("#ffe6a8"))
	head.add_child(title_label)

	count_label = Label.new()
	_style_label(count_label, 9, ACCENT)
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	head.add_child(count_label)

	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 4)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := _bar_style(TRACK)
	track.set_corner_radius_all(2)
	var fill := _bar_style(ACCENT)
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)

	visible = false
	_apply_text(text)


func _apply_text(value: String) -> void:
	visible = not value.strip_edges().is_empty()
	if title_label == null:
		return
	var title := value.strip_edges()
	var ratio := -1.0
	var count := ""
	var open := title.rfind("(")
	if open >= 0 and title.ends_with(")"):
		var inner := title.substr(open + 1, title.length() - open - 2)
		var parts := inner.split("/")
		if parts.size() == 2 and parts[0].strip_edges().is_valid_int() and parts[1].strip_edges().is_valid_int():
			var done := int(parts[0].strip_edges())
			var total := int(parts[1].strip_edges())
			title = title.substr(0, open).strip_edges()
			count = "%d/%d" % [done, total]
			ratio = float(done) / float(total) if total > 0 else 0.0
	title_label.text = title
	count_label.text = count
	bar.visible = ratio >= 0.0
	if ratio >= 0.0:
		bar.value = ratio


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	return style


func _style_label(label: Label, font_size: int, color: Color) -> void:
	if ui_font != null:
		label.add_theme_font_override("font", ui_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
