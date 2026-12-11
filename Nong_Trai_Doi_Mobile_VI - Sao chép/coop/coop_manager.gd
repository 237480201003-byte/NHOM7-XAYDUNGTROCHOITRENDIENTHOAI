extends Node

const PLAYER_SCENE := preload("res://player/player_character.tscn")
const P2_FRAMES := preload("res://player/resources/player_character_b.tres")
const MARKER_SCRIPT := preload("res://coop/coop_marker.gd")
const TOUCH_SCRIPT := preload("res://touch/touch_pad.gd")
const EmoteBubble := preload("res://world/emote_bubble.gd")
const P1_TINT := Color(0.78, 0.88, 1.0)
const P2_TINT := Color(1.0, 0.8, 0.9)
const CROP_LABELS := {
	"beet": "Củ dền",
	"potato": "Khoai tây",
	"tomato": "Cà chua",
	"french_beans": "Đậu cove",
	"pumpkin": "Bí ngô",
	"carrot": "Cà rốt",
	"onion": "Hành tây",
	"cauliflower": "Súp lơ",
	"turnip": "Củ cải",
	"wheat": "Lúa mì",
	"strawberry": "Dâu tây",
}

var auto_enable := true
var world
var clicker
var tile_map
var hotbar
var p1
var p2
var cam: Camera2D
var marker_one: Node2D
var marker_two: Node2D
var enabled := false
var p2_crop_index := 0
var hud: CanvasLayer
var info_label: Label
var touch_layer: CanvasLayer
var pad: Control
var is_touch := false

func _ready() -> void:
	world = get_parent()
	clicker = world.get_node("ClickingPlayerCharacter")
	tile_map = world.get_node("WorldTileMap")
	hotbar = world.get_node("HUD/HotBar")
	p1 = clicker.get_node("PlayerCharacter")
	is_touch = _detect_touch()
	_bind_actions()
	_build_hud()
	_build_touch()
	_refresh_hud()
	if auto_enable:
		call_deferred("toggle")

func _detect_touch() -> bool:
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"):
		return true
	return bool(ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false))

func _bind_actions() -> void:
	_add_action("p1_left", [KEY_A])
	_add_action("p1_right", [KEY_D])
	_add_action("p1_up", [KEY_W])
	_add_action("p1_down", [KEY_S])
	_add_action("p1_plant", [KEY_E])
	_add_action("p1_remove", [KEY_Q])
	_add_action("p1_next", [KEY_C])
	_add_action("p1_prev", [KEY_Z])
	_add_action("p1_hoe", [KEY_F])
	_add_action("p1_water", [KEY_G])
	_add_action("p1_harvest", [KEY_H])
	_add_action("p1_interact", [KEY_R])
	_add_action("tool_next", [KEY_T])
	_add_action("tool_prev", [KEY_Y])
	_add_action("p2_left", [KEY_LEFT])
	_add_action("p2_right", [KEY_RIGHT])
	_add_action("p2_up", [KEY_UP])
	_add_action("p2_down", [KEY_DOWN])
	_add_action("p2_plant", [KEY_SLASH, KEY_KP_0])
	_add_action("p2_remove", [KEY_PERIOD, KEY_KP_PERIOD])
	_add_action("p2_next", [KEY_BRACKETRIGHT, KEY_KP_ADD])
	_add_action("p2_prev", [KEY_BRACKETLEFT, KEY_KP_SUBTRACT])
	_add_action("p2_hoe", [KEY_COMMA])
	_add_action("p2_water", [KEY_L])
	_add_action("p2_harvest", [KEY_K])
	_add_action("p2_interact", [KEY_I])
	_add_action("p1_invite", [KEY_N])
	_add_action("p1_invite_cycle", [KEY_B])
	_add_action("p2_invite", [KEY_O])
	_add_action("p2_invite_cycle", [KEY_P])
	_add_action("memories_toggle", [KEY_F3])
	_add_action("settings_toggle", [KEY_F4])

func _add_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key_code in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key_code
		if not InputMap.action_has_event(action_name, event):
			InputMap.action_add_event(action_name, event)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 1
	add_child(hud)
	info_label = Label.new()
	info_label.position = Vector2(6, 58)
	info_label.add_theme_font_size_override("font_size", 12)
	info_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	info_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	info_label.add_theme_constant_override("outline_size", 4)
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_label.visible = false
	hud.add_child(info_label)

