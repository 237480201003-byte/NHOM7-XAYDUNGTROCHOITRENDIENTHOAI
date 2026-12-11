extends CharacterBody2D

## Động vật nông trại (M3): state machine đơn giản
## (idle / wander / eat / sleep / follow), cho ăn, vuốt ve,
## thu sản phẩm và chỉ số thân thiết.
##
## Sprite dùng atlas mới cho heo/bò/gà/dê, giữ art cũ cho cừu/mèo/chó.

enum State { IDLE, WANDER, EAT, SLEEP, FOLLOW, TO_BARN, IN_BARN, EXIT_BARN }

## Cấu hình từng loài — data-driven, thêm loài mới chỉ cần thêm mục này.
const SPECIES := {
	"chicken": {
		"label": "Gà", "product": "egg", "product_label": "Trứng", "product_days": 1,
		"speed": 22.0, "follows": false, "sound_id": -1,
	},
	"cow": {
		"label": "Bò", "product": "milk", "product_label": "Sữa", "product_days": 2,
		"speed": 12.0, "follows": false, "sound_id": 4,
	},
	"goat": {
		"label": "Dê", "product": "milk", "product_label": "Sữa dê", "product_days": 2,
		"speed": 15.0, "follows": false, "sound_id": -1,
	},
	"sheep": {
		"label": "Cừu", "product": "wool", "product_label": "Len", "product_days": 3,
		"speed": 14.0, "follows": false, "sound_id": -1,
	},
	"pig": {
		"label": "Heo", "product": "pork", "product_label": "Thịt heo", "product_days": 2,
		"speed": 16.0, "follows": false, "sound_id": -1,
	},
	"cat": {
		"label": "Mèo", "product": "", "product_label": "", "product_days": 0,
		"speed": 26.0, "follows": false, "sound_id": -1,
	},
	"dog": {
		"label": "Chó", "product": "", "product_label": "", "product_days": 0,
		"speed": 40.0, "follows": true, "sound_id": -1,
	},
}

## Dáng đi theo loài: hz = nhịp bước/giây, hop = độ nhún (px), tilt = độ nghiêng thân (rad),
## squash = độ co giãn khi chạm đất, peck = độ cúi đầu khi ăn, shadow = bán kính bóng.
const GAIT := {
	"chicken": {"hz": 3.6, "hop": 1.6, "tilt": 0.10, "squash": 0.07, "peck": 0.55, "shadow": 6.0, "radius": 5.0},
	"cow": {"hz": 1.5, "hop": 0.9, "tilt": 0.03, "squash": 0.025, "peck": 0.22, "shadow": 11.0, "radius": 10.0},
	"goat": {"hz": 2.1, "hop": 1.2, "tilt": 0.05, "squash": 0.035, "peck": 0.28, "shadow": 8.0, "radius": 8.0},
	"sheep": {"hz": 1.9, "hop": 1.1, "tilt": 0.045, "squash": 0.035, "peck": 0.28, "shadow": 9.0, "radius": 8.0},
	"pig": {"hz": 2.3, "hop": 1.2, "tilt": 0.06, "squash": 0.04, "peck": 0.30, "shadow": 9.0, "radius": 8.0},
	"cat": {"hz": 3.0, "hop": 1.3, "tilt": 0.05, "squash": 0.05, "peck": 0.20, "shadow": 6.5, "radius": 6.0},
	"dog": {"hz": 3.4, "hop": 1.9, "tilt": 0.07, "squash": 0.06, "peck": 0.20, "shadow": 8.0, "radius": 7.0},
}
const ANIM_DIR := "res://farm_pixel/animals/"
const PACK_DIR := "res://farm_pixel/pack/animals/"
const PACK_ROWS := [
	"walk_down", "walk_up", "walk_right", "walk_left",
	"idle_right", "idle_left", "eat_right", "eat_left",
]
const PACK_ANIMALS := {
	"pig": {"sheet": "pig_sheet.png", "cell": Vector2i(36, 28), "anchor": Vector2(18, 26)},
	"cow": {"sheet": "cow_sheet.png", "cell": Vector2i(52, 46), "anchor": Vector2(26, 44)},
	"goat": {"sheet": "goat_sheet.png", "cell": Vector2i(44, 40), "anchor": Vector2(22, 38)},
	"chicken": {"sheet": "chicken_sheet.png", "cell": Vector2i(20, 16), "anchor": Vector2(10, 14)},
}
const ANIMATIONS := [
	"idle_left", "idle_right", "walk_left", "walk_right",
	"eat_left", "eat_right", "sleep_left", "sleep_right",
]
const FRAME_WIDTH := 32
const FRAME_HEIGHT := 32
const FRAME_COUNT := 8
const NIGHT_START := 0.85
const MORNING := 0.15
const FOLLOW_DISTANCE := 34.0
const SEPARATION_RADIUS := 22.0
const SEPARATION_FORCE := 18.0
const FARM_BOUNDS := Rect2(18, 18, 924, 740)
const EmoteBubble := preload("res://world/emote_bubble.gd")

