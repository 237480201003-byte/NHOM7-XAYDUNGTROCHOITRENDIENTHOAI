extends CanvasLayer
## Hiệu ứng bốn mùa + thời tiết cho thế giới Seasons Gone.
## - Lớp hạt/lớp phủ trên màn hình (mưa, tuyết, lá rụng, hoa, đom đóm, bụi).
## - Shader đổi màu cây cối và cỏ trên bản đồ: xanh tươi, xanh đậm, vàng-đỏ, phủ tuyết.
## - Biển báo khi sang mùa mới.
## Phím xem thử: F3 = nhảy sang mùa kế tiếp, F4 = đổi thời tiết.

const WindFX := preload("res://world/wind_fx.gd")

const SEASON_NAMES := ["", "Xuân", "Hạ", "Thu", "Đông"]
const WEATHER_NAMES := ["Nắng", "Mưa", "Tuyết", "Sương giá", "Hạn hán"]
const SEASON_START_MONTH := {1: 2, 2: 5, 3: 8, 4: 11}

const SEASON_TINTS := [
	Color(1.0, 1.0, 1.0),
	Color(1.0, 1.0, 0.97),
	Color(1.0, 0.98, 0.86),
	Color(1.0, 0.86, 0.72),
	Color(0.80, 0.88, 1.0),
]
const WEATHER_TINTS := [
	Color(1.0, 1.0, 1.0),
	Color(0.80, 0.86, 0.96),
	Color(0.92, 0.95, 1.0),
	Color(0.86, 0.93, 1.0),
	Color(1.0, 0.92, 0.76),
]
# Chỉ số theo mùa (0 bỏ trống): độ đổi màu lá, độ phủ tuyết, hai màu lá.
const LEAF_AMOUNT := [0.0, 0.25, 0.15, 0.92, 0.0]
const SNOW_AMOUNT := [0.0, 0.0, 0.0, 0.0, 0.9]
const LEAF_A := [Color(0, 0, 0), Color(0.55, 0.92, 0.38), Color(0.30, 0.70, 0.22), Color(0.95, 0.55, 0.12), Color(0.5, 0.7, 0.5)]
const LEAF_B := [Color(0, 0, 0), Color(0.72, 0.95, 0.45), Color(0.42, 0.78, 0.25), Color(0.80, 0.20, 0.10), Color(0.5, 0.7, 0.5)]

const TILE_SHADER := """
shader_type canvas_item;
uniform vec3 leaf_a : source_color = vec3(0.95, 0.55, 0.12);
uniform vec3 leaf_b : source_color = vec3(0.8, 0.2, 0.1);
uniform float leaf_amount : hint_range(0.0, 1.0) = 0.0;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = COLOR;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float green = smoothstep(0.0, 0.12, c.g - max(c.r, c.b) + 0.03);
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / 3.0);
	float n = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 autumn = mix(leaf_a, leaf_b, n) * (0.55 + lum * 0.9);
	c.rgb = mix(c.rgb, autumn, green * leaf_amount);
	vec3 snow = vec3(0.93, 0.96, 1.0) * (0.78 + lum * 0.3);
	c.rgb = mix(c.rgb, snow, green * snow_amount);
	c.rgb *= 1.0 - wet * 0.14;
	COLOR = c;
}
"""

var world
var tint: CanvasModulate
var particles: Node2D
var banner: Label
var tile_material: ShaderMaterial
var last_season: int = -1


func setup(target_world) -> void:
	world = target_world
	layer = 1
	tint = CanvasModulate.new()
	tint.color = Color(1.0, 1.0, 1.0)
	world.add_child(tint)

	var shader := Shader.new()
	shader.code = TILE_SHADER
	tile_material = ShaderMaterial.new()
	tile_material.shader = shader
	tile_material.set_shader_parameter("leaf_a", Color(0.55, 0.92, 0.38))
	tile_material.set_shader_parameter("leaf_b", Color(0.72, 0.95, 0.45))
	tile_material.set_shader_parameter("leaf_amount", 0.0)
	tile_material.set_shader_parameter("snow_amount", 0.0)
	tile_material.set_shader_parameter("wet", 0.0)
	var tilemap = world.get("tilemap")
	if tilemap != null:
		tilemap.material = tile_material

	particles = Node2D.new()
	particles.set_script(load("res://season/season_particles.gd"))
	particles.set("world_ref", world)
	add_child(particles)


	banner = Label.new()
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_size_override("font_size", 30)
	banner.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	banner.add_theme_constant_override("outline_size", 8)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.modulate.a = 0.0
	add_child(banner)

	refresh(false)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F3:
		preview_next_season()
	elif key.keycode == KEY_F4:
		preview_next_weather()


