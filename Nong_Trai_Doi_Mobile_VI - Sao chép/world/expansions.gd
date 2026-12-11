extends Node2D

## Mở rộng thế giới (M7): rừng, hồ câu cá, NPC, cây cầu, vườn hoa bí mật,
## bàn chế tạo. Tất cả là placeholder vẽ code (xem docs/ASSETS_MISSING.md).
## Tác động nhau qua tương tác "Nuôi/R" của từng người chơi.

const EmoteBubble := preload("res://world/emote_bubble.gd")
const TREE_STATIC := preload("res://farm_pixel/plants/tree_apple.png")
const WindFX := preload("res://world/wind_fx.gd")
const FLOWERS_STATIC := preload("res://farm_pixel/plants/flowers.png")
const POND_SCENE := preload("res://farm_pixel/pond/pond.tscn")

## Vùng rừng: các cây gỗ (chặt lấy gỗ, hồi sinh qua ngày).
const TREE_POSITIONS := [
	Vector2(452, 208), Vector2(508, 184), Vector2(566, 214),
	Vector2(620, 180), Vector2(548, 262), Vector2(608, 258),
]
## Vị trí các điểm tương tác.
const NPC_POS := Vector2(584, 420)
const LAKE_RECT := Rect2(600, 336, 180, 120)
const FISH_SPOT := Vector2(690, 468)
const BRIDGE_POS := Vector2(420, 176)
const GARDEN_POS := Vector2(592, 300)
const WORKBENCH_POS := Vector2(300, 320)
const INTERACT_RADIUS := 34.0

## Công thức chế tạo — data-driven. cost_stock: {"wood_stock": n}.
const CRAFTS := [
	{"id": "lantern_stock", "label": "Đèn lồng", "cost": {"wood_stock": 3}},
	{"id": "flower_stand_stock", "label": "Giá hoa", "cost": {"wood_stock": 2}},
]
const HOUSE_UPGRADE_COST := {"wood_stock": 10}

## Hội thoại NPC Ông Câu (câu cá ở hồ).
const NPC_LINES := [
	[
		{"speaker": "Ông Câu", "text": "Chào hai bạn trẻ! Hồ này nhiều cá lắm."},
		{"speaker": "Ông Câu", "text": "Đứng gần bờ, bấm tương tác là bắt được cá. Cá nướng rất ngon đấy!"},
	],
	[
		{"speaker": "Ông Câu", "text": "Cây cầu cũ trong rừng hỏng rồi. Mang 5 khối gỗ, hai người cùng sửa nhé."},
	],
	[
		{"speaker": "Ông Câu", "text": "Trong rừng có một vườn hoa bí mật... nếu hai bạn cùng chăm sóc nó sẽ nở rộ."},
	],
]

var world
var trees_alive: Array = []
var tree_sprites: Array = []
var garden_sprite: Sprite2D
var bridge_repaired := false
var garden_bloomed := false
var garden_watered := [false, false]
var npc_line_index := 0

var ui_layer: CanvasLayer
var craft_panel: PanelContainer
var craft_buttons: Array = []


func _ready() -> void:
	world = get_parent()
	y_sort_enabled = true
	trees_alive.resize(TREE_POSITIONS.size())
	for i in range(trees_alive.size()):
		trees_alive[i] = true
	_build_sprites()
	world.day_cycle.day_advanced.connect(_on_day_advanced)
	_build_craft_ui()
	_build_lake_collider()


## Dựng sprite cây táo / vườn hoa từ bộ art mới (thân đứng yên, tán lay gió).
func _build_sprites() -> void:
	for i in range(TREE_POSITIONS.size()):
		# Thân + tán cây đứng yên bên dưới; lớp tán phía trên (che người chơi) lay gió.
		# Hai lớp dùng chung pha gió nên khớp nhau tuyệt đối.
		var phase := randf() * TAU
		var tree := Sprite2D.new()
		tree.texture = TREE_STATIC
		tree.region_enabled = true
		tree.region_rect = Rect2(0, 0, 64, 29)
		tree.position = TREE_POSITIONS[i]
		tree.offset = Vector2(0, -46.5)
		tree.z_index = 1
		add_child(tree)
		WindFX.apply(tree, 3.0, 56.0, 3.0, 1.3, phase, 1.7)
		var trunk := Sprite2D.new()
		trunk.texture = TREE_STATIC
		trunk.offset = Vector2(0, -29)
		trunk.z_index = -1
		tree.add_child(trunk)
		WindFX.apply(trunk, 3.0, 56.0, 3.0, 1.3, phase, 1.7)
		tree_sprites.append(tree)
	garden_sprite = Sprite2D.new()
	garden_sprite.texture = FLOWERS_STATIC
	garden_sprite.position = GARDEN_POS
	garden_sprite.offset = Vector2(0, -30)
	garden_sprite.scale = Vector2(0.5, 0.5)
	add_child(garden_sprite)
	WindFX.apply(garden_sprite, 3.0, 40.0, 2.0, 1.7, -1.0, 1.4)
	_sync_sprites()


