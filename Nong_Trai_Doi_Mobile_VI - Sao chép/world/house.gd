extends Node2D

## Ngôi nhà (M5): góc nội thất trên chính map nông trại.
## Gồm: sàn gỗ, ghế sofa (ngồi), giường (ngủ qua ngày), bếp + bàn ăn
## (nấu ăn đôi, ăn món đã nấu), lò sưởi (cảnh kết ngày), cửa ra vào.
## Đồ nội thất là placeholder vẽ bằng code (xem docs/ASSETS_MISSING.md).

const EmoteBubble := preload("res://world/emote_bubble.gd")
## Ảnh nội thất 320x180, phóng x2 = đúng khung camera 640x360 của INTERIOR_RECT.
const ROOM_TEX_PATH := "res://farm_pixel/interior/house_room.png"

## Công thức món ăn — data-driven, nấu đôi cho món có pair = true.
const RECIPES := [
	{
		"id": "fried_egg", "label": "Trứng ốp la",
		"ingredients": {"egg_stock": 1}, "pair": false,
	},
	{
		"id": "tomato_soup", "label": "Súp cà chua",
		"ingredients": {"tomato_stock": 2}, "pair": true,
	},
	{
		"id": "grilled_fish", "label": "Cá nướng",
		"ingredients": {"fish_stock": 1}, "pair": false,
	},
]
## Món mở thêm khi nâng cấp nhà (M7).
const UPGRADE_RECIPE := {
	"id": "fish_soup", "label": "Súp cá",
	"ingredients": {"fish_stock": 2}, "pair": true,
}

## Các điểm nội thất (kind, vị trí, nhãn hiển thị).
## Nội thất nằm trong khu riêng bên phải bản đồ (INTERIOR_RECT),
## cửa nhà nối từ sân trước ngôi nhà lớn.
const PIECES := [
	{"kind": "sofa", "pos": Vector2(2120, 90), "label": "Sofa"},
	{"kind": "bed", "pos": Vector2(2480, 90), "label": "Giường"},
	{"kind": "stove", "pos": Vector2(2440, 270), "label": "Bếp"},
	{"kind": "table", "pos": Vector2(2500, 200), "label": "Bàn ăn"},
	{"kind": "fireplace", "pos": Vector2(2300, 98), "label": "Lò sưởi"},
	{"kind": "door_out", "pos": Vector2(472, 376), "label": "Cửa nhà"},
	{"kind": "door_in", "pos": Vector2(2060, 300), "label": "Cửa ra"},
]
const INTERACT_RADIUS := 30.0
## Khu nội thất = đúng một khung hình camera 640x360, đặt xa bản đồ chính
## (tilemap dùng tới px ~1184 nên phải né sang x=2000).
const INTERIOR_RECT := Rect2(2000, 0, 640, 360)
const FLOOR_RECT := Rect2(2040, 40, 560, 280)
## Thảm cửa ngoài / trong: đứng đây + giữ phím hướng cửa là tự vào/ra.
const DOOR_OUT_RECT := Rect2(458, 366, 28, 24)
const DOOR_IN_RECT := Rect2(2046, 288, 28, 24)

var world
var clicker
var couple
var recipes: Array = []
var upgraded := false
var ui_layer: CanvasLayer
var cook_panel: PanelContainer
var cook_label: Label
var recipe_buttons: Array = []
var seated: Dictionary = {}
var room_tex: Texture2D
var _time := 0.0


func _ready() -> void:
	world = get_parent()
	clicker = world.get_node("ClickingPlayerCharacter")
	couple = world.couple
	recipes = RECIPES.duplicate(true)
	z_index = 0
	if ResourceLoader.exists(ROOM_TEX_PATH):
		room_tex = load(ROOM_TEX_PATH) as Texture2D
	_build_walls()
	_build_cook_ui()


