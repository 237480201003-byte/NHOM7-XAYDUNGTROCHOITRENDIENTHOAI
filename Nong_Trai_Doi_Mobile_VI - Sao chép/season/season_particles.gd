extends Node2D
## Hiệu ứng thời tiết/mùa vẽ trên màn hình.
## - Mưa nhiều tầng (xa/gần), gợn nước khi hạt mưa chạm đất, bão có sấm chớp.
## - Tuyết 3 tầng độ sâu, bông lớn lấp lánh; sương giá có tinh thể băng ở góc.
## - Gió biến thiên theo từng đợt, thổi nghiêng mưa, cuốn lá, cánh hoa, bụi.
## - Sương mù trôi, bóng mây lướt qua đồng, ánh nóng hạn hán rung rinh.
## - Bướm ban ngày (xuân/hạ), đom đóm ban đêm, lá thu, cánh hoa xuân.

const LEAF_COLORS := [
	Color(0.92, 0.45, 0.10),
	Color(0.78, 0.22, 0.10),
	Color(0.96, 0.76, 0.20),
	Color(0.58, 0.32, 0.12),
]
const BUTTERFLY_COLORS := [
	Color(1.0, 0.72, 0.84), Color(1.0, 0.9, 0.4), Color(0.72, 0.86, 1.0),
	Color(1.0, 1.0, 1.0), Color(1.0, 0.62, 0.3),
]
## Sức gió nền (px/s) theo từng lớp phủ.
const WIND_BASE := {
	"rain": 55.0, "storm": 95.0, "winter": 18.0, "frost": 6.0,
	"heat": 28.0, "fall": 26.0, "spring": 14.0, "summer": 8.0, "none": 8.0,
}

var profile: Dictionary = {}
var overlay: String = "none"
var items: Array = []
var ripples: Array = []
var fade: float = 1.0
var time: float = 0.0
var area: Vector2 = Vector2(640, 360)
var world_ref = null

var wind: float = 0.0
var storm := false
var flash := 0.0
var bolt: PackedVector2Array = PackedVector2Array()
var bolt_alpha := 0.0
var next_bolt := 8.0
var second_flash := -1.0
var frost_lines: PackedVector2Array = PackedVector2Array()


func set_profile(new_profile: Dictionary, new_overlay: String) -> void:
	profile = new_profile
	overlay = new_overlay
	fade = 0.0
	area = _area()
	storm = overlay == "rain" and bool(profile.get("storm", false))
	next_bolt = randf_range(4.0, 10.0)
	flash = 0.0
	bolt_alpha = 0.0
	ripples.clear()
	items.clear()
	for kind in profile.keys():
		if kind == "storm":
			continue
		for i in int(profile[kind]):
			items.append(_make_item(String(kind), true))
	_build_frost_lines()
	queue_redraw()


func _area() -> Vector2:
	var r: Vector2 = get_viewport_rect().size
	if r.x <= 0.0 or r.y <= 0.0:
		return Vector2(640, 360)
	return r


## 1.0 ban ngày, 0.0 ban đêm (mượt ở hai đầu).
func _daylight() -> float:
	if world_ref == null or world_ref.get("day_cycle") == null:
		return 1.0
	var hour: float = world_ref.day_cycle.time_of_day * 24.0
	if hour < 5.0 or hour >= 21.0:
		return 0.0
	if hour < 8.0:
		return (hour - 5.0) / 3.0
	if hour < 18.0:
		return 1.0
	return (21.0 - hour) / 3.0


func _ground_y(depth: float) -> float:
	return lerpf(area.y * 0.42, area.y * 0.98, clampf(depth * 0.7 + randf() * 0.3, 0.0, 1.0))


