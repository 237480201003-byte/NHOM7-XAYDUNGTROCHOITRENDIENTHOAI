extends Node2D

const ATLAS_PATH := "res://farm_pixel/pack/buildings_atlas.json"
const PACK_DIR := "res://farm_pixel/pack/buildings/"

var barn_id := ""
var species := ""
var building_size := Vector2.ZERO
var base_y := 0.0
var enter_point := Vector2.ZERO
var inside_point := Vector2.ZERO
var exit_point := Vector2.ZERO
var is_open := false

var _front: AnimatedSprite2D
var _managed_animals := {}


func _ready() -> void:
	add_to_group("farm_barns")
	_load_config()
	_build_layers()
	_build_collision()


func _load_config() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ATLAS_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var buildings: Dictionary = parsed.get("buildings", {})
	var data: Dictionary = buildings.get(barn_id, {})
	var size_data: Array = data.get("size", [1, 1])
	building_size = Vector2(float(size_data[0]), float(size_data[1]))
	base_y = float(data.get("base_y", building_size.y))
	var door_center := float(data.get("door_center_x", building_size.x * 0.5))
	var enter: Array = data.get("enter_point", [door_center, base_y + 14])
	var inside: Array = data.get("inside_point", [door_center, base_y - 20])
	enter_point = global_position + Vector2(float(enter[0]) - door_center, float(enter[1]) - base_y)
	inside_point = global_position + Vector2(float(inside[0]) - door_center, float(inside[1]) - base_y)
	exit_point = enter_point + Vector2(0, 18)


func _build_layers() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ATLAS_PATH))
	var data: Dictionary = parsed.get("buildings", {}).get(barn_id, {})
	var origin := Vector2(-building_size.x * 0.5, -base_y)
	var back := Sprite2D.new()
	back.name = "Back"
	back.texture = load(PACK_DIR + str(data.get("back", ""))) as Texture2D
	back.centered = false
	back.position = origin
	back.z_index = -1
	add_child(back)

	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var fronts: Array = data.get("fronts", [])
	for i in fronts.size():
		var tex := load(PACK_DIR + str(fronts[i])) as Texture2D
		if tex == null:
			continue
		_add_door_animation(frames, "door_%d" % i, [tex])
	_add_door_animation(frames, "closed", _door_textures(fronts, [0]))
	_add_door_animation(frames, "open", _door_textures(fronts, [3]))
	_add_door_animation(frames, "opening", _door_textures(fronts, [0, 1, 2, 3]))
	_add_door_animation(frames, "closing", _door_textures(fronts, [3, 2, 1, 0]))
	_front = AnimatedSprite2D.new()
	_front.name = "Front"
	_front.sprite_frames = frames
	_front.centered = false
	_front.position = origin
	_front.animation = &"closed"
	_front.stop()
	add_child(_front)
	_front.animation_finished.connect(_on_door_finished)


func _door_textures(paths: Array, indices: Array) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	for index in indices:
		if index < paths.size():
			var tex := load(PACK_DIR + str(paths[index])) as Texture2D
			if tex != null:
				result.append(tex)
	return result


func _add_door_animation(frames: SpriteFrames, anim_name: String, textures: Array[Texture2D]) -> void:
	if textures.is_empty():
		return
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, 8.0)
	frames.set_animation_loop(anim_name, false)
	for tex in textures:
		frames.add_frame(anim_name, tex)


func _build_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "Body"
	add_child(body)
	_add_collision_rect(body, Rect2(-building_size.x * 0.5, -base_y, building_size.x, base_y))


func _add_collision_rect(body: StaticBody2D, rect: Rect2) -> void:
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	col.position = rect.get_center()
	body.add_child(col)


func _process(_delta: float) -> void:
	for animal in get_tree().get_nodes_in_group("farm_animals"):
		if animal.species != species or not is_instance_valid(animal):
			continue
		var near: bool = absf(animal.global_position.x - global_position.x) < building_size.x * 0.65 \
			and animal.global_position.y > global_position.y - base_y - 12.0 \
			and animal.global_position.y < global_position.y + 42.0
		if near:
			animal.z_index = 3 if animal.global_position.y >= global_position.y else 1
			_managed_animals[animal.get_instance_id()] = animal
		elif _managed_animals.has(animal.get_instance_id()):
			animal.z_index = 1
			_managed_animals.erase(animal.get_instance_id())


func open_door() -> void:
	is_open = true
	if _front != null and _front.animation != &"opening":
		_front.play(&"opening")


func close_door() -> void:
	is_open = false
	if _front != null and _front.animation != &"closing":
		_front.play(&"closing")


func _on_door_finished() -> void:
	_front.stop()
	_front.animation = &"open" if is_open else &"closed"
	_front.frame = 0


func try_interact(player: Node2D) -> bool:
	if global_position.distance_to(player.global_position) > maxf(building_size.x, building_size.y) * 0.8:
		return false
	for animal in get_tree().get_nodes_in_group("farm_animals"):
		if animal.species == species and is_instance_valid(animal._target_barn) \
				and animal._target_barn == self and animal.state == animal.State.IN_BARN:
			open_door()
			animal.exit_barn(self)
			return true
	if is_open:
		close_door()
		return true
	open_door()
	var nearest: Node2D = null
	var best := 190.0
	for animal in get_tree().get_nodes_in_group("farm_animals"):
		if animal.species != species or animal.state == animal.State.IN_BARN:
			continue
		var d := global_position.distance_to(animal.global_position)
		if d < best:
			best = d
			nearest = animal
	if nearest != null:
		nearest.enter_barn(self)
	return true