## Thảm cửa: giữ phím hướng vào cửa khi đứng trên thảm là tự vào/ra nhà.
func _process(delta: float) -> void:
	_time += delta
	if world.coop == null:
		return
	if is_indoor():
		queue_redraw()
	_check_door(DOOR_OUT_RECT, true)
	_check_door(DOOR_IN_RECT, false)


func _check_door(rect: Rect2, enters: bool) -> void:
	for pid in [1, 2]:
		var p: Node2D = _player(pid)
		if p == null or not is_instance_valid(p):
			continue
		if not rect.has_point(p.global_position):
			continue
		var up := Input.is_action_pressed("p1_up" if pid == 1 else "p2_up")
		var down := Input.is_action_pressed("p1_down" if pid == 1 else "p2_down")
		if enters and up:
			_enter_house(p)
		elif not enters and down:
			_exit_house(p)


## Tường vô hình quây khu nội thất và chắn khe hở giữa hai khu.
func _build_walls() -> void:
	for rect in [
		Rect2(2000, -16, 640, 16), Rect2(2000, 360, 640, 16),
		Rect2(1984, -16, 16, 392), Rect2(2640, -16, 16, 392),
		Rect2(2000, 0, 640, 70),
	]:
		var body := StaticBody2D.new()
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.extents = rect.size * 0.5
		col.shape = shape
		col.position = rect.get_center()
		body.add_child(col)
		add_child(body)


## Camera theo người chơi: khóa khung hình vào phòng khi đang ở trong nhà.
func is_indoor() -> bool:
	for pid in [1, 2]:
		var p: Node2D = _player(pid)
		if p != null and is_instance_valid(p) and INTERIOR_RECT.has_point(p.global_position):
			return true
	return false


func _refresh_cameras() -> void:
	var indoor := is_indoor()
	var limits := INTERIOR_RECT if indoor else Rect2(0, 0, 960, 800)
	var cams: Array = []
	if world.coop != null and world.coop.cam != null and is_instance_valid(world.coop.cam):
		cams.append(world.coop.cam)
	for pid in [1, 2]:
		var p: Node2D = _player(pid)
		var c = p.get_node_or_null("Camera2D") if p != null and is_instance_valid(p) else null
		if c != null:
			cams.append(c)
	for c in cams:
		c.limit_left = int(limits.position.x)
		c.limit_top = int(limits.position.y)
		c.limit_right = int(limits.end.x)
		c.limit_bottom = int(limits.end.y)
		# Tắt lướt mượt khi đổi khu để không quay qua khoảng trống giữa bản đồ.
		c.position_smoothing_enabled = not indoor
		if indoor:
			# Khớp đúng khung hình phòng, bỏ lướt qua khoảng trống giữa hai khu.
			c.position = limits.get_center()
		else:
			for pid in [1, 2]:
				var p: Node2D = _player(pid)
				if p != null and is_instance_valid(p) \
						and not INTERIOR_RECT.has_point(p.global_position):
					c.position = p.global_position
					break


func _build_cook_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	cook_panel = PanelContainer.new()
	var box := VBoxContainer.new()
	cook_label = Label.new()
	cook_label.text = "Bếp — chọn món muốn nấu"
	box.add_child(cook_label)
	for recipe in recipes:
		var btn := Button.new()
		var need := []
		for key in recipe["ingredients"]:
			need.append("%d %s" % [recipe["ingredients"][key], _ingredient_name(key)])
		btn.text = "%s (%s%s)" % [recipe["label"], " / ".join(need), " · nấu đôi" if recipe["pair"] else ""]
		btn.pressed.connect(_on_recipe_pressed.bind(recipe["id"]))
		box.add_child(btn)
		recipe_buttons.append(btn)
	var close_btn := Button.new()
	close_btn.text = "Đóng"
	close_btn.pressed.connect(close_cook_menu)
	box.add_child(close_btn)
	cook_panel.add_child(box)
	cook_panel.set_anchors_preset(Control.PRESET_CENTER)
	cook_panel.position = Vector2(-170, -70)
	cook_panel.visible = false
	ui_layer.add_child(cook_panel)


