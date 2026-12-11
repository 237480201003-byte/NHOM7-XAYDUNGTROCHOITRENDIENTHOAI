extends CanvasLayer

## Kỷ niệm (M8 - chế độ tự do): ghi lại các khoảnh khắc đặc biệt
## và cho xem lại trong album (F3 hoặc nút cảm ứng).

const MAX_MEMORIES := 50

var world
var memories: Array = []
var panel: PanelContainer
var list_label: Label
var is_open := false


func _ready() -> void:
	layer = 6
	world = get_parent()
	panel = PanelContainer.new()
	var box := VBoxContainer.new()
	var title := Label.new()
	title.text = "Album kỷ niệm (F3 để đóng)"
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	list_label = Label.new()
	list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list_label.custom_minimum_size = Vector2(380, 120)
	list_label.add_theme_font_size_override("font_size", 11)
	box.add_child(title)
	box.add_child(list_label)
	var close_btn := Button.new()
	close_btn.text = "Đóng"
	close_btn.pressed.connect(toggle)
	box.add_child(close_btn)
	panel.add_child(box)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-200, -100)
	panel.visible = false
	add_child(panel)


## Thêm một kỷ niệm với nhãn ngày hiện tại.
func add(id: String, label: String) -> void:
	for m in memories:
		if m["id"] == id:
			return
	var day_text := "Ngày ?, tháng ?"
	if world.get("day_cycle") != null:
		day_text = "Ngày %d/%d" % [world.day_cycle.day_in_month, world.day_cycle.MONTH_DAYS]
	memories.append({"id": id, "label": label, "day": day_text})
	_refresh()


func toggle() -> void:
	is_open = not is_open
	panel.visible = is_open
	if is_open:
		_refresh()


func _refresh() -> void:
	if memories.is_empty():
		list_label.text = "Chưa có kỷ niệm nào. Hãy cùng nhau làm những điều đáng nhớ!"
		return
	var lines := []
	for m in memories:
		lines.append("• %s — %s" % [m["label"], m["day"]])
	list_label.text = "\n".join(lines)


func save_data() -> Array:
	return memories


func load_data(saved: Array) -> void:
	memories = saved
	_refresh()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("memories_toggle"):
		toggle()