func _make_item(kind: String, scatter: bool) -> Dictionary:
	var pos := Vector2(randf() * (area.x + 200.0) - 40.0, -12.0)
	var vel := Vector2.ZERO
	var item_size: float = 1.0 + randf()
	var spin: float = randf_range(-3.0, 3.0)
	var depth: float = randf()
	var ground: float = area.y
	var w := 0.0
	var h := 0.0
	match kind:
		"rain":
			ground = _ground_y(depth)
			vel = Vector2(0.0, 250.0 + depth * 280.0)
			if scatter:
				pos.y = randf() * ground
		"snow":
			vel = Vector2(0.0, 16.0 + depth * 46.0)
			item_size = 0.7 + depth * 1.9
			if scatter:
				pos.y = randf() * area.y
		"leaves":
			vel = Vector2(randf_range(10.0, 30.0), 30.0 + randf() * 30.0)
			item_size = 0.9 + randf() * 0.7
			if scatter:
				pos.y = randf() * area.y
		"petals":
			vel = Vector2(randf_range(6.0, 18.0), 20.0 + randf() * 20.0)
			item_size = 0.8 + randf() * 0.6
			if scatter:
				pos.y = randf() * area.y
		"motes":
			pos.y = randf() * area.y
			vel = Vector2(randf_range(-8.0, 8.0), randf_range(-10.0, 4.0))
		"frost":
			pos.y = randf() * area.y
			vel = Vector2(randf_range(-3.0, 3.0), randf_range(-2.0, 6.0))
		"dust":
			pos = Vector2(-10.0, randf() * area.y)
			vel = Vector2(60.0 + randf() * 70.0, randf_range(-8.0, 8.0))
			if scatter:
				pos.x = randf() * area.x
		"butterfly":
			pos = Vector2(randf() * area.x, area.y * (0.25 + randf() * 0.65))
			vel = Vector2(randf_range(14.0, 24.0), 0.0)
		"fog":
			w = randf_range(240.0, 420.0)
			h = randf_range(50.0, 90.0)
			pos = Vector2(randf() * (area.x + w) - w * 0.5, area.y * (0.35 + randf() * 0.6))
			vel = Vector2(randf_range(3.0, 8.0), 0.0)
		"clouds":
			w = randf_range(170.0, 320.0)
			h = w * randf_range(0.35, 0.55)
			pos = Vector2(randf() * (area.x + w) - w * 0.5, randf() * area.y)
			vel = Vector2(randf_range(6.0, 13.0), 0.0)
		"haze":
			pos = Vector2(0.0, area.y * (0.3 + randf() * 0.65))
			vel = Vector2(randf_range(-6.0, 6.0), 0.0)
	return {
		"kind": kind,
		"pos": pos,
		"vel": vel,
		"phase": randf() * TAU,
		"size": item_size,
		"tone": randf(),
		"rot": randf() * TAU,
		"spin": spin,
		"depth": depth,
		"ground": ground,
		"w": w,
		"h": h,
	}


func _build_frost_lines() -> void:
	frost_lines = PackedVector2Array()
	if overlay != "frost":
		return
	var corners := [Vector2(0, 0), Vector2(area.x, 0), Vector2(0, area.y), area]
	var base_ang := [PI * 0.25, PI * 0.75, -PI * 0.25, -PI * 0.75]
	for ci in 4:
		var c: Vector2 = corners[ci]
		for b in 7:
			var dir := Vector2.from_angle(float(base_ang[ci]) + (b - 3) * 0.2 + randf_range(-0.05, 0.05))
			var length := randf_range(40.0, 95.0)
			frost_lines.append(c)
			frost_lines.append(c + dir * length)
			for k in 3:
				var t := randf_range(0.3, 0.9)
				var sp := c + dir * length * t
				var sd := dir.rotated(-0.9 if k % 2 == 0 else 0.9)
				var sl := length * 0.3 * (1.0 - t) + 8.0
				frost_lines.append(sp)
				frost_lines.append(sp + sd * sl)


func _process(delta: float) -> void:
	time += delta
	fade = minf(fade + delta * 0.7, 1.0)
	area = _area()
	_update_wind()
	for item in items:
		_update_item(item, delta)
	_update_ripples(delta)
	_update_lightning(delta)
	queue_redraw()


## Gió thổi theo từng đợt: sức nền dao động chậm, thỉnh thoảng có cơn giật mạnh.
func _update_wind() -> void:
	var key := "storm" if storm else overlay
	var base: float = WIND_BASE.get(key, 8.0)
	var gust := maxf(0.0, sin(time * 0.21) * sin(time * 0.57 + 1.0))
	wind = base * (0.7 + 0.3 * sin(time * 0.35)) + gust * gust * base * 2.2