func _ingredient_name(stock_key: String) -> String:
	match stock_key:
		"egg_stock": return "trứng"
		"tomato_stock": return "cà chua"
		"milk_stock": return "sữa"
		"potato_stock": return "khoai tây"
		"carrot_stock": return "cà rốt"
		"fish_stock": return "cá"
		"beet_stock": return "củ dền"
		"pumpkin_stock": return "bí ngô"
		"wheat_stock": return "lúa mì"
	return stock_key


func open_cook_menu() -> void:
	_refresh_recipe_buttons()
	cook_panel.visible = true


func close_cook_menu() -> void:
	cook_panel.visible = false


func _refresh_recipe_buttons() -> void:
	var data: Dictionary = clicker.player_data
	for i in range(recipes.size()):
		var recipe: Dictionary = RECIPES[i]
		var ok := true
		for key in recipe["ingredients"]:
			if int(data.get(key, 0)) < int(recipe["ingredients"][key]):
				ok = false
		recipe_buttons[i].disabled = not ok


func _on_recipe_pressed(recipe_id: String) -> void:
	close_cook_menu()
	var recipe: Dictionary = {}
	for r in recipes:
		if r["id"] == recipe_id:
			recipe = r
	# Trừ nguyên liệu
	for key in recipe["ingredients"]:
		if int(clicker.player_data.get(key, 0)) < int(recipe["ingredients"][key]):
			world_couple_toast("Thiếu nguyên liệu!")
			return
	if recipe["pair"]:
		var stove_pos: Vector2 = _pos_of("stove")
		var both_near := true
		for pid in [1, 2]:
			var p: Node2D = _player(pid)
			if p == null or p.global_position.distance_to(stove_pos) > 90.0:
				both_near = false
		if not both_near:
			world_couple_toast("Món này cần cả hai cùng đứng cạnh bếp!")
			return
	for key in recipe["ingredients"]:
		clicker.player_data[key] = int(clicker.player_data[key]) - int(recipe["ingredients"][key])
	# Cùng nấu: khóa và cho cả hai bong bóng "đang nấu"
	var cookers: Array = []
	for pid in [1, 2]:
		var p: Node2D = _player(pid)
		if p != null and p.global_position.distance_to(_pos_of("stove")) <= 90.0:
			cookers.append(p)
			p.action_locked = true
			EmoteBubble.spawn(world, p.global_position + Vector2(0, -22), "Đang nấu...", Color(1, 0.85, 0.6))
	await get_tree().create_timer(1.6).timeout
	for p in cookers:
		if is_instance_valid(p):
			p.action_locked = false
	clicker.player_data[recipe["id"] + "_stock"] = int(clicker.player_data.get(recipe["id"] + "_stock", 0)) + 1
	world.hotbar_update_stocks()
	world_couple_toast("Đã nấu xong: %s!" % recipe["label"])
	if world.get("quest_manager") != null:
		world.quest_manager.notify("cook")
	if couple != null and recipe["pair"]:
		couple._add_love(4.0)


func _player(player_id: int) -> Node2D:
	if player_id == 1:
		return world.coop.p1
	return world.coop.p2


func _pos_of(kind: String) -> Vector2:
	for piece in PIECES:
		if piece["kind"] == kind:
			return piece["pos"]
	return Vector2.ZERO


func world_couple_toast(message: String) -> void:
	if couple != null:
		couple._show_toast(message)


## Người chơi bấm tương tác gần nội thất. Trả về true nếu đã xử lý.
func try_interact(player: Node2D) -> bool:
	var target: Dictionary = {}
	var best_dist := INTERACT_RADIUS
	for piece in PIECES:
		var d: float = player.global_position.distance_to(piece["pos"])
		if d < best_dist:
			best_dist = d
			target = piece
	if target.is_empty():
		return false
	match target["kind"]:
		"sofa":
			_toggle_sit(player, target["pos"])
		"bed":
			EmoteBubble.spawn(world, player.global_position + Vector2(0, -22), "Ngủ ngon nhé...", Color(0.85, 0.85, 1))
			world.day_cycle.sleep()
		"stove":
			open_cook_menu()
		"table":
			_eat_at_table(player)
		"fireplace":
			_fireplace_scene(player)
		"door_out":
			_enter_house(player)
		"door_in":
			_exit_house(player)
	return true