@export var species: String = "chicken"

var state: State = State.IDLE
var state_timer: float = 1.0
var fed_today := false
var produce_counter: int = 0
var has_product := false
var affection: int = 0

var _config: Dictionary
var _wander_dir := Vector2.ZERO
var _wander_home: Vector2
var _sprite: AnimatedSprite2D
var _facing_left := false
var _target_vel := Vector2.ZERO
var _gait: Dictionary
var _anim_time := 0.0
var _step_phase := 0.0
var _hop := 0.0
var _turn_squash := 0.0
var _cur_tilt := 0.0
var _cur_scale := Vector2.ONE
var _cur_lift := 0.0
var _last_speed := 0.0
var _stride_blend := 0.0
var _anim_anchors := {}
var _target_barn: Node2D = null
var _barn_stage := 0


func _ready() -> void:
	add_to_group("farm_animals")
	_config = SPECIES.get(species, SPECIES["chicken"])
	_gait = GAIT.get(species, GAIT["chicken"])
	_step_phase = randf() * TAU
	_anim_time = randf() * 10.0
	_wander_home = global_position
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = float(_gait.get("radius", 7.0))
	shape.shape = circle
	add_child(shape)
	# Va chạm với bản đồ và hồ; khoảng cách giữa vật nuôi dùng steering.
	collision_layer = 0
	collision_mask = 1
	z_index = 1
	_init_sprite()
	var world := get_parent()
	if world != null and "day_cycle" in world:
		world.day_cycle.day_advanced.connect(_on_day_advanced)
	set_random_state()


## Dựng SpriteFrames từ atlas mới; giữ khung ngủ cũ cho loài đã có.
func _init_sprite() -> void:
	var frames := SpriteFrames.new()
	var loaded := false
	if PACK_ANIMALS.has(species):
		var data: Dictionary = PACK_ANIMALS[species]
		var sheet := load(PACK_DIR + str(data["sheet"])) as Texture2D
		if sheet != null:
			var cell: Vector2i = data["cell"]
			var anchor: Vector2 = data["anchor"]
			for row in PACK_ROWS.size():
				var anim_name := str(PACK_ROWS[row])
				frames.add_animation(anim_name)
				var fps := 8.0 if anim_name.begins_with("walk") else 4.0
				frames.set_animation_speed(anim_name, fps)
				frames.set_animation_loop(anim_name, true)
				for i in 4:
					var frame := AtlasTexture.new()
					frame.atlas = sheet
					frame.region = Rect2(i * cell.x, row * cell.y, cell.x, cell.y)
					frames.add_frame(anim_name, frame)
				_anim_anchors[anim_name] = anchor
			loaded = true
			_add_legacy_animation(frames, "sleep_left")
			_add_legacy_animation(frames, "sleep_right")
	else:
		for anim_name in ANIMATIONS:
			if _add_legacy_animation(frames, anim_name):
				loaded = true
	if not loaded:
		return
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.position = Vector2(0, 6)
	add_child(_sprite)
	_sprite.play("idle_right")
	_apply_anim_offset("idle_right")
	var count := _sprite.sprite_frames.get_frame_count("idle_right")
	_sprite.frame = randi_range(0, count - 1)


func _add_legacy_animation(frames: SpriteFrames, anim_name: String) -> bool:
	var path := ANIM_DIR + "%s_%s.png" % [species, anim_name]
	if not ResourceLoader.exists(path):
		return false
	var sheet := load(path) as Texture2D
	if sheet == null:
		return false
	frames.add_animation(anim_name)
	var fps := 4.0
	if anim_name.begins_with("walk"):
		fps = 8.0
	elif anim_name.begins_with("sleep"):
		fps = 3.0
	elif anim_name.begins_with("eat"):
		fps = 5.0
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, true)
	for i in FRAME_COUNT:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(i * FRAME_WIDTH, 0, FRAME_WIDTH, FRAME_HEIGHT)
		frames.add_frame(anim_name, frame)
	_anim_anchors[anim_name] = Vector2(16, 30)
	return true


