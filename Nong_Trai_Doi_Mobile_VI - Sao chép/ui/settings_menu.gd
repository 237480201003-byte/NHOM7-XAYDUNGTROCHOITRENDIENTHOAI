extends CanvasLayer

## Cài đặt (M9): âm lượng, toàn màn hình, bật/tắt bảng điều khiển cảm ứng.
## Lưu ra user://settings.json và áp dụng khi mở game.

const SETTINGS_PATH := "user://settings.json"

var master_volume := 1.0
var fullscreen := false
var touch_enabled := true

var panel: PanelContainer
var volume_slider: HSlider
var fullscreen_btn: Button
var touch_btn: Button


func _ready() -> void:
	layer = 6
	_load_settings()
	_build_ui()
	_apply_settings()


func _build_ui() -> void:
	# Nút mở menu cài đặt, góc trên phải (dùng được cả cảm ứng)
	var open_btn := Button.new()
	open_btn.text = "⚙"
	open_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	open_btn.offset_left = -42.0
	open_btn.offset_top = 42.0
	open_btn.offset_right = -6.0
	open_btn.offset_bottom = 70.0
	open_btn.pressed.connect(toggle)
	add_child(open_btn)

	panel = PanelContainer.new()
	var box := VBoxContainer.new()
	var title := Label.new()
	title.text = "Cài đặt"
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	box.add_child(title)

	var volume_row := HBoxContainer.new()
	var volume_label := Label.new()
	volume_label.text = "Âm lượng:"
	volume_row.add_child(volume_label)
	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = master_volume
	volume_slider.custom_minimum_size = Vector2(180, 20)
	volume_slider.value_changed.connect(_on_volume_changed)
	volume_row.add_child(volume_slider)
	box.add_child(volume_row)

	fullscreen_btn = Button.new()
	fullscreen_btn.text = _fullscreen_text()
	fullscreen_btn.pressed.connect(_on_fullscreen_toggled)
	box.add_child(fullscreen_btn)

	touch_btn = Button.new()
	touch_btn.text = _touch_text()
	touch_btn.pressed.connect(_on_touch_toggled)
	box.add_child(touch_btn)

	var close_btn := Button.new()
	close_btn.text = "Đóng"
	close_btn.pressed.connect(toggle)
	box.add_child(close_btn)

	panel.add_child(box)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-130, -90)
	panel.visible = false
	add_child(panel)


func toggle() -> void:
	panel.visible = not panel.visible


func _on_volume_changed(value: float) -> void:
	master_volume = value
	_apply_settings()
	_save_settings()


func _on_fullscreen_toggled() -> void:
	fullscreen = not fullscreen
	fullscreen_btn.text = _fullscreen_text()
	_apply_settings()
	_save_settings()


func _on_touch_toggled() -> void:
	touch_enabled = not touch_enabled
	touch_btn.text = _touch_text()
	_apply_settings()
	_save_settings()


func _fullscreen_text() -> String:
	return "Toàn màn hình: BẬT" if fullscreen else "Toàn màn hình: TẮT"


func _touch_text() -> String:
	return "Điều khiển cảm ứng: BẬT" if touch_enabled else "Điều khiển cảm ứng: TẮT"


func _apply_settings() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(bus, master_volume <= 0.0)
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(mode)
	for pad in get_tree().get_nodes_in_group("touch_pad"):
		pad.set_touch_enabled(touch_enabled)


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	master_volume = clampf(float(data.get("master_volume", 1.0)), 0.0, 1.0)
	fullscreen = bool(data.get("fullscreen", false))
	touch_enabled = bool(data.get("touch_enabled", true))


func _save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"master_volume": master_volume,
		"fullscreen": fullscreen,
		"touch_enabled": touch_enabled,
	}))
	file.close()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("settings_toggle"):
		toggle()