func _wind_frames(tex: Texture2D, fh: int) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("sway")
	sf.set_animation_speed("sway", 8.0)
	sf.set_animation_loop("sway", true)
	for i in range(int(tex.get_width()) / 64):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 64, 0, 64, fh)
		sf.add_frame("sway", at)
	return sf


## Đồng bộ hiển thị sprite với trạng thái cây sống / vườn nở.
func _sync_sprites() -> void:
	for i in range(tree_sprites.size()):
		tree_sprites[i].visible = bool(trees_alive[i])
	if garden_sprite != null:
		garden_sprite.modulate = Color(1, 1, 1) if garden_bloomed else Color(0.55, 0.55, 0.5)


func _on_day_advanced(_day_in_month: int) -> void:
	for i in range(trees_alive.size()):
		trees_alive[i] = true
	_sync_sprites()
	queue_redraw()


## Gọi từ coop_manager khi bấm tương tác. Trả về true nếu đã xử lý.
func try_interact(player: Node2D) -> bool:
	var pos: Vector2 = player.global_position
	if pos.distance_to(WORKBENCH_POS) <= INTERACT_RADIUS + 6:
		open_craft_menu()
		return true
	if pos.distance_to(NPC_POS) <= INTERACT_RADIUS:
		_talk_npc()
		return true
	if pos.distance_to(BRIDGE_POS) <= INTERACT_RADIUS:
		_touch_bridge(player)
		return true
	if pos.distance_to(GARDEN_POS) <= INTERACT_RADIUS:
		_touch_garden(player)
		return true
	if world.get("festival") != null and world.festival.try_interact(player):
		return true
	for i in range(TREE_POSITIONS.size()):
		if trees_alive[i] and pos.distance_to(TREE_POSITIONS[i]) <= INTERACT_RADIUS:
			_chop_tree(i, player)
			return true
	if FISH_SPOT.distance_to(pos) <= 44.0 or _near_lake_edge(pos):
		_go_fishing(player)
		return true
	return false


func _near_lake_edge(pos: Vector2) -> bool:
	var clamped := Vector2(
		clampf(pos.x, LAKE_RECT.position.x, LAKE_RECT.end.x),
		clampf(pos.y, LAKE_RECT.position.y, LAKE_RECT.end.y)
	)
	return clamped.distance_to(pos) <= 16.0


func _chop_tree(index: int, player: Node2D) -> void:
	trees_alive[index] = false
	var clicker = world.player
	clicker.player_data["wood_stock"] = int(clicker.player_data.get("wood_stock", 0)) + 1
	world.hotbar_update_stocks()
	EmoteBubble.spawn(world, TREE_POSITIONS[index] + Vector2(0, -20), "+1 Gỗ", Color(0.8, 0.65, 0.4))
	_sync_sprites()
	queue_redraw()


func _go_fishing(player: Node2D) -> void:
	player.action_locked = true
	EmoteBubble.spawn(world, player.global_position + Vector2(0, -22), "Câu cá...", Color(0.6, 0.8, 1))
	await get_tree().create_timer(1.5).timeout
	if not is_instance_valid(player):
		return
	player.action_locked = false
	var clicker = world.player
	clicker.player_data["fish_stock"] = int(clicker.player_data.get("fish_stock", 0)) + 1
	world.hotbar_update_stocks()
	EmoteBubble.spawn(world, player.global_position + Vector2(0, -22), "+1 Cá", Color(0.6, 0.8, 1))


func _talk_npc() -> void:
	var box = world.quest_manager.dialogue_box
	box.show_dialogue(NPC_LINES[npc_line_index % NPC_LINES.size()])
	npc_line_index += 1