func _apply_anim_offset(anim_name: String) -> void:
	if _sprite == null or not _sprite.sprite_frames.has_animation(anim_name):
		return
	var frame := _sprite.sprite_frames.get_frame_texture(anim_name, 0) as AtlasTexture
	if frame == null:
		return
	var anchor: Vector2 = _anim_anchors.get(anim_name, Vector2(16, 30))
	var half := frame.region.size * 0.5
	_sprite.offset = Vector2(half.x - anchor.x, 6.0 + half.y - anchor.y)


func _physics_process(delta: float) -> void:
	state_timer -= delta
	match state:
		State.TO_BARN:
			_do_barn_move(false)
		State.EXIT_BARN:
			_do_barn_move(true)
		State.IN_BARN:
			_target_vel = Vector2.ZERO
		State.SLEEP:
			_target_vel = Vector2.ZERO
			if _is_daytime():
				set_random_state()
		State.FOLLOW:
			_do_follow()
		State.WANDER:
			# Hướng đi cong nhẹ và giảm tốc trước khi dừng.
			_wander_dir = _wander_dir.rotated(sin(_anim_time * 0.9 + _step_phase) * delta * 0.5)
			var ease_out := clampf(state_timer / 0.8, 0.2, 1.0)
			var stroll_speed := float(_config["speed"]) * lerpf(0.62, 1.0, ease_out)
			_target_vel = _wander_dir * stroll_speed
			if state_timer <= 0.0:
				set_random_state()
			# Không đi quá xa chỗ ở
			if global_position.distance_to(_wander_home) > 140.0:
				_wander_dir = (_wander_home - global_position).normalized()
		State.EAT:
			_target_vel = Vector2.ZERO
			if state_timer <= 0.0:
				set_random_state()
		State.IDLE:
			_target_vel = Vector2.ZERO
			if state_timer <= 0.0:
				set_random_state()
	# Đàn vật giữ khoảng cách nhỏ để không dồn thành một cụm khi cùng đi.
	if state != State.SLEEP and state != State.IDLE:
		_target_vel += _separation_velocity()
	# Tăng tốc / giảm tốc mượt, không bật đi hay khựng lại tức thì
	var accel: float = float(_config["speed"]) * (2.2 if _target_vel.length() > 0.1 else 4.0)
	velocity = velocity.move_toward(_target_vel, accel * delta)
	move_and_slide()
	if state != State.TO_BARN and state != State.EXIT_BARN:
		global_position.x = clampf(global_position.x, FARM_BOUNDS.position.x, FARM_BOUNDS.end.x)
		global_position.y = clampf(global_position.y, FARM_BOUNDS.position.y, FARM_BOUNDS.end.y)
	# Đụng vật cản khi đi dạo: dừng một nhịp rồi quay hướng khác
	if state == State.WANDER and get_slide_collision_count() > 0:
		var n := get_last_slide_collision().get_normal()
		_wander_dir = _wander_dir.bounce(n).rotated(randf_range(-0.6, 0.6)).normalized()
	_update_animation(delta)
	queue_redraw()


