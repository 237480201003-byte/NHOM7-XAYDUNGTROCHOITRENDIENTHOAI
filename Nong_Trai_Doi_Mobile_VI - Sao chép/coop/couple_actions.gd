extends Node

## Hệ mời - chấp nhận tương tác đôi (M4, theo spec mục 6.1):
## một người mời (vẫy tay / ngồi cạnh / ôm / tặng quà), người kia được
## quyền đồng ý hoặc từ chối — từ chối không có phạt nào.
## Kèm hiệu ứng trái tim khi cả hai cùng chăm một khu vườn.

const EmoteBubble := preload("res://world/emote_bubble.gd")
const ACTIONS := [
	{"id": "wave", "label": "Vẫy tay"},
	{"id": "sit", "label": "Ngồi cạnh"},
	{"id": "hug", "label": "Ôm"},
	{"id": "gift", "label": "Tặng quà"},
]
const INVITE_EXPIRE_SECONDS := 8.0
const SHARED_CARE_WINDOW := 4.0

var world
var coop
var couple
var clicker
var tile_map

var ui_layer: CanvasLayer
var chooser_panel: PanelContainer
var chooser_title: Label
var accept_panel: PanelContainer
var accept_label: Label

var pending: Dictionary = {}
var pending_expire := 0.0
var chooser_for: int = 0
var busy := false
var p1_action_index := 0
var p2_action_index := 0
var last_water := {
	1: {"time": -100.0, "cell": Vector2i(-999, -999)},
	2: {"time": -100.0, "cell": Vector2i(-999, -999)},
}


func _ready() -> void:
	world = get_parent()
	coop = world.coop
	couple = world.couple
	clicker = world.get_node("ClickingPlayerCharacter")
	tile_map = world.get_node("WorldTileMap")
	_build_ui()


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)

	# Panel chọn hành động mời (dành cho cảm ứng)
	chooser_panel = PanelContainer.new()
	var chooser_box := VBoxContainer.new()
	chooser_title = Label.new()
	chooser_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chooser_box.add_child(chooser_title)
	var chooser_buttons := HBoxContainer.new()
	for action in ACTIONS:
		var btn := Button.new()
		btn.text = action["label"]
		btn.custom_minimum_size = Vector2(70, 26)
		btn.pressed.connect(_on_chooser_action.bind(action["id"]))
		chooser_buttons.add_child(btn)
	var cancel_btn := Button.new()
	cancel_btn.text = "Hủy"
	cancel_btn.pressed.connect(close_chooser)
	chooser_box.add_child(chooser_buttons)
	chooser_box.add_child(cancel_btn)
	chooser_panel.add_child(chooser_box)
	chooser_panel.set_anchors_preset(Control.PRESET_CENTER)
	chooser_panel.position = Vector2(-150, -60)
	chooser_panel.visible = false
	ui_layer.add_child(chooser_panel)

	# Panel đồng ý / từ chối
	accept_panel = PanelContainer.new()
	var accept_box := VBoxContainer.new()
	accept_label = Label.new()
	accept_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	accept_box.add_child(accept_label)
	var accept_buttons := HBoxContainer.new()
	var yes_btn := Button.new()
	yes_btn.text = "Đồng ý"
	yes_btn.custom_minimum_size = Vector2(90, 26)
	yes_btn.pressed.connect(_accept_invite)
	var no_btn := Button.new()
	no_btn.text = "Từ chối"
	no_btn.custom_minimum_size = Vector2(90, 26)
	no_btn.pressed.connect(_decline_invite)
	accept_buttons.add_child(yes_btn)
	accept_buttons.add_child(no_btn)
	accept_box.add_child(accept_buttons)
	var hint := Label.new()
	hint.text = "(Mời: Đồng ý · Đổi hành động: Từ chối)"
	hint.add_theme_font_size_override("font_size", 9)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	accept_box.add_child(hint)
	accept_panel.add_child(accept_box)
	accept_panel.set_anchors_preset(Control.PRESET_CENTER)
	accept_panel.position = Vector2(-130, -50)
	accept_panel.visible = false
	ui_layer.add_child(accept_panel)


func _player(player_id: int) -> Node2D:
	return coop.p1 if player_id == 1 else coop.p2


func _other_id(player_id: int) -> int:
	return 2 if player_id == 1 else 1


## Đổi hành động mời đang chọn (phím B cho P1, P cho P2).
func cycle_action(player_id: int) -> void:
	if player_id == 1:
		p1_action_index = (p1_action_index + 1) % ACTIONS.size()
	else:
		p2_action_index = (p2_action_index + 1) % ACTIONS.size()


func current_action(player_id: int) -> String:
	var index := p1_action_index if player_id == 1 else p2_action_index
	return ACTIONS[index]["id"]