func _update_item(item: Dictionary, delta: float) -> void:
	var kind: String = item["kind"]
	item["phase"] = float(item["phase"]) + delta * 2.0
	item["rot"] = float(item["rot"]) + float(item["spin"]) * delta
	var p: Vector2 = item["pos"]
	var d: float = item["depth"]
	match kind:
		"rain":
			var v: Vector2 = item["vel"]
			p += Vector2(-wind * (0.35 + 0.45 * d), v.y) * delta
			if p.y >= float(item["ground"]):
				if ripples.size() < 70 and randf() < 0.7:
					ripples.append({"pos": Vector2(p.x, float(item["ground"])), "age": 0.0, "life": randf_range(0.4, 0.6), "r": 2.5 + d * 5.0})
				var fresh := _make_item("rain", false)
				p = fresh["pos"]
				item["ground"] = fresh["ground"]
				item["depth"] = fresh["depth"]
				item["vel"] = fresh["vel"]
		"snow":
			var v2: Vector2 = item["vel"]
			var sway := sin(float(item["phase"])) * (7.0 + d * 12.0)
			p += Vector2(wind * 0.45 * (0.4 + d) + sway, v2.y) * delta
			if p.y > area.y + 8.0 or p.x < -40.0 or p.x > area.x + 40.0:
				var f2 := _make_item("snow", false)
				p = f2["pos"]
				item["depth"] = f2["depth"]
				item["vel"] = f2["vel"]
				item["size"] = f2["size"]
		"leaves", "petals":
			var v3: Vector2 = item["vel"]
			var sway2 := sin(float(item["phase"])) * 16.0
			p += Vector2(v3.x + wind * 0.8 + sway2, v3.y) * delta
			if p.y > area.y + 12.0 or p.x < -50.0 or p.x > area.x + 50.0:
				p = _make_item(kind, false)["pos"]
		"motes", "frost":
			var v4: Vector2 = item["vel"]
			p += (v4 + Vector2(wind * 0.2, 0.0)) * delta
			p.x = fposmod(p.x, area.x)
			p.y = fposmod(p.y, area.y)
		"dust":
			var v5: Vector2 = item["vel"]
			p += Vector2(v5.x + wind * 1.2, v5.y + sin(float(item["phase"])) * 6.0) * delta
			if p.x > area.x + 20.0:
				p = _make_item("dust", false)["pos"]
		"butterfly":
			item["rot"] = float(item["rot"]) + sin(float(item["phase"]) * 0.45) * delta * 3.0
			var heading := Vector2.from_angle(float(item["rot"]))
			var spd: float = 16.0 + 8.0 * d
			p += (heading * spd + Vector2(wind * 0.25, sin(float(item["phase"]) * 2.0) * 10.0)) * delta
			p.x = fposmod(p.x, area.x)
			p.y = clampf(p.y, area.y * 0.15, area.y * 0.95)
		"fog", "clouds":
			var v6: Vector2 = item["vel"]
			var w: float = item["w"]
			p.x += (v6.x + wind * (0.10 if kind == "fog" else 0.07)) * delta
			if p.x - w * 0.5 > area.x:
				p.x = -w * 0.5
		"haze":
			p.x += float(Vector2(item["vel"]).x) * delta
	item["pos"] = p


func _update_ripples(delta: float) -> void:
	var i := ripples.size() - 1
	while i >= 0:
		ripples[i]["age"] = float(ripples[i]["age"]) + delta
		if float(ripples[i]["age"]) >= float(ripples[i]["life"]):
			ripples.remove_at(i)
		i -= 1


## Bão: thỉnh thoảng một tia sét + ánh chớp (nháy đôi cho tự nhiên).
func _update_lightning(delta: float) -> void:
	flash = maxf(flash - delta * 3.2, 0.0)
	bolt_alpha = maxf(bolt_alpha - delta * 3.0, 0.0)
	if second_flash >= 0.0:
		second_flash -= delta
		if second_flash < 0.0:
			flash = maxf(flash, 0.7)
			bolt_alpha = maxf(bolt_alpha, 0.8)
	if not storm:
		return
	next_bolt -= delta
	if next_bolt <= 0.0:
		next_bolt = randf_range(7.0, 18.0)
		flash = 1.0
		bolt_alpha = 1.0
		second_flash = randf_range(0.09, 0.18)
		_make_bolt()


