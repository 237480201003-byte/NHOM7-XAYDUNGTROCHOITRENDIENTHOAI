extends Node2D

## Lớp trang trí bằng bộ pixel art mới: hàng cây anh đào thay cho cây cũ
## (source 23 đã ẩn), chuồng gà + nhà kính, ánh đèn đêm của nhà/chuồng,
## khói bếp, cỏ hoa hàng rào và hiệu ứng lấp lánh khi thu hoạch.

const WindFX := preload("res://world/wind_fx.gd")
const CHERRY_STATIC := preload("res://farm_pixel/plants/tree_cherry.png")
const HOUSE_TEX := preload("res://farm_pixel/buildings/house.png")
const COOP_TEX := preload("res://farm_pixel/buildings/chicken_coop.png")
const COOP_GLOW_TEX := preload("res://farm_pixel/buildings/chicken_coop_glow.png")
const GREENHOUSE_TEX := preload("res://farm_pixel/buildings/greenhouse.png")
const GREENHOUSE_GLOW_TEX := preload("res://farm_pixel/buildings/greenhouse_glow.png")
const HOUSE_GLOW_TEX := preload("res://farm_pixel/buildings/house_glow.png")
const BARN_GLOW_TEX := preload("res://farm_pixel/buildings/barn_glow.png")
const SMOKE_TEX := preload("res://farm_pixel/effects/fx_smoke.png")
const SPARKLE_TEX := preload("res://farm_pixel/effects/fx_sparkle.png")
const GRASS_TEX := preload("res://farm_pixel/plants/grass_tuft.png")
const FLOWERS_TEX := preload("res://farm_pixel/plants/flowers.png")
const FENCE_TEX := preload("res://farm_pixel/plants/fence.png")

## Gốc thân của 16 cặp ô cây cũ (source 23) trên bản đồ thật.
const TREE_BASES := [
	Vector2(64, 136), Vector2(80, 184), Vector2(80, 392), Vector2(80, 648),
	Vector2(96, 232), Vector2(96, 344), Vector2(112, 120), Vector2(160, 536),
	Vector2(368, 88), Vector2(352, 344), Vector2(432, 488), Vector2(464, 72),
	Vector2(560, 88), Vector2(560, 376), Vector2(864, 504), Vector2(912, 344),
]
const COOP_POS := Vector2(690, 300)
const GREENHOUSE_POS := Vector2(368, 260)
## Tâm frame 0 lớp glow nhà (nhà lớn gấp đôi, gốc tại (472,380)) và chuồng.
const HOUSE_GLOW_POS := Vector2(472, 308)
const BARN_GLOW_POS := Vector2(728, 156)
const CHIMNEY_POS := Vector2(506, 246)
## Thân nhà lớn chiếm chỗ đi lại, chừa cửa chính giữa.
const HOUSE_BODY_RECT := Rect2(408, 244, 128, 120)
const GRASS_SPOTS := [
	Vector2(240, 120), Vector2(620, 110), Vector2(140, 470), Vector2(880, 470),
	Vector2(320, 560), Vector2(760, 560), Vector2(60, 220), Vector2(900, 220),
]
const FLOWER_SPOTS := [
	Vector2(200, 160), Vector2(700, 140), Vector2(120, 520),
	Vector2(840, 540), Vector2(420, 600),
]
## Hai thanh rào quây đàn gà quanh chuồng mới.
const FENCE_SPOTS := [Vector2(658, 318), Vector2(722, 318)]

var world: Node2D
var glow_nodes: Array = []
var _frames_cache: Dictionary = {}
var _glow_mat: CanvasItemMaterial
var _glow_level := 0.0
var _time := 0.0
var _smoke_timer := 0.0
var _smoke_tex: AtlasTexture


func _ready() -> void:
	world = get_parent()
	y_sort_enabled = true
	z_index = 1
	_glow_mat = CanvasItemMaterial.new()
	_glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for base in TREE_BASES:
		# Cả cây là một sprite; shader giữ gốc đứng yên, tán lay theo gió.
		var tree := Sprite2D.new()
		tree.texture = CHERRY_STATIC
		tree.position = base
		tree.offset = Vector2(0, -29)
		add_child(tree)
		WindFX.apply(tree, 3.0, 56.0, 3.0, 1.25, -1.0, 1.7)
	_add_building(COOP_TEX, COOP_GLOW_TEX, 48, 56, COOP_POS, Vector2(0, -26))
	_add_building(GREENHOUSE_TEX, GREENHOUSE_GLOW_TEX, 64, 64, GREENHOUSE_POS, Vector2(0, -30))
	_add_big_house()
	_add_static_glow(HOUSE_GLOW_TEX, Rect2(0, 0, 72, 72), HOUSE_GLOW_POS, 2.0)
	_add_static_glow(BARN_GLOW_TEX, Rect2(0, 0, 80, 72), BARN_GLOW_POS, 1.0)
	# Khói bếp: các cụm khói sinh ra liên tục ở ống khói (xem _spawn_smoke)
	_smoke_tex = AtlasTexture.new()
	_smoke_tex.atlas = SMOKE_TEX
	_smoke_tex.region = Rect2(24, 0, 24, 24)
	for spot in GRASS_SPOTS:
		WindFX.apply(_add_still(GRASS_TEX, spot, Vector2(0, -29)), 3.0, 36.0, 3.0, 1.9, -1.0, 1.2)
	for spot in FLOWER_SPOTS:
		var flower := _add_still(FLOWERS_TEX, spot, Vector2(0, -30))
		flower.scale = Vector2(0.5, 0.5)
		WindFX.apply(flower, 3.0, 40.0, 2.0, 1.7, -1.0, 1.4)
	for spot in FENCE_SPOTS:
		_add_still(FENCE_TEX, spot, Vector2(0, -30))


