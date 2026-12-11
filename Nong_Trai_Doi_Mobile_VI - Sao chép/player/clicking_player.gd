extends Node2D

## Khoảng cách lớn để thao tác trồng trọt thoải mái trên màn hình mobile.
const MAX_PLAYER_PLANT_DIST : float = 1000
## Các công cụ nông nghiệp. "seed" = gieo hạt giữ nguyên hành vi cũ.
const TOOLS: Array[String] = ["hoe", "seed", "water", "harvest"]
const TOOL_LABELS := {
	"hoe": "Cuốc",
	"seed": "Gieo hạt",
	"water": "Tưới nước",
	"harvest": "Thu hoạch",
}
const crop_strnames: Array[StringName] = [
	&"beet",
	&"potato",
	&"tomato",
	&"french_beans",
	&"pumpkin",
	&"carrot",
	&"onion",
	&"cauliflower",
	&"turnip",
	&"wheat",
	&"strawberry",
]

## Tất cả hạt trong CropsPreloader đều được phép gieo, không kiểm tra mùa hay kho.
const FREE_PLANTING := true

# get the player 
@export var optional_char: CharacterBody2D

var selected_crop: StringName
var has_character: bool
var in_range : bool = true
## Công cụ đang chọn (một giá trị trong TOOLS). Mặc định là cuốc.
var tool_index: int = 0
## Extra characters (player 2 in local co-op) that can also reach the mouse cursor.
var extra_chars : Array = []
## Temporary solution for player data: a dictionary that keeps everything.
## Should be copied by the save system if implemented.
var player_data: Dictionary = {
	# Crop stocks
	"beet_stock": 0,
	"potato_stock": 0,
	"tomato_stock": 0,
	"french_beans_stock": 0,
	"pumpkin_stock": 0,
	"carrot_stock": 0,
	"onion_stock": 0,
	"cauliflower_stock": 0,
	"turnip_stock": 0,
	"wheat_stock": 0,
	"strawberry_stock": 0,
	# Cows (producers) and manure (product)
	"cows": 0,
	"manure_stock": 0,
	# Animal products (M3)
	"egg_stock": 0,
	"milk_stock": 0,
	"wool_stock": 0,
	"pork_stock": 0,
	# Dishes (M5)
	"fried_egg_stock": 0,
	"tomato_soup_stock": 0,
	# Thế giới mở rộng (M7)
	"wood_stock": 0,
	"fish_stock": 0,
	"lantern_stock": 0,
	"flower_stand_stock": 0
}

# TileMap reference
@onready var tile_map: TileMap = $"../WorldTileMap"
@onready var hotbar = $"../HUD/HotBar"

func _ready() -> void:
	selected_crop = crop_strnames[0]
	has_character = optional_char is CharacterBody2D
	if not has_character: 
		print("ClickingPlayer chưa gắn nhân vật, tạm dùng tầm với vô hạn.")
	

func _process(_delta) -> void:
	pass

func _unhandled_input(event) -> void:
	# Only check for range if character present.
	if event is InputEventMouse:
		_handle_mouse_click(event)
	elif event is InputEventKey:
		_handle_key_press(event)
	
## Docstring
func _handle_mouse_click(event: InputEventMouse) -> void:
	var pad = get_tree().get_first_node_in_group("touch_pad")
	if pad != null and pad.visible and pad.blocks(event.position):
		return
	if has_character:
		in_range = is_mouse_in_range()
	if not in_range:
		tile_map.set_tile_selector(tile_map.DEFAULT_SELECTOR_POS)
		return
	# get mouse position and convert it to tilemap coords
	var mouse_pos = get_global_mouse_position()
	var tile_mouse_pos = tile_map.local_to_map(mouse_pos)
	# Handle the event
	if event is InputEventMouseMotion:
		tile_map.set_tile_selector(tile_mouse_pos)
	elif event.is_action_pressed("add_crop"):
		apply_tool_at(tile_mouse_pos, current_tool())
	elif event.is_action_pressed("remove_crop"):
		tile_map.remove_crop(tile_mouse_pos)
		SoundHandler.play_sound(1)
		_notify_quest("remove")