func _make_bolt() -> void:
	bolt = PackedVector2Array()
	var x := randf_range(area.x * 0.15, area.x * 0.85)
	var y := 0.0
	var end_y := area.y * randf_range(0.45, 0.7)
	bolt.append(Vector2(x, y))
	while y < end_y:
		y += randf_range(10.0, 22.0)
		x += randf_range(-14.0, 14.0)
		bolt.append(Vector2(x, y))


func _draw() -> void:
	_draw_overlay()
	var day := _daylight()
	# Lớp nền: bóng mây, sương mù, ánh nóng
	for item in items:
		var kind: String = item["kind"]
		if kind == "clouds":
			_draw_cloud(item, day)
		elif kind == "fog":
			_draw_fog(item)
		elif kind == "haze":
			_draw_haze(item)
	# Hạt và sinh vật
	for item in items:
		var p: Vector2 = item["pos"]
		var s: float = item["size"]
		var d: float = item["depth"]
		match String(item["kind"]):
			"rain":
				var dir := Vector2(-wind * (0.35 + 0.45 * d), 250.0 + d * 280.0).normalized()
				var length := 5.0 + d * 10.0
				var col := Color(0.75, 0.86, 1.0, (0.3 + 0.55 * d) * fade)
				draw_line(p, p - dir * length, col, 1.0 + d * 0.8)
			"snow":
				_draw_flake(p, s, d)
			"leaves":
				_draw_leaf(item)
			"petals":
				_draw_petal(item)
			"motes":
				var pulse: float = 0.5 + 0.5 * sin(float(item["phase"]) * 1.3)
				var night_boost: float = 0.35 + 0.65 * (1.0 - day)
				draw_circle(p, 4.0, Color(1.0, 0.95, 0.55, 0.12 * pulse * fade * night_boost))
				draw_circle(p, 1.4, Color(1.0, 0.97, 0.7, (0.3 + 0.7 * pulse) * fade * night_boost))
			"frost":
				var tw: float = 0.5 + 0.5 * sin(float(item["phase"]) * 1.7)
				var c := Color(0.9, 0.97, 1.0, (0.25 + 0.75 * tw) * fade)
				draw_line(p + Vector2(-2.5, 0), p + Vector2(2.5, 0), c, 1.0)
				draw_line(p + Vector2(0, -2.5), p + Vector2(0, 2.5), c, 1.0)
			"dust":
				draw_rect(Rect2(p, Vector2(2.0, 1.0)), Color(0.82, 0.62, 0.35, 0.55 * fade))
			"butterfly":
				_draw_butterfly(item, day)
	_draw_ripples()
	_draw_lightning()


func _draw_flake(p: Vector2, s: float, d: float) -> void:
	var a := (0.55 + 0.45 * d) * fade
	draw_circle(p, 0.7 + s * 0.45, Color(1.0, 1.0, 1.0, a))
	if d > 0.75:
		# Bông lớn ở gần: thêm tia nhỏ cho lấp lánh
		var c := Color(0.9, 0.96, 1.0, 0.7 * fade)
		draw_line(p + Vector2(-2.6, 0), p + Vector2(2.6, 0), c, 1.0)
		draw_line(p + Vector2(0, -2.6), p + Vector2(0, 2.6), c, 1.0)


func _draw_ripples() -> void:
	for r in ripples:
		var t: float = float(r["age"]) / float(r["life"])
		var rad: float = float(r["r"]) * (0.3 + t)
		var col := Color(0.82, 0.9, 1.0, 0.55 * (1.0 - t) * fade)
		draw_set_transform(Vector2(r["pos"]), 0.0, Vector2(1.0, 0.38))
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 14, col, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_lightning() -> void:
	if flash > 0.01:
		draw_rect(Rect2(Vector2.ZERO, area), Color(0.88, 0.92, 1.0, 0.55 * flash * fade))
	if bolt_alpha > 0.01 and bolt.size() > 1:
		draw_polyline(bolt, Color(0.85, 0.9, 1.0, 0.35 * bolt_alpha), 5.0)
		draw_polyline(bolt, Color(1.0, 1.0, 1.0, bolt_alpha), 1.6)