func _build_touch() -> void:
	touch_layer = CanvasLayer.new()
	touch_layer.layer = 4
	add_child(touch_layer)
	pad = TOUCH_SCRIPT.new()
	touch_layer.add_child(pad)
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_joystick("left", ["p1_left", "ui_left"], ["p1_right", "ui_right"], ["p1_up", "ui_up"], ["p1_down", "ui_down"], P1_TINT)
	pad.add_joystick("right", ["p2_left"], ["p2_right"], ["p2_up"], ["p2_down"], P2_TINT)
	pad.add_button("left", 0, "Cuốc", "p1_hoe", P1_TINT)
	pad.add_button("left", 1, "Trồng", "p1_plant", P1_TINT)
	pad.add_button("left", 2, "Tưới", "p1_water", P1_TINT)
	pad.add_button("left", 3, "Thu", "p1_harvest", P1_TINT)
	pad.add_button("left", 4, "Đổi cây", "p1_next", P1_TINT)
	pad.add_button("left", 5, "Nhổ", "p1_remove", P1_TINT)
	pad.add_button("left", 6, "Nuôi", "p1_interact", P1_TINT)
	pad.add_button("left", 7, "Mời", "p1_invite", P1_TINT)
	pad.add_button("right", 0, "Cuốc", "p2_hoe", P2_TINT)
	pad.add_button("right", 1, "Trồng", "p2_plant", P2_TINT)
	pad.add_button("right", 2, "Tưới", "p2_water", P2_TINT)
	pad.add_button("right", 3, "Thu", "p2_harvest", P2_TINT)
	pad.add_button("right", 4, "Đổi cây", "p2_next", P2_TINT)
	pad.add_button("right", 5, "Nuôi", "p2_interact", P2_TINT)
	pad.add_button("right", 6, "Mời", "p2_invite", P2_TINT)
	pad.add_button("right", 7, "Kỷ niệm", "memories_toggle", P2_TINT)
	pad.visible = is_touch

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		toggle()

func toggle() -> void:
	enabled = not enabled
	if enabled:
		_enable()
	else:
		_disable()
	_refresh_hud()

func _enable() -> void:
	p1.coop_active = true
	p2 = PLAYER_SCENE.instantiate()
	p2.player_id = 2
	var p2_sprite: AnimatedSprite2D = p2.get_node_or_null("AnimatedSprite2D")
	if p2_sprite != null:
		p2_sprite.sprite_frames = P2_FRAMES
	var p2_camera = p2.get_node_or_null("Camera2D")
	if p2_camera != null:
		p2.remove_child(p2_camera)
		p2_camera.free()
	p2.z_index = 1
	world.add_child(p2)
	p2.global_position = p1.global_position + Vector2(24, 0)
	clicker.extra_chars = [p2]
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 960
	cam.limit_bottom = 800
	cam.position_smoothing_enabled = true
	world.add_child(cam)
	cam.global_position = (p1.global_position + p2.global_position) * 0.5
	cam.make_current()
	var p1_camera = p1.get_node_or_null("Camera2D")
	if p1_camera != null:
		p1_camera.enabled = false
	var tile_size: Vector2i = tile_map.tile_set.tile_size
	marker_one = _make_marker(P1_TINT, Vector2(tile_size))
	marker_two = _make_marker(P2_TINT, Vector2(tile_size))

func _make_marker(color: Color, cell_size: Vector2) -> Node2D:
	var marker := Node2D.new()
	marker.set_script(MARKER_SCRIPT)
	marker.z_index = 2
	marker.cell_size = cell_size
	marker.marker_color = color
	world.add_child(marker)
	return marker

func _disable() -> void:
	p1.coop_active = false
	clicker.extra_chars = []
	var p1_camera = p1.get_node_or_null("Camera2D")
	if p1_camera != null:
		p1_camera.enabled = true
		p1_camera.make_current()
	if cam != null:
		cam.queue_free()
		cam = null
	if marker_one != null:
		marker_one.queue_free()
		marker_one = null
	if marker_two != null:
		marker_two.queue_free()
		marker_two = null
	if p2 != null:
		p2.queue_free()
		p2 = null

func _process(delta: float) -> void:
	if not enabled or p2 == null:
		return
	_update_camera(delta)
	var cell_one := _front_cell(p1)
	var cell_two := _front_cell(p2)
	marker_one.global_position = tile_map.to_global(tile_map.map_to_local(cell_one))
	marker_two.global_position = tile_map.to_global(tile_map.map_to_local(cell_two))
	if Input.is_action_just_pressed("p1_next"):
		_cycle_p1(1)
	if Input.is_action_just_pressed("p1_prev"):
		_cycle_p1(-1)
	if Input.is_action_just_pressed("p1_plant"):
		clicker.apply_tool_at(cell_one, "seed")
	if Input.is_action_just_pressed("p1_remove"):
		_remove(cell_one)
	if Input.is_action_just_pressed("p1_hoe"):
		clicker.apply_tool_at(cell_one, "hoe")
	if Input.is_action_just_pressed("p1_water"):
		clicker.apply_tool_at(cell_one, "water")
	if Input.is_action_just_pressed("p1_harvest"):
		clicker.apply_tool_at(cell_one, "harvest")
	if Input.is_action_just_pressed("p2_next"):
		_cycle_p2(1)
	if Input.is_action_just_pressed("p2_prev"):
		_cycle_p2(-1)
	if Input.is_action_just_pressed("p2_plant"):
		clicker.apply_tool_at(cell_two, "seed", 2)
	if Input.is_action_just_pressed("p2_remove"):
		_remove(cell_two)
	if Input.is_action_just_pressed("p2_hoe"):
		clicker.apply_tool_at(cell_two, "hoe", 2)
	if Input.is_action_just_pressed("p2_water"):
		clicker.apply_tool_at(cell_two, "water", 2)
	if Input.is_action_just_pressed("p2_harvest"):
		clicker.apply_tool_at(cell_two, "harvest", 2)
	if Input.is_action_just_pressed("p1_interact"):
		_interact_animal(p1)
	if Input.is_action_just_pressed("p2_interact"):
		_interact_animal(p2)
	if Input.is_action_just_pressed("p1_invite_cycle"):
		_couple_actions().cycle_action(1)
	if Input.is_action_just_pressed("p2_invite_cycle"):
		_couple_actions().cycle_action(2)
	if Input.is_action_just_pressed("p1_invite"):
		_invite_pressed(1)
	if Input.is_action_just_pressed("p2_invite"):
		_invite_pressed(2)