## Chọn hoạt ảnh theo hướng nhìn và tốc độ, cộng thêm chuyển động thủ tục:
## nhún theo nhịp bước, nghiêng thân, co giãn khi chạm đất, thở khi đứng,
## cúi đầu khi ăn, nằm xuống khi ngủ.
func _update_animation(delta: float) -> void:
	if _sprite == null:
		return
	_anim_time += delta
	var was_left := _facing_left
	if absf(velocity.x) > 0.5:
		_facing_left = velocity.x < 0.0
	if was_left != _facing_left:
		_turn_squash = 1.0
	var dir := -1.0 if _facing_left else 1.0
	var speed_ratio := clampf(velocity.length() / float(_config["speed"]), 0.0, 1.6)
	var acceleration_ratio := clampf((velocity.length() - _last_speed) / maxf(float(_config["speed"]) * delta, 0.01), -1.0, 1.0)
	_last_speed = velocity.length()
	var moving := velocity.length() > 1.0 and state != State.SLEEP and state != State.IN_BARN
	var side := "left" if _facing_left else "right"
	var desired_anim := "idle_" + side
	if moving:
		desired_anim = "walk_" + side
		if PACK_ANIMALS.has(species) and absf(velocity.y) > absf(velocity.x) * 0.65:
			var vertical := "walk_down" if velocity.y > 0.0 else "walk_up"
			if _sprite.sprite_frames.has_animation(vertical):
				desired_anim = vertical
	elif state == State.SLEEP:
		desired_anim = "sleep_" + side
	elif state == State.EAT:
		desired_anim = "eat_" + side
	var has_state_anim := _sprite.sprite_frames.has_animation(desired_anim)
	var anim_name := desired_anim if has_state_anim else "idle_" + side
	if not _sprite.sprite_frames.has_animation(anim_name):
		return
	if _sprite.animation != anim_name:
		var keep := _sprite.frame
		_sprite.animation = anim_name
		_apply_anim_offset(anim_name)
		_sprite.frame = keep % _sprite.sprite_frames.get_frame_count(anim_name)
		_sprite.play()
	_sprite.speed_scale = maxf(speed_ratio, 0.5) if anim_name.begins_with("walk") else 1.0
	if not _sprite.is_playing():
		_sprite.play()

	# ---- chuyển động thủ tục: tính giá trị đích rồi làm mượt ----
	var t_lift := 0.0
	var t_tilt := 0.0
	var t_scale := Vector2.ONE
	if state == State.SLEEP:
		if has_state_anim:
			var breath := sin(_anim_time * 1.3) * 0.008
			t_scale = Vector2(1.0 + breath * 0.5, 1.0 + breath)
		else:
			# Loài chưa có khung ngủ dùng tư thế nằm tạm.
			var breath := sin(_anim_time * 1.3) * 0.015
			t_scale = Vector2(1.08 + breath, 0.86 - breath)
	elif moving:
		# Nhịp bước tăng dần theo tốc độ, tránh cảm giác chân chạy nhanh
		# trong khi thân vẫn đang đứng yên.
		_stride_blend = move_toward(_stride_blend, speed_ratio, delta * 4.0)
		_step_phase += delta * TAU * float(_gait["hz"]) * clampf(_stride_blend, 0.35, 1.5)
		var s1 := sin(_step_phase)
		var hop := pow(absf(s1), 0.82)
		_hop = hop
		t_lift = hop * float(_gait["hop"]) * clampf(speed_ratio, 0.6, 1.3)
		t_tilt = s1 * float(_gait["tilt"]) * dir
		# Chạm đất thì dẹt xuống một chút, bật lên thì vươn dài
		var sq := (0.5 - hop) * float(_gait["squash"])
		t_scale = Vector2(1.0 - sq * 0.6, 1.0 + sq)
		# Hơi chúi người về phía trước khi đang tăng tốc / chạy
		t_tilt += dir * (0.025 + 0.035 * clampf(speed_ratio, 0.0, 1.5))
		# Thân lắc nhẹ theo lực tăng tốc và hướng rẽ.
		t_tilt += acceleration_ratio * 0.035 * dir
	else:
		_hop = 0.0
		_stride_blend = move_toward(_stride_blend, 0.0, delta * 5.0)
		var breath := sin(_anim_time * 2.1 + _step_phase) * 0.022
		t_scale = Vector2(1.0 - breath * 0.5, 1.0 + breath)
		if state == State.EAT:
			if has_state_anim:
				t_scale.y += sin(_anim_time * 5.0) * 0.008
			else:
				var peck := float(_gait["peck"])
				if species == "chicken":
					# Gà mổ thóc: gục xuống nhanh rồi ngẩng lên
					var p := maxf(0.0, sin(_anim_time * 11.0))
					t_tilt = dir * peck * p
					t_lift = -p * 0.8
				else:
					# Gia súc cúi đầu gặm cỏ, nhai nhịp nhàng
					t_tilt = dir * peck * (0.8 + 0.2 * sin(_anim_time * 5.0))
					t_scale.y += sin(_anim_time * 5.0) * 0.012
		elif state == State.IDLE:
			# Thỉnh thoảng nghiêng đầu nhìn quanh
			t_tilt = dir * sin(_anim_time * 0.8 + _step_phase) * 0.03
	# Vừa quay đầu: nảy nhẹ tạo cảm giác xoay người
	if _turn_squash > 0.0:
		_turn_squash = maxf(_turn_squash - delta * 5.0, 0.0)
		t_scale.x *= 1.0 - 0.14 * _turn_squash
		t_scale.y *= 1.0 + 0.06 * _turn_squash

	var k := 1.0 - exp(-delta * 16.0)
	_cur_lift = lerpf(_cur_lift, t_lift, k)
	_cur_tilt = lerpf(_cur_tilt, t_tilt, k)
	_cur_scale = _cur_scale.lerp(t_scale, k)
	_sprite.position = Vector2(0, 6.0 - _cur_lift)
	_sprite.rotation = _cur_tilt
	_sprite.scale = _cur_scale


