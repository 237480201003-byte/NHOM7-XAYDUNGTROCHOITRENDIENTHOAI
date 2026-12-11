extends Node2D

## Chu kỳ ngày/đêm: thời gian trong ngày (tint sáng-tối), đếm ngày,
## cây chỉ lớn qua đêm nếu ô đất đã được tưới. Mưa sẽ tự tưới đất.

signal day_advanced(day_in_month: int)

## Số giây thực cho một ngày trong game.
const DAY_LENGTH_SECONDS: float = 240.0
## Số ngày trong một tháng (trùng với hệ thống tháng/mùa sẵn có của world).
const MONTH_DAYS: int = 30
## Hệ số nhân tăng trưởng hằng ngày. Công thức gốc của world tính tăng
## trưởng cho cả 30 ngày (GDD), nên chia 30 rồi nhân hệ số này để cây
## chín trong khoảng vài ngày tới hơn tuần tùy loài/nhiệt độ.
const GROWTH_PER_DAY_SCALE: float = 60.0
## Tăng trưởng tối thiểu mỗi tháng (GDD) để cây vẫn lớn khi trời lạnh.
const MIN_MONTHLY_GROWTH: int = 60

const TINT_DAWN := Color(0.98, 0.88, 0.78)
const TINT_DAY := Color(1, 1, 1)
const TINT_DUSK := Color(0.92, 0.72, 0.62)
const TINT_NIGHT := Color(0.58, 0.58, 0.78)

## Thời điểm trong ngày: 0.0 = nửa đêm, 0.5 = trưa. Bắt đầu buổi sáng.
var time_of_day: float = 0.3
var day_in_month: int = 1
var total_days: int = 1

var world: Node2D


func _ready() -> void:
	world = get_parent()


func _process(delta: float) -> void:
	time_of_day += delta / DAY_LENGTH_SECONDS
	if time_of_day >= 1.0:
		time_of_day -= 1.0
	_update_tint()


func _update_tint() -> void:
	if world == null:
		return
	# Nội suy màu: đêm (22h-4h) -> rạng sáng (4h-7h) -> ngày (7h-17h)
	# -> hoàng hôn (17h-20h) -> đêm (20h-22h).
	# Dùng modulate của world vì season_fx đã chiếm CanvasModulate duy nhất.
	var hour := time_of_day * 24.0
	if hour < 4.0 or hour >= 22.0:
		world.modulate = TINT_NIGHT
	elif hour < 7.0:
		world.modulate = TINT_NIGHT.lerp(TINT_DAWN, (hour - 4.0) / 3.0)
	elif hour < 17.0:
		world.modulate = TINT_DAY
	elif hour < 20.0:
		world.modulate = TINT_DUSK.lerp(TINT_DAY, (20.0 - hour) / 3.0)
	else:
		world.modulate = TINT_NIGHT.lerp(TINT_DUSK, (22.0 - hour) / 2.0)


## Ngủ để qua ngày mới. Được gọi từ nút "Ngủ qua ngày" trên HUD.
func sleep() -> void:
	_advance_day()
	world.save_manager.save_game()


## Xử lý qua một ngày: tưới tự động nếu mưa, cây lớn nếu ô đã tưới,
## reset trạng thái tưới, tăng ngày, qua tháng khi đủ 30 ngày.
func _advance_day() -> void:
	var tilemap: TileMap = world.tilemap
	# Mưa tự tưới tất cả đất đã cuốc.
	var auto_water: bool = world.weather == Global.WEATHER.RAIN
	for coords in tilemap.soildata_instances:
		var soildata: SoilData = tilemap.soildata_instances[coords]
		if auto_water and soildata.tilled:
			soildata.watered = true
		if tilemap.crop_instances.has(coords):
			var crop: Crop = tilemap.crop_instances[coords]
			if soildata.watered and crop.can_grow():
				crop.grow(_daily_growth(crop, soildata))
		# Đất khô lại sau một đêm.
		soildata.watered = false
		tilemap.refresh_soil_tile(coords)
	total_days += 1
	day_in_month += 1
	if day_in_month > MONTH_DAYS:
		day_in_month = 1
		world.time_skip()
	day_advanced.emit(day_in_month)
	world.refresh_date_label()


## Tăng trưởng một ngày, tái sử dụng công thức GDD của world (cho cả 30 ngày).
func _daily_growth(crop: Crop, soildata: SoilData) -> int:
	# Trồng được mọi loại cây ở mọi mùa: trời lạnh chỉ làm cây lớn chậm lại
	# (tối thiểu MIN_MONTHLY_GROWTH), không còn làm cây ngừng lớn.
	var monthly: int = maxi(world._compute_growth(crop, soildata), MIN_MONTHLY_GROWTH)
	return int(round(float(monthly) / 30.0 * GROWTH_PER_DAY_SCALE))