## Hai nhân vật vào/ra nhà cùng nhau để camera coop luôn khớp một khu.
func _enter_house(actor: Node2D) -> void:
	var door := _pos_of("door_in")
	_place(actor, door + Vector2(30, 0))
	var partner: Node2D = _player(2) if actor == world.coop.p1 else _player(1)
	if partner != null and is_instance_valid(partner):
		_place(partner, door + Vector2(54, 0))
	EmoteBubble.spawn(world, door + Vector2(0, -22), "Vào nhà", Color(1, 0.95, 0.8))
	_refresh_cameras()
	# Sự kiện cuối chương (M6): vào nhà khi việc đồng ruộng xong.
	if world.get("quest_manager") != null and world.quest_manager.finale_running \
			and world.quest_manager.chapter < 1:
		world.quest_manager.run_finale_dialogue()


func _exit_house(actor: Node2D) -> void:
	var door := _pos_of("door_out")
	_place(actor, door + Vector2(-24, 0))
	var partner: Node2D = _player(2) if actor == world.coop.p1 else _player(1)
	if partner != null and is_instance_valid(partner):
		_place(partner, door + Vector2(24, 0))
	EmoteBubble.spawn(world, door + Vector2(0, -22), "Ra ngoài", Color(1, 0.95, 0.8))
	_refresh_cameras()


func _place(p: Node2D, dest: Vector2) -> void:
	if seated.has(p.get_instance_id()):
		seated.erase(p.get_instance_id())
	p.action_locked = false
	p.global_position = dest


func _toggle_sit(player: Node2D, seat_pos: Vector2) -> void:
	if seated.has(player.get_instance_id()):
		seated.erase(player.get_instance_id())
		player.action_locked = false
		player.global_position = seat_pos + Vector2(0, 18)
		EmoteBubble.spawn(world, player.global_position + Vector2(0, -22), "Đứng dậy", Color(0.9, 0.9, 0.9))
	else:
		seated[player.get_instance_id()] = true
		player.global_position = seat_pos
		player.action_locked = true
		player.facing = Vector2.DOWN
		EmoteBubble.spawn(world, seat_pos + Vector2(0, -22), "Ngồi nghỉ thôi...", Color(1, 0.9, 0.75))


func _eat_at_table(player: Node2D) -> void:
	for recipe in recipes:
		var key: String = str(recipe["id"]) + "_stock"
		if int(clicker.player_data.get(key, 0)) > 0:
			clicker.player_data[key] = int(clicker.player_data[key]) - 1
			world.hotbar_update_stocks()
			EmoteBubble.spawn(world, player.global_position + Vector2(0, -22), "Ngon quá!", Color(1, 0.85, 0.6))
			if couple != null:
				couple._add_love(2.0)
			# Bữa tối đôi (M7): cả hai cùng ở bàn ăn khi có người ăn.
			var other: Node2D = _player(2) if player == world.coop.p1 else _player(1)
			if other != null and is_instance_valid(other) \
					and other.global_position.distance_to(_pos_of("table")) <= 70.0 \
					and player.global_position.distance_to(_pos_of("table")) <= 70.0 \
					and world.get("quest_manager") != null \
					and world.quest_manager.ch2_active("dinner"):
				couple._add_love(3.0)
				EmoteBubble.spawn(world, _pos_of("table") + Vector2(0, -24), "Bữa tối đôi ♥", Color(1, 0.7, 0.8))
				world.quest_manager.notify2("dinner")
			return
	EmoteBubble.spawn(world, player.global_position + Vector2(0, -22), "Chưa có món nào", Color(0.9, 0.9, 0.9))