## Xem thử: nhảy tới tháng đầu của mùa kế tiếp (không làm cây lớn).
func preview_next_season() -> void:
	var next_season: int = int(world.season) % 4 + 1
	world.season = next_season
	world.month = SEASON_START_MONTH[next_season]
	world.temperature = world._random_temperature(world.month)
	world._roll_weather()
	refresh(true)


## Xem thử: đổi sang kiểu thời tiết kế tiếp (chỉ là hiệu ứng).
func preview_next_weather() -> void:
	world.weather = (int(world.weather) + 1) % WEATHER_NAMES.size()
	refresh(true)


func refresh(animate: bool = true) -> void:
	var s: int = clampi(int(world.season), 1, 4)
	var w: int = clampi(int(world.weather), 0, 4)
	var target: Color = SEASON_TINTS[s] * WEATHER_TINTS[w]
	var wet: float = 1.0 if w == 1 else 0.0
	if animate:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(tint, "color", target, 1.6)
		tween.tween_property(tile_material, "shader_parameter/leaf_amount", LEAF_AMOUNT[s], 1.6)
		tween.tween_property(tile_material, "shader_parameter/snow_amount", SNOW_AMOUNT[s], 1.6)
		tween.tween_property(tile_material, "shader_parameter/leaf_a", LEAF_A[s], 1.6)
		tween.tween_property(tile_material, "shader_parameter/leaf_b", LEAF_B[s], 1.6)
		tween.tween_property(tile_material, "shader_parameter/wet", wet, 1.6)
	else:
		tint.color = target
		tile_material.set_shader_parameter("leaf_amount", LEAF_AMOUNT[s])
		tile_material.set_shader_parameter("snow_amount", SNOW_AMOUNT[s])
		tile_material.set_shader_parameter("leaf_a", LEAF_A[s])
		tile_material.set_shader_parameter("leaf_b", LEAF_B[s])
		tile_material.set_shader_parameter("wet", wet)
	var look: Dictionary = _look(s, w)
	particles.set_profile(look["profile"], look["overlay"])
	var target_scale: float = _wind_scale_for(s, w, bool(look["profile"].get("storm", false)))
	if animate:
		var wt := create_tween()
		wt.tween_method(WindFX.set_wind_scale, WindFX.get_wind_scale(), target_scale, 2.0)
	else:
		WindFX.set_wind_scale(target_scale)
	if s != last_season:
		if last_season != -1:
			_show_banner("Mùa %s đã đến" % SEASON_NAMES[s])
		last_season = s


## Trả về các loại hạt (số lượng) và lớp phủ cho từng cặp mùa/thời tiết.
## Ngoài hạt chính còn có: mây (bóng mây), sương mù, ánh nóng, bướm; "storm" = bão sấm chớp.
func _look(s: int, w: int) -> Dictionary:
	if w == 1:
		# Mưa: 40% là mưa giông có sấm chớp, gió mạnh hơn
		var storm := randf() < 0.4
		var rain: Dictionary = {"rain": 230 if storm else 180, "fog": 3, "clouds": 5, "storm": storm}
		if s == 3:
			rain["leaves"] = 12
		return {"profile": rain, "overlay": "rain"}
	if w == 2:
		return {"profile": {"snow": 190, "fog": 3, "clouds": 3}, "overlay": "winter"}
	if w == 3:
		return {"profile": {"frost": 70, "snow": 30, "fog": 4}, "overlay": "frost"}
	if w == 4:
		return {"profile": {"dust": 28, "haze": 7, "motes": 6}, "overlay": "heat"}
	# Trời nắng: theo mùa
	if s == 1:
		return {"profile": {"petals": 45, "motes": 8, "butterfly": 6, "clouds": 4}, "overlay": "spring"}
	if s == 2:
		return {"profile": {"motes": 26, "butterfly": 4, "clouds": 3}, "overlay": "summer"}
	if s == 3:
		return {"profile": {"leaves": 46, "clouds": 5}, "overlay": "fall"}
	return {"profile": {"snow": 80, "frost": 12, "fog": 2, "clouds": 3}, "overlay": "winter"}


## Sức gió tác động lên cây cối: bão thổi mạnh, tuyết/sương giá lặng gió.
func _wind_scale_for(s: int, w: int, storm: bool) -> float:
	if w == 1:
		return 2.4 if storm else 1.8
	if w == 2:
		return 0.6
	if w == 3:
		return 0.35
	if w == 4:
		return 1.15
	return 1.3 if s == 3 else 1.0


func _show_banner(text: String) -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	banner.text = text
	banner.position = Vector2(0.0, vp.y * 0.28)
	banner.size = Vector2(vp.x, 40.0)
	var tween := create_tween()
	tween.tween_property(banner, "modulate:a", 1.0, 0.5)
	tween.tween_interval(1.6)
	tween.tween_property(banner, "modulate:a", 0.0, 1.0)
