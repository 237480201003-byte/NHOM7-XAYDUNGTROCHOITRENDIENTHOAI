extends RefCounted

## Gắn hiệu ứng gió (shader) cho sprite cây cối và chỉnh sức gió chung theo thời tiết.

const SHADER := preload("res://world/wind_sway.gdshader")

static var _materials: Array = []
static var _scale := 1.0


static func apply(sprite: CanvasItem, base_y: float, sway_height: float, amp: float, speed: float = 1.4, phase: float = -1.0, stiffness: float = 1.8) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("base_y", base_y)
	mat.set_shader_parameter("sway_height", sway_height)
	mat.set_shader_parameter("amp", amp)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("phase", randf() * TAU if phase < 0.0 else phase)
	mat.set_shader_parameter("stiffness", stiffness)
	mat.set_shader_parameter("wind_scale", _scale)
	sprite.material = mat
	if _materials.size() > 64 and _materials.size() % 64 == 0:
		_materials = _materials.filter(func(r): return r.get_ref() != null)
	_materials.append(weakref(mat))


## Đặt sức gió chung (1.0 = bình thường) cho mọi cây đã gắn hiệu ứng.
static func set_wind_scale(v: float) -> void:
	_scale = v
	for r in _materials:
		var m = r.get_ref()
		if m != null:
			m.set_shader_parameter("wind_scale", v)


static func get_wind_scale() -> float:
	return _scale