## Nâng cấp nhà (M7): mở thêm món Súp cá và trang trí nhà mới.
func upgrade() -> void:
	if upgraded:
		return
	upgraded = true
	recipes.append(UPGRADE_RECIPE.duplicate(true))
	if world.get("memories") != null:
		world.memories.add("upgrade", "Nâng cấp ngôi nhà")
	var btn := Button.new()
	var need := []
	for key in UPGRADE_RECIPE["ingredients"]:
		need.append("%d %s" % [UPGRADE_RECIPE["ingredients"][key], _ingredient_name(key)])
	btn.text = "%s (%s%s)" % [UPGRADE_RECIPE["label"], " / ".join(need), " · nấu đôi" if UPGRADE_RECIPE["pair"] else ""]
	btn.pressed.connect(_on_recipe_pressed.bind(UPGRADE_RECIPE["id"]))
	cook_panel.get_child(0).add_child(btn)
	move_child_order(btn)
	queue_redraw()


func move_child_order(btn: Button) -> void:
	# Đưa nút món mới lên trước nút "Đóng".
	var box: VBoxContainer = cook_panel.get_child(0)
	box.move_child(btn, box.get_child_count() - 2)


func save_data() -> Dictionary:
	return {"upgraded": upgraded}


func load_data(saved: Dictionary) -> void:
	if bool(saved.get("upgraded", false)) and not upgraded:
		upgrade()


## Cảnh kết ngày: cả hai cùng ngồi cạnh lò sưởi rồi ngủ qua ngày.
func _fireplace_scene(player: Node2D) -> void:
	var fire_pos: Vector2 = _pos_of("fireplace")
	var other: Node2D = _player(2) if player == world.coop.p1 else _player(1)
	if other == null or not is_instance_valid(other) \
			or other.global_position.distance_to(fire_pos) > 70.0:
		EmoteBubble.spawn(world, player.global_position + Vector2(0, -22), "Gọi người ấy đến cùng ngắm lửa nhé", Color(1, 0.85, 0.7))
		return
	for p in [player, other]:
		p.action_locked = true
		EmoteBubble.spawn(world, p.global_position + Vector2(0, -22), "Ấm áp quá...", Color(1, 0.75, 0.55))
	if couple != null:
		couple._add_love(6.0)
	await get_tree().create_timer(1.8).timeout
	for p in [player, other]:
		if is_instance_valid(p):
			p.action_locked = false
	EmoteBubble.spawn(world, fire_pos + Vector2(0, -26), "♥♥", Color(1, 0.5, 0.65))
	world_couple_toast("Hai bạn ngồi cạnh lò sưởi và ngủ qua một ngày êm đềm")
	world.day_cycle.sleep()


## Điểm vào sự kiện cuối chương (gọi từ quest_manager khi xong nhiệm vụ).
func finish_farmwork() -> void:
	pass


## Cảnh lò sưởi cuối chương 1: hai người được đưa đến cạnh lửa, bấm cảnh, xong chương.
func fireplace_finale() -> void:
	var fire_pos: Vector2 = _pos_of("fireplace")
	for pid in [1, 2]:
		var p: Node2D = _player(pid)
		if p == null or not is_instance_valid(p):
			continue
		p.global_position = fire_pos + Vector2(-18 + 36 * (pid - 1), 22)
		p.action_locked = true
		EmoteBubble.spawn(world, p.global_position + Vector2(0, -22), "Ấm áp quá...", Color(1, 0.75, 0.55))
	_refresh_cameras()
	EmoteBubble.spawn(world, fire_pos + Vector2(0, -30), "♥♥♥", Color(1, 0.5, 0.65))
	await get_tree().create_timer(2.0).timeout
	for pid in [1, 2]:
		var p: Node2D = _player(pid)
		if p != null and is_instance_valid(p):
			p.action_locked = false
	if world.get("quest_manager") != null:
		world.quest_manager.finish_chapter()