## Phím Mời: trên cảm ứng mở panel chọn hành động, trên PC gửi luôn.
func _invite_pressed(player_id: int) -> void:
	var actions = _couple_actions()
	if actions == null:
		return
	if is_touch:
		actions.open_chooser(player_id)
	else:
		actions.send_invite(player_id)

func _couple_actions():
	return world.get_node_or_null("CoupleActions")

func _update_camera(delta: float) -> void:
	if world.house != null and is_instance_valid(world.house) and world.house.is_indoor():
		# Trong nhà: khóa đúng khung hình phòng, không zoom theo khoảng cách.
		cam.global_position = world.house.INTERIOR_RECT.get_center()
		cam.zoom = Vector2.ONE
		return
	var a: Vector2 = p1.global_position
	var b: Vector2 = p2.global_position
	cam.global_position = (a + b) * 0.5
	var view := get_viewport().get_visible_rect().size
	var span := Vector2(absf(a.x - b.x) + 160.0, absf(a.y - b.y) + 120.0)
	var target := clampf(minf(view.x / span.x, view.y / span.y), 0.7, 1.0)
	var next := lerpf(cam.zoom.x, target, clampf(delta * 4.0, 0.0, 1.0))
	cam.zoom = Vector2(next, next)

func _front_cell(player) -> Vector2i:
	var feet: Vector2 = player.global_position + Vector2(0, 12) + player.facing * 14.0
	return tile_map.local_to_map(tile_map.to_local(feet))

func _cycle_p1(step: int) -> void:
	var count: int = clicker.crop_strnames.size()
	var index: int = clicker.crop_strnames.find(clicker.selected_crop)
	hotbar.select_slot(posmod(index + step, count))
	_refresh_hud()

func _cycle_p2(step: int) -> void:
	var count: int = clicker.crop_strnames.size()
	p2_crop_index = posmod(p2_crop_index + step, count)
	_refresh_hud()

func _remove(cell: Vector2i) -> void:
	if tile_map.crop_instances.has(cell):
		tile_map.remove_crop(cell)
		SoundHandler.play_sound(1)
		if world.get("quest_manager") != null:
			world.quest_manager.notify("remove")

## Tương tác với con vật gần nhất trong tầm: thu sản phẩm > cho ăn > vuốt ve.
## Ưu tiên nội thất nhà ở gần trước (ngồi, bếp, cửa...).
func _interact_animal(player: Node2D) -> void:
	if world.house != null and is_instance_valid(world.house) \
			and world.house.try_interact(player):
		return
	if world.features != null and is_instance_valid(world.features) \
			and world.features.try_interact(player):
		return
	for barn in get_tree().get_nodes_in_group("farm_barns"):
		if is_instance_valid(barn) and barn.try_interact(player):
			SoundHandler.play_sound(0)
			return
	var best: Node2D = null
	var best_dist := 42.0
	for animal in get_tree().get_nodes_in_group("farm_animals"):
		if not is_instance_valid(animal):
			continue
		var d: float = animal.global_position.distance_to(player.global_position)
		if d < best_dist:
			best_dist = d
			best = animal
	if best == null:
		return
	var result: String = best.interact()
	match result:
		"collected":
			var info: Dictionary = best.product_info()
			var key := str(info["id"]) + "_stock"
			clicker.player_data[key] = int(clicker.player_data.get(key, 0)) + 1
			world.hotbar_update_stocks()
			SoundHandler.play_sound(1)
			EmoteBubble.spawn(world, best.global_position + Vector2(0, -20), "+1 " + str(info["label"]), Color(1, 0.95, 0.6))
		"fed":
			SoundHandler.play_sound(0)
			EmoteBubble.spawn(world, best.global_position + Vector2(0, -20), "Đã cho ăn", Color(0.72, 1, 0.72))
			if world.get("quest_manager") != null:
				world.quest_manager.notify("feed")
		"pet":
			EmoteBubble.spawn(world, best.global_position + Vector2(0, -20), "♥", Color(1, 0.55, 0.7))

func _refresh_hud() -> void:
	pad.set_side_visible("right", enabled)
	pad.visible = is_touch and pad.touch_enabled
	info_label.text = ""