## Đám sương mù: vài lớp elip mờ chồng nhau, trôi chậm theo gió.
func _draw_fog(item: Dictionary) -> void:
	var w: float = item["w"]
	var h: float = item["h"]
	var col := Color(0.84, 0.9, 0.96, 0.10)
	if overlay == "frost":
		col = Color(0.92, 0.97, 1.0, 0.10)
	elif overlay == "rain":
		col = Color(0.62, 0.68, 0.76, 0.10)
	var breathe := 0.85 + 0.15 * sin(time * 0.4 + float(item["phase"]))
	_blob(item["pos"], w, h, Color(col.r, col.g, col.b, col.a * breathe * fade))


## Bóng mây trượt trên mặt đất; trời mưa thì tối và dày hơn.
func _draw_cloud(item: Dictionary, day: float) -> void:
	var w: float = item["w"]
	var h: float = item["h"]
	var a := 0.07
	if overlay == "rain":
		a = 0.12
	elif overlay == "fall":
		a = 0.06
	var c: Vector2 = item["pos"]
	var col := Color(0.05, 0.08, 0.18, a * fade * (0.4 + 0.6 * day))
	_blob(c, w, h, col)
	_blob(c + Vector2(w * 0.22, -h * 0.12), w * 0.6, h * 0.8, col)
	_blob(c + Vector2(-w * 0.25, h * 0.08), w * 0.5, h * 0.7, col)


func _blob(center: Vector2, w: float, h: float, col: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, h / w))
	for i in 4:
		draw_circle(Vector2.ZERO, w * 0.5 * (1.0 - i * 0.2), Color(col.r, col.g, col.b, col.a * 0.4))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Hơi nóng bốc lên làm cảnh vật rung rinh: các dải sóng nhạt chạy ngang màn hình.
func _draw_haze(item: Dictionary) -> void:
	var p: Vector2 = item["pos"]
	var ph: float = item["phase"]
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= area.x + 12.0:
		pts.append(Vector2(x, p.y + sin(x * 0.035 + time * 1.6 + ph) * 2.6 + sin(x * 0.011 + time * 0.7) * 3.0))
		x += 12.0
	draw_polyline(pts, Color(1.0, 0.95, 0.8, 0.055 * fade), 5.0)
	draw_polyline(pts, Color(1.0, 1.0, 0.92, 0.04 * fade), 2.0)


func _draw_butterfly(item: Dictionary, day: float) -> void:
	if day < 0.05:
		return
	var p: Vector2 = item["pos"]
	var flap: float = absf(sin(float(item["phase"]) * 4.0))
	var wing := 1.0 + 3.2 * flap
	var base: Color = BUTTERFLY_COLORS[int(float(item["tone"]) * BUTTERFLY_COLORS.size()) % BUTTERFLY_COLORS.size()]
	var col := Color(base.r, base.g, base.b, 0.95 * fade * day)
	var dark := Color(0.2, 0.15, 0.15, 0.9 * fade * day)
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0.0, -1.0),
			p + Vector2(side * wing, -3.0),
			p + Vector2(side * wing * 0.9, 0.8),
		]), col)
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0.0, 0.5),
			p + Vector2(side * wing * 0.7, 1.0),
			p + Vector2(side * wing * 0.4, 3.0),
		]), col.darkened(0.12))
	draw_line(p + Vector2(0.0, -2.0), p + Vector2(0.0, 2.2), dark, 1.0)


func _draw_leaf(item: Dictionary) -> void:
	var p: Vector2 = item["pos"]
	var s: float = item["size"]
	var rot: float = item["rot"]
	var flutter: float = 0.35 + 0.65 * absf(cos(float(item["phase"])))
	var base: Color = LEAF_COLORS[int(float(item["tone"]) * LEAF_COLORS.size()) % LEAF_COLORS.size()]
	var col := Color(base.r, base.g, base.b, 0.95 * fade)
	var pts := PackedVector2Array([
		p + Vector2(-5.0, 0.0).rotated(rot) * s,
		p + Vector2(0.0, -3.0 * flutter).rotated(rot) * s,
		p + Vector2(5.0, 0.0).rotated(rot) * s,
		p + Vector2(0.0, 3.0 * flutter).rotated(rot) * s,
	])
	draw_colored_polygon(pts, col)
	draw_line(p + Vector2(-5.0, 0.0).rotated(rot) * s, p + Vector2(5.0, 0.0).rotated(rot) * s, col.darkened(0.3), 1.0)