func _touch_bridge(player: Node2D) -> void:
	if bridge_repaired:
		EmoteBubble.spawn(world, BRIDGE_POS + Vector2(0, -20), "Cầu đã vững", Color(0.8, 0.8, 0.8))
		return
	var clicker = world.player
	var other: Node2D = _other_player(player)
	var both_near := other != null and is_instance_valid(other) \
			and other.global_position.distance_to(BRIDGE_POS) <= 80.0
	if int(clicker.player_data.get("wood_stock", 0)) < 5:
		EmoteBubble.spawn(world, BRIDGE_POS + Vector2(0, -20), "Cần 5 gỗ để sửa cầu", Color(1, 0.8, 0.5))
	elif not both_near:
		EmoteBubble.spawn(world, BRIDGE_POS + Vector2(0, -20), "Gọi người ấy đến cùng sửa nhé", Color(1, 0.8, 0.5))
	else:
		bridge_repaired = true
		clicker.player_data["wood_stock"] = int(clicker.player_data["wood_stock"]) - 5
		world.hotbar_update_stocks()
		if world.couple != null:
			world.couple._add_love(5.0)
		world.quest_manager.notify2("bridge")
		if world.get("memories") != null:
			world.memories.add("bridge", "Sửa cây cầu trong rừng cùng nhau")
		EmoteBubble.spawn(world, BRIDGE_POS + Vector2(0, -20), "Cây cầu được sửa rồi! ♥", Color(0.7, 1, 0.7))
	queue_redraw()


func _touch_garden(player: Node2D) -> void:
	if garden_bloomed:
		EmoteBubble.spawn(world, GARDEN_POS + Vector2(0, -20), "Vườn hoa rực rỡ ♥", Color(1, 0.7, 0.9))
		return
	var pid := 2 if player == world.coop.p2 else 1
	if garden_watered[pid - 1]:
		EmoteBubble.spawn(world, GARDEN_POS + Vector2(0, -20), "Chờ người ấy tưới cùng nhé", Color(1, 0.8, 0.6))
		return
	garden_watered[pid - 1] = true
	EmoteBubble.spawn(world, GARDEN_POS + Vector2(0, -20), "Tưới vườn hoa...", Color(0.6, 0.85, 1))
	if garden_watered[0] and garden_watered[1]:
		garden_bloomed = true
		if world.couple != null:
			world.couple._add_love(6.0)
		world.quest_manager.notify2("garden")
		if world.get("memories") != null:
			world.memories.add("garden", "Vườn hoa bí mật nở rộ")
		EmoteBubble.spawn(world, GARDEN_POS + Vector2(0, -24), "Vườn hoa bí mật nở rộ! ♥♥", Color(1, 0.6, 0.9))
	_sync_sprites()
	queue_redraw()


func _other_player(player: Node2D) -> Node2D:
	return world.coop.p2 if player == world.coop.p1 else world.coop.p1


func _build_craft_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	craft_panel = PanelContainer.new()
	var box := VBoxContainer.new()
	var title := Label.new()
	title.text = "Bàn chế tạo"
	box.add_child(title)
	for craft in CRAFTS:
		var btn := Button.new()
		btn.text = "%s (%d gỗ)" % [craft["label"], craft["cost"]["wood_stock"]]
		btn.pressed.connect(_on_craft_pressed.bind(craft["id"]))
		box.add_child(btn)
		craft_buttons.append(btn)
	var upgrade_btn := Button.new()
	upgrade_btn.name = "UpgradeButton"
	upgrade_btn.text = "Nâng cấp nhà (%d gỗ)" % HOUSE_UPGRADE_COST["wood_stock"]
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	box.add_child(upgrade_btn)
	craft_buttons.append(upgrade_btn)
	var close_btn := Button.new()
	close_btn.text = "Đóng"
	close_btn.pressed.connect(close_craft_menu)
	box.add_child(close_btn)
	craft_panel.add_child(box)
	craft_panel.set_anchors_preset(Control.PRESET_CENTER)
	craft_panel.position = Vector2(-160, -110)
	craft_panel.visible = false
	ui_layer.add_child(craft_panel)


func open_craft_menu() -> void:
	craft_panel.visible = true


func close_craft_menu() -> void:
	craft_panel.visible = false


## Hồ pixel art thay cho hình chữ nhật placeholder, giữ va chạm bờ hồ.
func _build_lake_collider() -> void:
	var pond := POND_SCENE.instantiate()
	pond.name = "Pond"
	pond.position = LAKE_RECT.get_center()
	pond.z_index = 0
	add_child(pond)


func _on_craft_pressed(craft_id: String) -> void:
	var craft: Dictionary = {}
	for c in CRAFTS:
		if c["id"] == craft_id:
			craft = c
	var data: Dictionary = world.player.player_data
	for key in craft["cost"]:
		if int(data.get(key, 0)) < int(craft["cost"][key]):
			world.couple._show_toast("Thiếu nguyên liệu: cần %d %s" % [craft["cost"][key], "gỗ" if key == "wood_stock" else key])
			return
	for key in craft["cost"]:
		data[key] = int(data[key]) - int(craft["cost"][key])
	data[craft_id] = int(data.get(craft_id, 0)) + 1
	world.hotbar_update_stocks()
	world.couple._show_toast("Đã chế tạo: %s" % craft["label"])