func _process(delta: float) -> void:
	_time += delta
	if world == null or world.day_cycle == null:
		return
	var hour: float = world.day_cycle.time_of_day * 24.0
	var lit := hour >= 17.0 or hour < 6.0
	# Đèn sáng dần lúc chiều tối, tắt dần lúc sáng — không bật tắt đột ngột
	_glow_level = move_toward(_glow_level, 1.0 if lit else 0.0, delta * 0.6)
	for node in glow_nodes:
		if not is_instance_valid(node):
			continue
		node.visible = _glow_level > 0.01
		# Ánh đèn dầu chập chờn, mỗi công trình một nhịp riêng
		var ph: float = node.get_meta("ph", 0.0)
		var flick := 0.9 + 0.06 * sin(_time * 7.0 + ph) + 0.04 * sin(_time * 13.3 + ph * 2.3)
		node.modulate.a = _glow_level * flick
	# Khói bếp: ban ngày và buổi tối đều nhóm lửa, đậm hơn khi trời lạnh (sáng sớm / tối)
	_smoke_timer -= delta
	if _smoke_timer <= 0.0:
		_smoke_timer = randf_range(0.55, 0.9)
		_spawn_smoke()


## Một cụm khói bay lên từ ống khói: nở to, trôi theo gió rồi tan dần.
func _spawn_smoke() -> void:
	var puff := Sprite2D.new()
	puff.texture = _smoke_tex
	puff.position = CHIMNEY_POS
	puff.scale = Vector2(0.35, 0.35)
	puff.modulate = Color(1, 1, 1, 0.0)
	puff.z_index = 2
	add_child(puff)
	var drift := 10.0 + 8.0 * sin(_time * 0.5) + randf_range(-3.0, 3.0)
	var rise := randf_range(34.0, 46.0)
	var life := randf_range(2.6, 3.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(puff, "position:y", CHIMNEY_POS.y - rise, life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(puff, "position:x", CHIMNEY_POS.x + drift, life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(puff, "scale", Vector2(1.0, 1.0), life)
	tw.tween_property(puff, "rotation", randf_range(-0.5, 0.5), life)
	var fade := create_tween()
	fade.tween_property(puff, "modulate:a", 0.8, life * 0.2)
	fade.tween_property(puff, "modulate:a", 0.0, life * 0.8)
	fade.tween_callback(puff.queue_free)


## Hiệu ứng lấp lánh one-shot, gọi khi thu hoạch nông sản.
func sparkle(pos: Vector2) -> void:
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = _frames(SPARKLE_TEX, 24, 24, 12.0, false)
	fx.animation = &"sway"
	fx.position = pos
	fx.z_index = 2
	add_child(fx)
	fx.play()
	fx.animation_finished.connect(fx.queue_free)


func _frames(tex: Texture2D, fw: int, fh: int, fps: float, loop: bool = true) -> SpriteFrames:
	var key := "%s_%d_%d_%s" % [tex.resource_path, fw, fh, loop]
	if _frames_cache.has(key):
		return _frames_cache[key]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("sway")
	sf.set_animation_speed("sway", fps)
	sf.set_animation_loop("sway", loop)
	for i in range(int(tex.get_width()) / fw):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, fh)
		sf.add_frame("sway", at)
	_frames_cache[key] = sf
	return sf


## Công trình dùng khung 0 đứng yên (các khung gốc dịch cả ngôi nhà ±1px nên trông bị rung).
func _add_building(tex: Texture2D, glow_tex: Texture2D, fw: int, fh: int, pos: Vector2, offset: Vector2) -> void:
	var b := Sprite2D.new()
	b.texture = tex
	b.region_enabled = true
	b.region_rect = Rect2(0, 0, fw, fh)
	b.position = pos
	b.offset = offset
	add_child(b)
	var g := Sprite2D.new()
	g.texture = glow_tex
	g.region_enabled = true
	g.region_rect = Rect2(0, 0, fw, fh)
	g.offset = offset
	g.material = _glow_mat
	g.z_index = 1
	g.visible = false
	g.set_meta("ph", randf() * TAU)
	b.add_child(g)
	glow_nodes.append(g)


func _add_static_glow(tex: Texture2D, region: Rect2, pos: Vector2, scale: float = 1.0) -> void:
	var g := Sprite2D.new()
	g.texture = tex
	g.region_enabled = true
	g.region_rect = region
	g.position = pos
	g.scale = Vector2(scale, scale)
	g.material = _glow_mat
	g.z_index = 1
	g.visible = false
	g.set_meta("ph", randf() * TAU)
	add_child(g)
	glow_nodes.append(g)


## Ngôi nhà lớn gấp đôi art gốc (144x144), gốc thân tại (472,380).
func _add_big_house() -> void:
	# Khung 0, bỏ 7 dòng pixel trên cùng (cụm khói vẽ sẵn) vì khói giờ sinh bằng code.
	# Gốc nhà đặt đúng (472, 380): chân nhà trùng cửa, vùng va chạm và lớp đèn.
	var house := Sprite2D.new()
	house.texture = HOUSE_TEX
	house.region_enabled = true
	house.region_rect = Rect2(0, 7, 72, 65)
	house.centered = false
	house.offset = Vector2(-36, -65)
	house.position = Vector2(472, 380)
	house.scale = Vector2(2, 2)
	add_child(house)
	var body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.extents = HOUSE_BODY_RECT.size * 0.5
	col.shape = shape
	col.position = HOUSE_BODY_RECT.get_center()
	body.add_child(col)
	add_child(body)


func _add_still(tex: Texture2D, pos: Vector2, offset: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	s.offset = offset
	add_child(s)
	return s