func _is_daytime() -> bool:
	var world := get_parent()
	if world == null or not "day_cycle" in world:
		return true
	var tod: float = world.day_cycle.time_of_day
	return tod >= MORNING and tod < NIGHT_START


func _do_follow() -> void:
	var nearest: Node2D = null
	var nearest_dist := 220.0
	for player in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(player):
			continue
		var d := global_position.distance_to(player.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = player
	if nearest == null:
		set_random_state()
		return
	if nearest_dist > FOLLOW_DISTANCE:
		# Chạy nhanh hơn khi người chơi ở xa, chậm lại khi đã gần
		var boost := clampf(nearest_dist / 90.0, 1.0, 1.6)
		_target_vel = (nearest.global_position - global_position).normalized() * _config["speed"] * boost
	else:
		_target_vel = Vector2.ZERO
		if state_timer <= 0.0:
			set_random_state()


func _do_barn_move(exiting: bool) -> void:
	if not is_instance_valid(_target_barn):
		_target_barn = null
		state = State.IDLE
		visible = true
		modulate.a = 1.0
		collision_mask = 1
		return
	var target: Vector2
	if exiting:
		target = _target_barn.inside_point if _barn_stage == 0 else _target_barn.exit_point
	else:
		target = _target_barn.enter_point if _barn_stage == 0 else _target_barn.inside_point
	var offset := target - global_position
	if offset.length() > 3.0:
		_target_vel = offset.normalized() * float(_config["speed"])
		if not exiting:
			modulate.a = clampf(offset.length() / 24.0, 0.18, 1.0)
		return
	_target_vel = Vector2.ZERO
	if _barn_stage == 0:
		_barn_stage = 1
		return
	if exiting:
		_target_barn = null
		state = State.IDLE
		state_timer = 2.0
		visible = true
		modulate.a = 1.0
		collision_mask = 1
		_wander_home = global_position
	else:
		state = State.IN_BARN
		visible = false
		velocity = Vector2.ZERO
		modulate.a = 1.0
		if is_instance_valid(_target_barn):
			_target_barn.close_door()


func enter_barn(barn: Node2D) -> void:
	if not is_instance_valid(barn):
		return
	_target_barn = barn
	_barn_stage = 0
	state = State.TO_BARN
	state_timer = 999.0
	visible = true
	modulate.a = 1.0
	collision_mask = 0


func exit_barn(barn: Node2D) -> void:
	if not is_instance_valid(barn):
		return
	_target_barn = barn
	_barn_stage = 0
	global_position = barn.inside_point
	state = State.EXIT_BARN
	state_timer = 999.0
	visible = true
	modulate.a = 1.0
	collision_mask = 0
	barn.open_door()


func _separation_velocity() -> Vector2:
	var result := Vector2.ZERO
	for other in get_tree().get_nodes_in_group("farm_animals"):
		if other == self or not is_instance_valid(other):
			continue
		var offset: Vector2 = global_position - other.global_position
		var distance := offset.length()
		if distance > 0.0 and distance < SEPARATION_RADIUS:
			result += offset.normalized() * (1.0 - distance / SEPARATION_RADIUS) * SEPARATION_FORCE
	return result


func set_random_state() -> void:
	# Đủ thân thiết thì chó/mèo hay ở cạnh người chơi hơn
	if _config["follows"] and randf() < 0.6:
		state = State.FOLLOW
		state_timer = 4.0
		return
	if not _is_daytime():
		state = State.SLEEP
		return
	var roll := randf()
	if roll < 0.45:
		state = State.IDLE
		state_timer = randf_range(1.0, 3.0)
	elif roll < 0.85:
		state = State.WANDER
		state_timer = randf_range(1.5, 3.5)
		var dir := Vector2.from_angle(randf() * TAU)
		_wander_dir = dir
	else:
		state = State.EAT
		state_timer = randf_range(1.0, 2.0)


func _on_day_advanced(_day: int) -> void:
	if fed_today:
		fed_today = false
		if _config["product"] != "" and not has_product:
			produce_counter += 1
			if produce_counter >= int(_config["product_days"]):
				has_product = true
				produce_counter = 0
				EmoteBubble.spawn(get_parent(), global_position + Vector2(0, -30), _config["product_label"] + "!", Color(1, 0.95, 0.6))


## Tương tác của người chơi: ưu tiên thu sản phẩm > cho ăn > vuốt ve.
## Trả về kết quả để người gọi hiện thông báo/âm thanh.
func interact() -> String:
	if state == State.SLEEP:
		EmoteBubble.spawn(get_parent(), global_position + Vector2(0, -30), "Zzz", Color(0.8, 0.85, 1))
		return "sleeping"
	if has_product:
		has_product = false
		return "collected"
	if not fed_today:
		fed_today = true
		affection = mini(affection + 10, 100)
		state = State.EAT
		state_timer = 1.5
		return "fed"
	affection = mini(affection + 5, 100)
	# Thân thiết cao: bộc lộ đáng yêu hơn
	if affection >= 50:
		EmoteBubble.spawn(get_parent(), global_position + Vector2(0, -30), "♥", Color(1, 0.55, 0.7))
		else_follow_a_bit()
	return "pet"


func else_follow_a_bit() -> void:
	if _config["follows"]:
		state = State.FOLLOW
		state_timer = 5.0


## Thông tin sản phẩm (id kho + tên hiển thị) cho người gọi.
func product_info() -> Dictionary:
	return {"id": _config["product"], "label": _config["product_label"]}


func save_state() -> Dictionary:
	return {
		"species": species,
		"pos": [global_position.x, global_position.y],
		"affection": affection,
		"fed": fed_today,
		"counter": produce_counter,
		"has_product": has_product,
		"barn": _target_barn.barn_id if is_instance_valid(_target_barn) else "",
		"state": state,
		"visible": visible,
	}


func load_state(data: Dictionary) -> void:
	affection = int(data.get("affection", 0))
	fed_today = bool(data.get("fed", false))
	produce_counter = int(data.get("counter", 0))
	has_product = bool(data.get("has_product", false))
	var pos: Array = data.get("pos", [])
	if pos.size() == 2:
		global_position = Vector2(float(pos[0]), float(pos[1]))
		_wander_home = global_position
	var saved_state := int(data.get("state", State.IDLE))
	var barn_id := str(data.get("barn", ""))
	if not barn_id.is_empty():
		for barn in get_tree().get_nodes_in_group("farm_barns"):
			if barn.barn_id == barn_id:
				_target_barn = barn
				break
	if is_instance_valid(_target_barn) and saved_state in [State.TO_BARN, State.IN_BARN, State.EXIT_BARN]:
		state = saved_state
		_barn_stage = 0
		collision_mask = 0
		visible = bool(data.get("visible", saved_state != State.IN_BARN))
		if saved_state == State.IN_BARN:
			global_position = _target_barn.inside_point
			visible = false
			_target_barn.close_door()
		else:
			_target_barn.open_door()
	else:
		_target_barn = null
		collision_mask = 1


func _draw() -> void:
	# Bóng elip co lại khi con vật nhún lên, giãn ra khi chạm đất
	var base_r: float = float(_gait.get("shadow", 8.0))
	var lift_k := clampf(_cur_lift / 3.0, 0.0, 1.0)
	var r := base_r * (1.0 - 0.18 * lift_k)
	var squash_x := _cur_scale.x if state == State.SLEEP else 1.0
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(squash_x, 0.5))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.18 - 0.05 * lift_k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font := ThemeDB.fallback_font
	if state == State.SLEEP:
		# Chữ Z bồng bềnh bay lên
		var f := fposmod(_anim_time * 0.6, 1.0)
		var a := (1.0 - f) * 0.9
		draw_string(font, Vector2(-4 + f * 6.0, -24 - f * 8.0), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.75, 0.8, 1, a))
	elif has_product:
		var bob := sin(_anim_time * 3.0) * 1.5
		draw_circle(Vector2(0, -31 + bob), 5.0, Color(1, 0.95, 0.6))
		draw_string(font, Vector2(-2.5, -28 + bob), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.4, 0.3, 0.1))