func _draw() -> void:
	if room_tex == null:
		_draw_placeholder()
		return
	draw_texture_rect(room_tex, INTERIOR_RECT, false)
	if upgraded:
		_draw_upgrade_extras()
	_draw_fire()
	_draw_steam()
	_draw_dust()
	_draw_labels()


## Lửa lò sưởi: ba lớp ngọn lửa chập chờn, tàn lửa bay lên và quầng sáng ấm lan ra sàn.
func _draw_fire() -> void:
	var base := Vector2(2300, 78)
	var t := _time
	# Quầng sáng nhấp nháy
	var flick := 0.8 + 0.12 * sin(t * 9.0) + 0.08 * sin(t * 15.3 + 1.0)
	for i in range(5):
		var r := 30.0 + i * 16.0
		draw_circle(base + Vector2(0, 26), r, Color(1.0, 0.55, 0.2, 0.05 * flick * (1.0 - i * 0.15)))
	# Ngọn lửa: (chiều cao, độ rộng, màu)
	var layers := [
		[24.0, 16.0, Color(0.95, 0.35, 0.12, 0.95)],
		[17.0, 11.0, Color(1.0, 0.65, 0.18, 0.95)],
		[10.0, 6.0, Color(1.0, 0.92, 0.55, 0.95)],
	]
	for li in range(layers.size()):
		var h: float = layers[li][0]
		var w: float = layers[li][1]
		var col: Color = layers[li][2]
		for k in range(3):
			var ph := t * (7.0 + k * 2.3) + k * 2.1 + li
			var hh := h * (0.75 + 0.25 * sin(ph)) * (0.85 + 0.15 * (k % 2))
			var cx := base.x + (k - 1) * w * 0.55 + sin(ph * 0.7) * 1.6
			var pts := PackedVector2Array([
				Vector2(cx - w * 0.38, base.y),
				Vector2(cx - w * 0.2, base.y - hh * 0.5),
				Vector2(cx + sin(ph * 1.3) * 2.0, base.y - hh),
				Vector2(cx + w * 0.2, base.y - hh * 0.5),
				Vector2(cx + w * 0.38, base.y),
			])
			draw_colored_polygon(pts, col)
	# Tàn lửa
	for i in range(5):
		var f := fposmod(t * 0.7 + i * 0.2, 1.0)
		var sp := base + Vector2(sin(i * 7.3 + t) * 9.0 * f, -6.0 - f * 34.0)
		draw_rect(Rect2(sp, Vector2(1.5, 1.5)), Color(1, 0.8, 0.35, 1.0 - f))


## Hơi nước bốc lên từ nồi trên bếp.
func _draw_steam() -> void:
	var pot := Vector2(2434, 246)
	for i in range(3):
		var f := fposmod(_time * 0.45 + i / 3.0, 1.0)
		var p := pot + Vector2(sin(f * 6.0 + i * 2.0) * 3.0, -f * 22.0)
		draw_circle(p, 2.0 + f * 3.0, Color(1, 1, 1, 0.4 * (1.0 - f)))


## Hạt bụi lơ lửng trong vệt nắng cửa sổ.
func _draw_dust() -> void:
	for i in range(10):
		var sd := float(i) * 1.7
		var f := fposmod(_time * 0.05 + sd * 0.11, 1.0)
		var x := 2034.0 + f * 70.0 + sin(_time * 0.6 + sd) * 6.0 + i * 3.0
		var y := 86.0 + f * 100.0 + cos(_time * 0.5 + sd * 1.3) * 4.0
		var tw := 0.5 + 0.5 * sin(_time * 2.0 + sd * 3.0)
		draw_rect(Rect2(Vector2(x, y), Vector2(1.5, 1.5)), Color(1, 0.97, 0.8, 0.55 * tw))