## Docstring
func _handle_key_press(event: InputEventKey) -> void:
	if event.is_action_pressed("tool_next"):
		_cycle_tool(1)
	elif event.is_action_pressed("tool_prev"):
		_cycle_tool(-1)
	elif event.is_action_pressed("grow_crops"):
		for crop in tile_map.crop_instances.values():
			crop.grow(67)
	else:
		# Phím số 1..9, 0 và - chọn ô nóng tương ứng.
		for i in range(crop_strnames.size()):
			if event.is_action_pressed("slot_%d" % (i + 1)):
				selected_crop = crop_strnames[i]
				hotbar.select_slot(i)

## Chuyển công cụ hiện tại (cuống quanh danh sách TOOLS).
func _cycle_tool(step: int) -> void:
	tool_index = posmod(tool_index + step, TOOLS.size())

## Công cụ đang chọn.
func current_tool() -> String:
	return TOOLS[tool_index]

## Áp dụng công cụ vào một ô trên tilemap. Được dùng cả bằng chuột (P1)
## lẫn từ coop_manager cho nút cảm ứng / phím của từng người chơi.
## Trả về true nếu thao tác thành công.
func apply_tool_at(cell: Vector2i, tool_name: String, player_id: int = 1) -> bool:
	var success := false
	match tool_name:
		"hoe":
			success = tile_map.till(cell)
			if success:
				SoundHandler.play_sound(1)
		"seed":
			var had_crop: bool = tile_map.crop_instances.has(cell)
			tile_map.add_crop(cell, selected_crop)
			success = not had_crop and tile_map.crop_instances.has(cell)
			if success:
				SoundHandler.play_sound(0)
		"water":
			success = tile_map.water(cell)
			if success:
				SoundHandler.play_sound(0)
		"harvest":
			var crop_id: StringName = tile_map.harvest_crop(cell)
			if crop_id != &"":
				add_harvest(crop_id)
				success = true
				_sparkle_at(cell)
	# Cùng tưới khu vườn với người kia -> trái tim (M4)
	if success and tool_name == "water":
		var world_node := get_parent()
		if world_node != null and "couple_actions" in world_node:
			world_node.couple_actions.notify_water(player_id, cell)
	# Nhiệm vụ chương 1 (M6)
	if success:
		_notify_quest({"hoe": "hoe", "seed": "sow", "water": "water"}.get(tool_name, ""))
	return success

## Báo tiến trình nhiệm vụ cho quest_manager (nếu có trong world).
func _notify_quest(kind: String, amount := 1) -> void:
	if kind == "":
		return
	var world_node := get_parent()
	if world_node != null and world_node.get("quest_manager") != null:
		world_node.quest_manager.notify(kind, amount)

## Cộng nông sản thu hoạch được vào kho và cập nhật hiển thị.
func add_harvest(crop_id: StringName) -> void:
	var stock_key := str(crop_id) + "_stock"
	player_data[stock_key] = player_data.get(stock_key, 0) + 1
	if hotbar != null and is_instance_valid(hotbar):
		hotbar.update_stocks()

## Hiệu ứng lấp lánh tại ô vừa thu hoạch (lớp FarmDecor của world).
func _sparkle_at(cell: Vector2i) -> void:
	var world_node := get_parent()
	var decor = world_node.get_node_or_null("FarmDecor") if world_node != null else null
	if decor != null:
		decor.sparkle(tile_map.to_global(tile_map.map_to_local(cell)) + Vector2(0, -8))

## Docstring
func is_mouse_in_range() -> bool:
	# gets the mouse pos and calculates the distance of it to the player
	if FREE_PLANTING:
		return true
	var mouse_pos = get_global_mouse_position()
	if mouse_pos.distance_to(optional_char.global_position) < MAX_PLAYER_PLANT_DIST:
		return true
	for other in extra_chars:
		if is_instance_valid(other) and mouse_pos.distance_to(other.global_position) < MAX_PLAYER_PLANT_DIST:
			return true
	return false