## Gửi lời mời từ player_id với hành động hiện chọn.
func send_invite(player_id: int) -> void:
	if busy or not pending.is_empty() or coop.p2 == null:
		return
	var from: Node2D = _player(player_id)
	var to: Node2D = _player(_other_id(player_id))
	if from == null or to == null:
		return
	var action := current_action(player_id)
	pending = {"from": player_id, "action": action}
	pending_expire = INVITE_EXPIRE_SECONDS
	var label := _action_label(action)
	accept_label.text = "%s, bạn có muốn %s cùng %s không?" % [
		"P2" if player_id == 1 else "P1", label, "P1" if player_id == 1 else "P2"]
	accept_panel.visible = true


func _action_label(action_id: String) -> String:
	for action in ACTIONS:
		if action["id"] == action_id:
			return action["label"]
	return action_id


## Mở panel chọn hành động (nút "Mời" trên cảm ứng).
func open_chooser(player_id: int) -> void:
	if busy or not pending.is_empty():
		return
	chooser_for = player_id
	chooser_title.text = "P%d muốn làm gì cùng nhau?" % player_id
	chooser_panel.visible = true


func close_chooser() -> void:
	chooser_for = 0
	chooser_panel.visible = false


func _on_chooser_action(action_id: String) -> void:
	var player_id := chooser_for
	close_chooser()
	if player_id != 0:
		if player_id == 1:
			p1_action_index = ACTIONS.find_custom(func(a): return a["id"] == action_id)
		else:
			p2_action_index = ACTIONS.find_custom(func(a): return a["id"] == action_id)
		send_invite(player_id)


func _process(delta: float) -> void:
	if not pending.is_empty():
		pending_expire -= delta
		if pending_expire <= 0.0:
			pending = {}
			accept_panel.visible = false


func _accept_invite() -> void:
	if busy or pending.is_empty():
		return
	busy = true
	accept_panel.visible = false
	var from_id: int = pending["from"]
	var action: String = pending["action"]
	pending = {}
	var a: Node2D = _player(from_id)
	var b: Node2D = _player(_other_id(from_id))
	var mid: Vector2 = (a.global_position + b.global_position) * 0.5
	a.action_locked = true
	b.action_locked = true
	var tween := create_tween().set_parallel(true)
	tween.tween_property(a, "global_position", mid + Vector2(-14, 0), 0.4)
	tween.tween_property(b, "global_position", mid + Vector2(14, 0), 0.4)
	await get_tree().create_timer(0.45).timeout
	EmoteBubble.spawn(world, a.global_position + Vector2(0, -22), _action_label(action), Color(1, 0.9, 0.6))
	match action:
		"hug":
			_spawn_hearts(mid + Vector2(0, -24), 5)
		"gift":
			_spawn_hearts(mid + Vector2(0, -24), 3)
			EmoteBubble.spawn(world, b.global_position + Vector2(0, -22), "Cảm ơn!", Color(1, 0.75, 0.8))
		"wave":
			EmoteBubble.spawn(world, b.global_position + Vector2(0, -22), "Chào bạn!", Color(0.85, 0.95, 1))
		"sit":
			EmoteBubble.spawn(world, mid + Vector2(0, -24), "Ngồi cạnh nhau", Color(0.95, 0.85, 1))
	await get_tree().create_timer(1.8).timeout
	a.action_locked = false
	b.action_locked = false
	if couple != null:
		couple._add_love(5.0)
		couple._show_toast("Hai bạn vừa %s cùng nhau" % _action_label(action).to_lower())
	busy = false


func _decline_invite() -> void:
	if pending.is_empty():
		return
	var to_id: int = _other_id(pending["from"])
	pending = {}
	accept_panel.visible = false
	var b: Node2D = _player(to_id)
	if b != null:
		EmoteBubble.spawn(world, b.global_position + Vector2(0, -22), "...", Color(0.8, 0.8, 0.85))


func _spawn_hearts(pos: Vector2, count: int) -> void:
	for i in range(count):
		var offset := Vector2(randf_range(-16, 16), randf_range(-6, 10))
		EmoteBubble.spawn(world, pos + offset, "♥", Color(1, 0.5, 0.65))


## Ghi nhận một người vừa tưới nước. Nếu người kia cũng tưới gần đó trong
## khoảng thời gian ngắn -> hiệu ứng trái tim "cùng chăm vườn" (mục 6.1).
func notify_water(player_id: int, cell: Vector2i) -> void:
	if coop == null or coop.p2 == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var other_id := _other_id(player_id)
	var other: Dictionary = last_water[other_id]
	if now - float(other["time"]) <= SHARED_CARE_WINDOW \
			and Vector2i(other["cell"]).distance_to(cell) <= 2:
		var mid: Vector2 = (tile_map.to_global(tile_map.map_to_local(cell))
			+ tile_map.to_global(tile_map.map_to_local(other["cell"]))) * 0.5
		_spawn_hearts(mid + Vector2(0, -10), 3)
		if couple != null:
			couple._add_love(2.0)
		last_water[other_id] = {"time": -100.0, "cell": Vector2i(-999, -999)}
		last_water[player_id] = {"time": -100.0, "cell": Vector2i(-999, -999)}
		return
	last_water[player_id] = {"time": now, "cell": cell}