## Nhà đã nâng cấp: viền vàng, ánh ấm và hai bình hoa nhỏ.
func _draw_upgrade_extras() -> void:
	draw_rect(INTERIOR_RECT, Color(1.0, 0.85, 0.4, 0.07))
	draw_rect(Rect2(INTERIOR_RECT.position + Vector2(8, 8), INTERIOR_RECT.size - Vector2(16, 16)), Color(0.95, 0.78, 0.25, 0.9), false, 2.0)
	for vp in [Vector2(2112, 214), Vector2(2570, 230)]:
		draw_rect(Rect2(vp + Vector2(-4, 0), Vector2(8, 10)), Color(0.55, 0.78, 0.9))
		draw_circle(vp + Vector2(-3, -3), 3.0, Color(1, 0.55, 0.7))
		draw_circle(vp + Vector2(3, -4), 3.0, Color(1, 0.85, 0.35))
		draw_circle(vp + Vector2(0, -7), 3.0, Color(1, 1, 1))


## Nhãn đồ vật chỉ hiện khi người chơi đến gần.
func _draw_labels() -> void:
	if world.coop == null:
		return
	var font := ThemeDB.fallback_font
	for piece in PIECES:
		var pos: Vector2 = piece["pos"]
		for pid in [1, 2]:
			var p: Node2D = _player(pid)
			if p != null and is_instance_valid(p) and p.global_position.distance_to(pos) <= INTERACT_RADIUS * 1.8:
				draw_string(font, pos + Vector2(-24, 22), piece["label"], HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(1, 1, 1, 0.95))
				break


## Khi chưa có ảnh nội thất thì vẽ khối màu như bản cũ.
func _draw_placeholder() -> void:
	# Vách gỗ sẫm + sàn gỗ sáng của khu nội thất
	draw_rect(INTERIOR_RECT, Color(0.3, 0.2, 0.15))
	draw_rect(FLOOR_RECT, Color(0.78, 0.6, 0.42) if upgraded else Color(0.72, 0.55, 0.38))
	var wall := Color(0.85, 0.7, 0.3) if upgraded else Color(0.55, 0.4, 0.28)
	draw_rect(FLOOR_RECT, wall, false, 2.0)
	var font := ThemeDB.fallback_font
	for piece in PIECES:
		var pos: Vector2 = piece["pos"]
		match piece["kind"]:
			"sofa":
				draw_rect(Rect2(pos + Vector2(-14, -8), Vector2(28, 14)), Color(0.85, 0.6, 0.65))
				draw_rect(Rect2(pos + Vector2(-14, -12), Vector2(28, 5)), Color(0.75, 0.5, 0.55))
			"bed":
				draw_rect(Rect2(pos + Vector2(-10, -16), Vector2(20, 30)), Color(0.9, 0.92, 0.98))
				draw_rect(Rect2(pos + Vector2(-10, -16), Vector2(20, 8)), Color(0.6, 0.7, 0.9))
			"stove":
				draw_rect(Rect2(pos + Vector2(-8, -8), Vector2(16, 14)), Color(0.45, 0.45, 0.5))
				draw_circle(pos + Vector2(0, -2), 4.0, Color(1, 0.55, 0.3))
			"table":
				draw_rect(Rect2(pos + Vector2(-10, -6), Vector2(20, 12)), Color(0.65, 0.48, 0.34))
			"fireplace":
				draw_rect(Rect2(pos + Vector2(-9, -12), Vector2(18, 20)), Color(0.5, 0.32, 0.28))
				draw_circle(pos + Vector2(0, 0), 5.0, Color(1, 0.6, 0.25))
			"door_out", "door_in":
				draw_rect(Rect2(pos + Vector2(-7, -9), Vector2(14, 16)), Color(0.72, 0.55, 0.38))
				draw_rect(Rect2(pos + Vector2(-7, -9), Vector2(14, 16)), Color(0.5, 0.36, 0.24), false, 1.5)
		draw_string(font, pos + Vector2(-16, 16), piece["label"], HORIZONTAL_ALIGNMENT_CENTER, 32, 8, Color(0.25, 0.18, 0.12, 0.85))
