extends Node

## Lưu/tải tiến trình nông trại ra file JSON trong user://.
## Gồm: lịch (ngày/tháng/mùa/năm/thời tiết), chu kỳ ngày, kho đồ + tiền
## của người chơi, trạng thái từng ô đất và cây đang trồng.

const SAVE_PATH := "user://farm_save.json"

var world: Node2D


func _ready() -> void:
	world = get_parent()


func save_game() -> void:
	var tilemap: TileMap = world.tilemap
	var clicker: Node2D = world.player
	var data := {
		"year": world.year,
		"season": world.season,
		"month": world.month,
		"temperature": world.temperature,
		"weather": world.weather,
		"day_in_month": world.day_cycle.day_in_month,
		"total_days": world.day_cycle.total_days,
		"time_of_day": world.day_cycle.time_of_day,
		"player_data": clicker.player_data,
		"soil": [],
		"crops": [],
	}
	for coords in tilemap.soildata_instances:
		var soildata: SoilData = tilemap.soildata_instances[coords]
		data["soil"].append({
			"c": [coords.x, coords.y],
			"tilled": soildata.tilled,
			"watered": soildata.watered,
			"nitrogen": soildata.total_nitrogen,
			"month_unchanged": soildata.total_month_unchanged,
		})
	for coords in tilemap.crop_instances:
		var crop: Crop = tilemap.crop_instances[coords]
		data["crops"].append({
			"c": [coords.x, coords.y],
			"id": str(tilemap.crop_ids.get(coords, &"")),
			"growth": crop.growth,
			"sick": crop.sick,
		})
	# Đàn vật nuôi
	data["animals"] = []
	for animal in world.animals:
		if is_instance_valid(animal):
			data["animals"].append(animal.save_state())
	# Tiến trình câu chuyện (M6)
	if world.get("quest_manager") != null:
		data["story"] = world.quest_manager.save_data()
	# Trạng thái vùng mở rộng (M7): cây, cầu, vườn hoa
	if world.get("features") != null:
		data["features"] = world.features.save_data()
	# Nhà nâng cấp (M7)
	if world.get("house") != null and world.house.has_method("save_data"):
		data["house"] = world.house.save_data()
	# Lễ hội (M8)
	if world.get("festival") != null:
		data["festival"] = world.festival.save_data()
	# Kỷ niệm (M8)
	if world.get("memories") != null:
		data["memories"] = world.memories.save_data()
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Không thể ghi file lưu: %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(data))
	file.close()


## Tải lại tiến trình nếu có file lưu. Trả về true nếu đã tải.
func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("File lưu hỏng hoặc sai định dạng, bỏ qua.")
		return false
	var tilemap: TileMap = world.tilemap
	# Lịch và thời tiết
	world.year = int(data.get("year", 1))
	world.season = int(data.get("season", Global.SEASONS.SPRING))
	world.month = int(data.get("month", Global.MONTHS.MARCH))
	world.temperature = int(data.get("temperature", world.MED_TEMP[world.month]))
	world.weather = int(data.get("weather", Global.WEATHER.CLEAR))
	# Chu kỳ ngày
	world.day_cycle.day_in_month = int(data.get("day_in_month", 1))
	world.day_cycle.total_days = int(data.get("total_days", 1))
	world.day_cycle.time_of_day = float(data.get("time_of_day", 0.3))
	# Kho đồ người chơi
	var clicker: Node2D = world.player
	var saved_player: Dictionary = data.get("player_data", {})
	for key in saved_player:
		clicker.player_data[key] = int(saved_player[key])
	# Ô đất
	for entry: Dictionary in data.get("soil", []):
		var coords := Vector2i(int(entry["c"][0]), int(entry["c"][1]))
		if not tilemap.soildata_instances.has(coords):
			continue
		var soildata: SoilData = tilemap.soildata_instances[coords]
		soildata.total_nitrogen = int(entry.get("nitrogen", 100))
		soildata.total_month_unchanged = int(entry.get("month_unchanged", 0))
		soildata.tilled = bool(entry.get("tilled", false))
		soildata.watered = bool(entry.get("watered", false))
		tilemap.refresh_soil_tile(coords)
	# Cây trồng
	for entry: Dictionary in data.get("crops", []):
		var coords := Vector2i(int(entry["c"][0]), int(entry["c"][1]))
		var crop_id := StringName(str(entry.get("id", "")))
		if crop_id == &"":
			continue
		tilemap.add_crop(coords, crop_id)
		if tilemap.crop_instances.has(coords):
			var crop: Crop = tilemap.crop_instances[coords]
			crop.grow(int(entry.get("growth", 0)))
			crop.sick = bool(entry.get("sick", false))
	# Đàn vật nuôi
	var saved_animals: Array = data.get("animals", [])
	for i in range(mini(saved_animals.size(), world.animals.size())):
		if is_instance_valid(world.animals[i]):
			world.animals[i].load_state(saved_animals[i])
	# Tiến trình câu chuyện (M6)
	if world.get("quest_manager") != null:
		var story: Dictionary = data.get("story", {})
		world.quest_manager.load_state(
			int(story.get("chapter", 0)),
			int(story.get("quest_index", 0)),
			int(story.get("progress", 0)),
			int(story.get("ch2_index", 0))
		)
	# Trạng thái vùng mở rộng (M7)
	if world.get("features") != null:
		world.features.load_data(data.get("features", {}))
	# Nhà nâng cấp (M7)
	if world.get("house") != null and world.house.has_method("load_data"):
		world.house.load_data(data.get("house", {}))
	# Lễ hội (M8)
	if world.get("festival") != null:
		world.festival.load_data(data.get("festival", {}))
	# Kỷ niệm (M8)
	if world.get("memories") != null:
		world.memories.load_data(data.get("memories", []))
	if world.season_fx != null:
		world.season_fx.refresh()
	world.refresh_date_label()
	world.hotbar_update_stocks()
	return true