func _on_upgrade_pressed() -> void:
	var data: Dictionary = world.player.player_data
	for key in HOUSE_UPGRADE_COST:
		if int(data.get(key, 0)) < int(HOUSE_UPGRADE_COST[key]):
			world.couple._show_toast("Chưa đủ gỗ để nâng cấp nhà")
			return
	for key in HOUSE_UPGRADE_COST:
		data[key] = int(data[key]) - int(HOUSE_UPGRADE_COST[key])
	world.hotbar_update_stocks()
	world.house.upgrade()
	close_craft_menu()
	world.couple._show_toast("Ngôi nhà được nâng cấp! Mở thêm món Súp cá.")
	if world.couple != null:
		world.couple._add_love(4.0)


func save_data() -> Dictionary:
	return {
		"trees_alive": trees_alive,
		"bridge_repaired": bridge_repaired,
		"garden_bloomed": garden_bloomed,
		"garden_watered": garden_watered,
	}


func load_data(saved: Dictionary) -> void:
	var saved_trees: Array = saved.get("trees_alive", [])
	for i in range(mini(saved_trees.size(), trees_alive.size())):
		trees_alive[i] = bool(saved_trees[i])
	bridge_repaired = bool(saved.get("bridge_repaired", false))
	garden_bloomed = bool(saved.get("garden_bloomed", false))
	var saved_watered: Array = saved.get("garden_watered", [false, false])
	for i in range(mini(saved_watered.size(), garden_watered.size())):
		garden_watered[i] = bool(saved_watered[i])
	_sync_sprites()
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	# Gốc cây còn lại sau khi chặt (thân cây đã là sprite art mới).
	for i in range(TREE_POSITIONS.size()):
		if not trees_alive[i]:
			draw_rect(Rect2(TREE_POSITIONS[i] + Vector2(-3, -6), Vector2(6, 6)), Color(0.45, 0.3, 0.2))
	# Hồ nước đã dùng sprite animation; chỉ giữ nhãn bến câu cá.
	draw_string(font, FISH_SPOT + Vector2(-24, 8), "Bến câu cá", HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(1, 1, 1, 0.8))
	# NPC Ông Câu
	draw_circle(NPC_POS + Vector2(0, -6), 7.0, Color(0.9, 0.75, 0.6))
	draw_rect(Rect2(NPC_POS + Vector2(-5, 0), Vector2(10, 12)), Color(0.4, 0.45, 0.6))
	draw_string(font, NPC_POS + Vector2(-20, 20), "Ông Câu", HORIZONTAL_ALIGNMENT_CENTER, 40, 8, Color(1, 1, 1, 0.9))
	# Cây cầu (hỏng / đã sửa)
	var plank_col := Color(0.55, 0.4, 0.28) if bridge_repaired else Color(0.4, 0.32, 0.26)
	for j in range(4):
		draw_rect(Rect2(BRIDGE_POS + Vector2(-14 + j * 8, -4), Vector2(6, 12)), plank_col)
	if not bridge_repaired:
		draw_line(BRIDGE_POS + Vector2(-12, 6), BRIDGE_POS + Vector2(12, -6), Color(0.3, 0.2, 0.15), 1.5)
	draw_string(font, BRIDGE_POS + Vector2(-24, 16), "Cây cầu", HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(1, 1, 1, 0.8))
	# Vườn hoa bí mật (sprite hoa mới, chỉ còn nhãn)
	draw_string(font, GARDEN_POS + Vector2(-28, 14), "Vườn bí mật", HORIZONTAL_ALIGNMENT_CENTER, 56, 8, Color(1, 1, 1, 0.8))
	# Bàn chế tạo
	draw_rect(Rect2(WORKBENCH_POS + Vector2(-10, -6), Vector2(20, 12)), Color(0.6, 0.42, 0.28))
	draw_circle(WORKBENCH_POS + Vector2(-5, -8), 3.0, Color(0.7, 0.7, 0.75))
	draw_circle(WORKBENCH_POS + Vector2(5, -8), 3.0, Color(1, 0.8, 0.4))
	draw_string(font, WORKBENCH_POS + Vector2(-24, 18), "Bàn chế tạo", HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(1, 1, 1, 0.9))
