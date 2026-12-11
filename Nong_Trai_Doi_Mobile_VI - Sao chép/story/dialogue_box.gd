extends CanvasLayer

## Hộp thoại (M6): hiển thị dòng hội thoại từng bước, bấm phím/nút để chuyển.
## lines = [{ "speaker": "Tên", "text": "Nội dung" }, ...]

signal dialogue_finished

const EmoteBubble := preload("res://world/emote_bubble.gd")

var lines: Array = []
var index := 0
var is_open := false

var panel: PanelContainer
var speaker_label: Label
var text_label: Label
var next_btn: Button


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	var box := VBoxContainer.new()
	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 12)
	speaker_label.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(420, 44)
	text_label.add_theme_font_size_override("font_size", 11)
	box.add_child(speaker_label)
	box.add_child(text_label)
	next_btn = Button.new()
	next_btn.text = "Tiếp ▶"
	next_btn.pressed.connect(_advance)
	box.add_child(next_btn)
	panel.add_child(box)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.position = Vector2(-230, -110)
	panel.visible = false
	add_child(panel)


func show_dialogue(dialogue_lines: Array) -> void:
	if dialogue_lines.is_empty():
		dialogue_finished.emit()
		return
	lines = dialogue_lines
	index = 0
	is_open = true
	get_tree().paused = true
	panel.visible = true
	_show_current()


func _show_current() -> void:
	var line: Dictionary = lines[index]
	speaker_label.text = str(line.get("speaker", ""))
	text_label.text = str(line.get("text", ""))
	next_btn.text = "Kết thúc ✕" if index >= lines.size() - 1 else "Tiếp ▶"


func _advance() -> void:
	if not is_open:
		return
	index += 1
	if index >= lines.size():
		_close()
	else:
		_show_current()


func _close() -> void:
	is_open = false
	panel.visible = false
	get_tree().paused = false
	dialogue_finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("dialogue_next") or event.is_action_pressed("ui_accept"):
			_advance()
	elif event is InputEventMouseButton and event.pressed:
		if not panel.get_global_rect().has_point(event.position):
			_advance()
