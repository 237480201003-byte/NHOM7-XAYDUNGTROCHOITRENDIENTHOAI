extends Control

@export var player: Node2D

var normal_slot = preload("res://ui/assets/item_slot.png")
var clicked_slot = preload("res://ui/assets/clicked_slot.png")
var has_player: bool = false
## Nhãn số lượng trên từng ô (khớp thứ tự crop_strnames của người chơi).
var count_labels: Array = []
## Nhãn hiển thị vật phẩm (gỗ, cá, đèn).
var items_label: Label

@onready var grid_container := $SlotsRect/SlotsGrid
@onready var slots := grid_container.get_children()

# Called when the node enters the scene tree for the first time.
func _ready():
	if player:
		has_player = true
	else:
		print("Chưa gắn kho đồ cho người chơi.")
	_init_count_labels()
	_init_items_label()
	select_slot(0)
	update_stocks()
	# Không có mua/bán: gieo hạt tự do mọi loại cây, không giới hạn.

## Tạo (hoặc dùng lại) nhãn đếm số lượng trên mỗi ô nóng.
func _init_count_labels() -> void:
	count_labels.clear()
	for slot in slots:
		var label: Label = slot.get_node_or_null("Count")
		if label == null:
			label = Label.new()
			label.name = "Count"
			label.set_anchors_preset(Control.PRESET_FULL_RECT)
			label.offset_left = 1.0
			label.offset_top = -2.0
			label.offset_right = -1.0
			label.offset_bottom = -12.0
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			label.add_theme_font_override("font", preload("res://assets/Fonts/Kenney Pixel.ttf"))
			label.add_theme_font_size_override("font_size", 10)
			label.add_theme_color_override("font_color", Color(0.88, 0.88, 0.88))
			label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.64))
			label.add_theme_constant_override("outline_size", 3)
			slot.add_child(label)
		count_labels.append(label)

## Dải tài nguyên gọn nằm ngay trên thanh ô.
func _init_items_label() -> void:
	var strip := PanelContainer.new()
	strip.name = "ItemsStrip"
	strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	strip.offset_left = -96.0
	strip.offset_top = -64.0
	strip.offset_right = 96.0
	strip.offset_bottom = -44.0
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#24352ef2")
	style.border_color = Color("#668e73")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 1)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	strip.add_theme_stylebox_override("panel", style)
	add_child(strip)

	items_label = Label.new()
	items_label.name = "ItemsLabel"
	items_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	items_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	items_label.add_theme_font_override("font", preload("res://assets/Fonts/Kenney Pixel.ttf"))
	items_label.add_theme_font_size_override("font_size", 9)
	items_label.add_theme_color_override("font_color", Color("#e9dcb0"))
	items_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	items_label.add_theme_constant_override("shadow_offset_x", 1)
	items_label.add_theme_constant_override("shadow_offset_y", 1)
	strip.add_child(items_label)

## Cập nhật số lượng nông sản trong kho và vật phẩm hiện có.
func update_stocks() -> void:
	if not has_player:
		return
	var data: Dictionary = player.player_data
	for i in range(mini(count_labels.size(), player.crop_strnames.size())):
		var stock_key := str(player.crop_strnames[i]) + "_stock"
		count_labels[i].text = str(data.get(stock_key, 0))
	items_label.text = "Gỗ: %d · Cá: %d · Đèn: %d" % [
		int(data.get("wood_stock", 0)),
		int(data.get("fish_stock", 0)),
		int(data.get("lantern_stock", 0)),
	]

func reset_slot_selection():
	for x in range(slots.size()):
		slots[x].set_texture_normal(normal_slot)
		
func select_slot(x : int):
	reset_slot_selection()
	slots[x].set_texture_normal(clicked_slot)
	if has_player:
		player.selected_crop = player.crop_strnames[x]

func _on_beet_slot_pressed():
	select_slot(0)

func _on_potato_slot_pressed():
	select_slot(1)

func _on_tomato_slot_pressed():
	select_slot(2)

func _on_french_beans_slot_pressed():
	select_slot(3)

func _on_pumpkin_slot_pressed():
	select_slot(4)

func _on_carrot_slot_pressed():
	select_slot(5)

func _on_onion_slot_pressed():
	select_slot(6)

func _on_cauliflower_slot_pressed():
	select_slot(7)

func _on_turnip_slot_pressed():
	select_slot(8)

func _on_wheat_slot_pressed():
	select_slot(9)

func _on_strawberry_slot_pressed():
	select_slot(10)
