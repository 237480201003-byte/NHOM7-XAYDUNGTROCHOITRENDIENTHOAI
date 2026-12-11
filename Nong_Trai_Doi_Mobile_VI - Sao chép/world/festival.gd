extends Node2D

## Lễ hội ánh sáng (M8): thả đèn hồ, pháo hoa, mở chế độ tự do.
## Chuẩn bị: chế tạo đèn lồng ở bàn chế tạo, rồi thả đèn ở bờ hồ.
## Đủ 3 đèn thả -> điểm lễ hội kích hoạt đêm hội với pháo hoa.

const EmoteBubble := preload("res://world/emote_bubble.gd")
const FIREWORK_SCRIPT := preload("res://world/firework.gd")

const SPOT_POS := Vector2(612, 478)
const LANTERN_TARGET := 3
const FIREWORK_COUNT := 5
const INTERACT_RADIUS := 34.0

var world
var released := 0
var festival_done := false
var festival_running := false
var fireworks: Array = []

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	world = get_parent()
	rng.randomize()


## Gọi từ expansions.try_interact (bờ hồ cạnh điểm lễ hội).
func try_interact(player: Node2D) -> bool:
	if player.global_position.distance_to(SPOT_POS) > INTERACT_RADIUS:
		return false
	if festival_done:
		EmoteBubble.spawn(world, SPOT_POS + Vector2(0, -20), "Đêm hội thật đẹp ♥", Color(1, 0.85, 0.5))
		return true
	if festival_running:
		return true
	var data: Dictionary = world.player.player_data
	if int(data.get("lantern_stock", 0)) > 0:
		data["lantern_stock"] = int(data["lantern_stock"]) - 1
		released += 1
		world.hotbar_update_stocks()
		EmoteBubble.spawn(world, SPOT_POS + Vector2(0, -20),
				"Đã thả đèn (%d/%d)" % [released, LANTERN_TARGET], Color(1, 0.9, 0.5))
		if released >= LANTERN_TARGET:
			_start_festival()
		queue_redraw()
		return true
	EmoteBubble.spawn(world, SPOT_POS + Vector2(0, -20),
			"Chế tạo đèn lồng (3 gỗ) rồi thả ở đây (%d/%d)" % [released, LANTERN_TARGET],
			Color(1, 0.8, 0.5))
	return true


## Đêm hội: pháo hoa, cả hai cùng xem, ghi kỷ niệm.
func _start_festival() -> void:
	festival_running = true
	for pid in [1, 2]:
		var p: Node2D = world.coop.get("p%d" % pid)
		if p != null and is_instance_valid(p):
			p.global_position = SPOT_POS + Vector2(-20 + 40 * (pid - 1), 30)
			p.action_locked = true
	if world.couple != null:
		world.couple._add_love(8.0)
	for i in range(FIREWORK_COUNT):
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
		_launch_firework()
	await get_tree().create_timer(2.5).timeout
	for pid in [1, 2]:
		var p: Node2D = world.coop.get("p%d" % pid)
		if p != null and is_instance_valid(p):
			p.action_locked = false
	festival_done = true
	festival_running = false
	if world.get("memories") != null:
		world.memories.add("festival", "Đêm lễ hội ánh sáng bên hồ")
	if world.couple != null:
		world.couple._show_toast("Lễ hội ánh sáng rực rỡ! Chế độ tự do bắt đầu — sưu tập kỷ niệm (F3).")
	queue_redraw()


func _launch_firework() -> void:
	var fw: Node2D = Node2D.new()
	fw.set_script(FIREWORK_SCRIPT)
	fw.position = SPOT_POS + Vector2(rng.randf_range(-150, 80), rng.randf_range(-220, -120))
	add_child(fw)
	fireworks.append(fw)


func save_data() -> Dictionary:
	return {
		"released": released,
		"festival_done": festival_done,
	}


func load_data(saved: Dictionary) -> void:
	released = int(saved.get("released", 0))
	festival_done = bool(saved.get("festival_done", false))
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	# Điểm lễ hội: bàn nhỏ + biển hiệu
	draw_rect(Rect2(SPOT_POS + Vector2(-10, -6), Vector2(20, 12)), Color(0.65, 0.45, 0.3))
	draw_rect(Rect2(SPOT_POS + Vector2(-14, -16), Vector2(28, 8)), Color(0.85, 0.6, 0.25))
	draw_string(font, SPOT_POS + Vector2(-30, 16), "Lễ hội ánh sáng", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, Color(1, 1, 1, 0.9))
	# Đèn thả trôi nổi trên hồ
	for i in range(released):
		var pos := SPOT_POS + Vector2(-160 + i * 26.0, -60 + (i % 2) * 14.0)
		var glow := Color(1, 0.85, 0.4, 0.35)
		draw_circle(pos, 8.0, glow)
		draw_circle(pos, 4.0, Color(1, 0.9, 0.6))