func _draw_petal(item: Dictionary) -> void:
	var p: Vector2 = item["pos"]
	var s: float = item["size"]
	var rot: float = item["rot"]
	var flutter: float = 0.4 + 0.6 * absf(cos(float(item["phase"])))
	var tone: float = item["tone"]
	var col := Color(1.0, 0.72 + tone * 0.2, 0.84, 0.95 * fade)
	var pts := PackedVector2Array([
		p + Vector2(-3.0, 0.0).rotated(rot) * s,
		p + Vector2(0.0, -2.0 * flutter).rotated(rot) * s,
		p + Vector2(3.0, 0.0).rotated(rot) * s,
		p + Vector2(0.0, 2.0 * flutter).rotated(rot) * s,
	])
	draw_colored_polygon(pts, col)


func _draw_overlay() -> void:
	if overlay == "winter":
		_vignette(Color(0.85, 0.94, 1.0), 0.45)
	elif overlay == "frost":
		_vignette(Color(0.8, 0.93, 1.0), 0.6)
		draw_rect(Rect2(Vector2.ZERO, area), Color(0.85, 0.93, 1.0, 0.05 * fade))
		if frost_lines.size() > 0:
			draw_multiline(frost_lines, Color(0.92, 0.98, 1.0, 0.55 * fade), 1.0)
	elif overlay == "fall":
		_vignette(Color(0.95, 0.5, 0.15), 0.22)
	elif overlay == "rain":
		var dark := 0.12 if not storm else 0.24
		draw_rect(Rect2(Vector2.ZERO, area), Color(0.30, 0.36, 0.50, dark * fade))
		_vignette(Color(0.08, 0.12, 0.22), 0.3 if not storm else 0.45)
	elif overlay == "heat":
		draw_rect(Rect2(Vector2.ZERO, area), Color(1.0, 0.7, 0.3, 0.10 * fade))
		_vignette(Color(1.0, 0.55, 0.15), 0.3)
		_draw_sun(1.5)
	elif overlay == "summer":
		_draw_sun(1.0)
	elif overlay == "spring":
		_vignette(Color(1.0, 0.85, 0.92), 0.12)
		_draw_sun(0.6)


func _vignette(color: Color, strength: float) -> void:
	var steps: int = 9
	var th: float = 5.0
	for i in steps:
		var a: float = strength * pow(1.0 - float(i) / float(steps), 2.0) * fade
		var c := Color(color.r, color.g, color.b, a)
		var o: float = float(i) * th
		draw_rect(Rect2(o, o, area.x - 2.0 * o, th), c)
		draw_rect(Rect2(o, area.y - o - th, area.x - 2.0 * o, th), c)
		draw_rect(Rect2(o, o + th, th, area.y - 2.0 * o - 2.0 * th), c)
		draw_rect(Rect2(area.x - o - th, o + th, th, area.y - 2.0 * o - 2.0 * th), c)


func _draw_sun(strength: float) -> void:
	var day := _daylight()
	if day <= 0.02:
		return
	var sun := Vector2(area.x - 60.0, 36.0)
	for i in 5:
		draw_circle(sun, 78.0 - float(i) * 13.0, Color(1.0, 0.95, 0.6, 0.05 * fade * strength * day))
	var dir := Vector2(-0.6, 1.0).normalized()
	for k in 3:
		var a1: float = -0.12 + float(k) * 0.2
		var a2: float = a1 + 0.07
		var pts := PackedVector2Array([
			sun,
			sun + dir.rotated(a1) * 560.0,
			sun + dir.rotated(a2) * 560.0,
		])
		var alpha: float = (0.035 + 0.02 * sin(time * 0.8 + float(k))) * fade * strength * day
		draw_colored_polygon(pts, Color(1.0, 0.97, 0.75, alpha))
