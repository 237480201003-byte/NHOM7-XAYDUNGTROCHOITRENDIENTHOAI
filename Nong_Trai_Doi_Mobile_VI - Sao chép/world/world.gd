extends Node2D

signal level_changed(level_name)

# Public Variables
const SEASONS := Global.SEASONS
const MONTHS := Global.MONTHS
const WEATHER := Global.WEATHER
const MED_TEMP: Dictionary = {
	MONTHS.JANUARY: 4,
	MONTHS.FEBRUARY: 4,
	MONTHS.MARCH: 7,
	MONTHS.APRIL: 9,
	MONTHS.MAY: 13,
	MONTHS.JUNE: 16,
	MONTHS.JULY: 18,
	MONTHS.AUGUST: 18,
	MONTHS.SEPTEMBER: 15,
	MONTHS.OCTOBER: 11,
	MONTHS.NOVEMBER: 7,
	MONTHS.DECEMBER: 4
}
const SEASON_FX_SCRIPT := preload("res://season/season_fx.gd")
const COOP_SCRIPT := preload("res://coop/coop_manager.gd")
const COUPLE_SCRIPT := preload("res://couple/couple_manager.gd")
const DAY_CYCLE_SCRIPT := preload("res://world/day_cycle.gd")
const SAVE_SCRIPT := preload("res://world/world_save.gd")
const ANIMAL_SCENE := preload("res://animals/farm_animal.tscn")
const COUPLE_ACTIONS_SCRIPT := preload("res://coop/couple_actions.gd")
const HOUSE_SCRIPT := preload("res://world/house.gd")
const QUEST_SCRIPT := preload("res://story/quest_manager.gd")
const EXPANSIONS_SCRIPT := preload("res://world/expansions.gd")
const FESTIVAL_SCRIPT := preload("res://world/festival.gd")
const MEMORIES_SCRIPT := preload("res://world/memories.gd")
const DECOR_SCRIPT := preload("res://world/farm_decor.gd")
const BARNS_SCRIPT := preload("res://world/farm_barns.gd")
const SETTINGS_SCRIPT := preload("res://ui/settings_menu.gd")
const QUEST_CARD_SCRIPT := preload("res://ui/hud_quest_card.gd")
const UI_FONT := preload("res://assets/Fonts/Kenney Pixel.ttf")

const HUD_CARD_WIDTH := 164.0
const HUD_MARGIN := 6.0
## Vị trí xuất phát của đàn vật nuôi (species, vị trí).
const ANIMAL_SPAWNS := [
	["chicken", Vector2(300, 300)], ["chicken", Vector2(334, 330)],
	["chicken", Vector2(280, 356)], ["chicken", Vector2(352, 296)],
	["cow", Vector2(765, 279)], ["cow", Vector2(795, 245)],
	["cow", Vector2(830, 300)], ["cow", Vector2(760, 210)],
	["sheep", Vector2(640, 360)], ["sheep", Vector2(750, 345)],
	["sheep", Vector2(660, 300)], ["sheep", Vector2(830, 380)],
	["cat", Vector2(390, 220)], ["dog", Vector2(560, 300)],
	["pig", Vector2(730, 300)], ["pig", Vector2(700, 250)],
	["pig", Vector2(860, 260)], ["dog", Vector2(560, 340)],
	# Đàn mới thêm (nối ở cuối để file lưu cũ vẫn tải được)
	["chicken", Vector2(320, 370)], ["chicken", Vector2(260, 320)],
	["chicken", Vector2(366, 352)], ["chicken", Vector2(300, 260)],
	["chicken", Vector2(676, 340)], ["chicken", Vector2(706, 336)],
	["cow", Vector2(810, 340)], ["cow", Vector2(730, 240)],
	["cow", Vector2(850, 220)],
	["sheep", Vector2(640, 350)], ["sheep", Vector2(770, 400)],
	["sheep", Vector2(690, 410)], ["sheep", Vector2(860, 340)],
	["pig", Vector2(780, 270)], ["pig", Vector2(820, 190)],
	["pig", Vector2(880, 300)],
	["cat", Vector2(430, 300)], ["cat", Vector2(600, 240)],
	["dog", Vector2(520, 380)],
	# Đàn gần chuồng mới
	["chicken", Vector2(120, 680)], ["pig", Vector2(250, 680)],
	["cow", Vector2(500, 680)], ["goat", Vector2(700, 680)],
	["goat", Vector2(740, 650)], ["goat", Vector2(820, 680)],
]
const SEASON_NAMES := {
	SEASONS.SPRING: "Mùa xuân",
	SEASONS.SUMMER: "Mùa hạ",
	SEASONS.FALL: "Mùa thu",
	SEASONS.WINTER: "Mùa đông",
}
const MONTH_NAMES := {
	MONTHS.JANUARY: "Tháng 1", MONTHS.FEBRUARY: "Tháng 2", MONTHS.MARCH: "Tháng 3",
	MONTHS.APRIL: "Tháng 4", MONTHS.MAY: "Tháng 5", MONTHS.JUNE: "Tháng 6",
	MONTHS.JULY: "Tháng 7", MONTHS.AUGUST: "Tháng 8", MONTHS.SEPTEMBER: "Tháng 9",
	MONTHS.OCTOBER: "Tháng 10", MONTHS.NOVEMBER: "Tháng 11", MONTHS.DECEMBER: "Tháng 12",
}
const WEATHER_NAMES := {
	WEATHER.CLEAR: "Trời quang", WEATHER.RAIN: "Mưa", WEATHER.SNOW: "Tuyết rơi",
	WEATHER.FROST: "Sương giá", WEATHER.DROUGHT: "Hạn hán",
}
const WEATHER_ICONS := {
	WEATHER.CLEAR: "☀",
	WEATHER.RAIN: "☔",
	WEATHER.SNOW: "❄",
	WEATHER.FROST: "✧",
	WEATHER.DROUGHT: "◌",
}
const WEATHER_DETAILS := {
	WEATHER.CLEAR: {"humidity": 48, "wind": 8, "chance": 5, "description": "Trời quang, ánh sáng tốt cho cây"},
	WEATHER.RAIN: {"humidity": 88, "wind": 22, "chance": 78, "description": "Mưa rào, đất được tưới tự động"},
	WEATHER.SNOW: {"humidity": 76, "wind": 12, "chance": 72, "description": "Tuyết rơi nhẹ, không khí lạnh"},
	WEATHER.FROST: {"humidity": 62, "wind": 6, "chance": 35, "description": "Sương giá buổi sáng, cây lớn chậm hơn"},
	WEATHER.DROUGHT: {"humidity": 24, "wind": 15, "chance": 8, "description": "Khô nóng, cần tưới thủ công"},
}
const QTY_REPLENISH_NITROGEN: int = 20
const P_GEOM_DISTRIB: float = 0.005
const P_PROPAGATION: float = 0.50
## Should be written/read by the save system if implemented.
#var world_data: Dictionary = {
#	"year": 1,
#	"season": SEASONS.SPRING,
#	"month": MONTHS.MARCH,
#	"temperature": 12,
#	"weather" : WEATHER.CLEAR
#}
var year: int = 1
var season := SEASONS.SPRING
var month := MONTHS.MARCH
var temperature: int = MED_TEMP[MONTHS.MARCH]
var weather := WEATHER.CLEAR

# Onready variables
## DocString
@onready var tilemap: TileMap = $WorldTileMap
@onready var player: Node2D = $ClickingPlayerCharacter
@onready var transition_screen: Control = $GeneralUI/MonthTransition
@onready var hud: CanvasLayer = $HUD

# Called when the node enters the scene tree for the first time.
var season_fx
var coop
var couple
var day_cycle
var save_manager
var couple_actions
var house
var quest_manager
var features
var festival
var memories
var decor
var settings_menu
var hud_root: Control
var month_label: Label
var season_label: Label
var weather_label: Label
var weather_detail_label: Label
var day_number_label: Label
var clock_label: Label
var day_bar: ProgressBar
var quest_card: PanelContainer
var _last_clock_text := ""
var animals: Array = []

func _ready():
	## Should load data here if loading a save file
	season_fx = SEASON_FX_SCRIPT.new()
	add_child(season_fx)
	move_child(season_fx, 0)
	season_fx.setup(self)
	coop = COOP_SCRIPT.new()
	add_child(coop)
	couple = COUPLE_SCRIPT.new()
	add_child(couple)
	house = HOUSE_SCRIPT.new()
	add_child(house)
	quest_manager = QUEST_SCRIPT.new()
	add_child(quest_manager)
	day_cycle = DAY_CYCLE_SCRIPT.new()
	day_cycle.name = "DayCycle"
	add_child(day_cycle)
	couple_actions = COUPLE_ACTIONS_SCRIPT.new()
	couple_actions.name = "CoupleActions"
	add_child(couple_actions)
	features = EXPANSIONS_SCRIPT.new()
	features.name = "Expansions"
	add_child(features)
	festival = FESTIVAL_SCRIPT.new()
	festival.name = "Festival"
	add_child(festival)
	memories = MEMORIES_SCRIPT.new()
	memories.name = "Memories"
	add_child(memories)
	decor = DECOR_SCRIPT.new()
	decor.name = "FarmDecor"
	add_child(decor)
	settings_menu = SETTINGS_SCRIPT.new()
	settings_menu.name = "SettingsMenu"
	add_child(settings_menu)
	save_manager = SAVE_SCRIPT.new()
	add_child(save_manager)
	_spawn_animals()
	var barns := BARNS_SCRIPT.new()
	barns.name = "FarmBarns"
	add_child(barns)
	_build_hud()
	quest_manager.setup_hud(quest_card)
	if not save_manager.load_game():
		quest_manager.load_state(0, 0, 0)
		quest_manager.start_intro()
	# Lưu ngay một lần đầu để có file save mặc định.
	save_manager.save_game()

## Tạo đàn vật nuôi vào đầu ván chơi.
func _spawn_animals() -> void:
	for entry in ANIMAL_SPAWNS:
		var animal = ANIMAL_SCENE.instantiate()
		animal.species = entry[0]
		animal.position = entry[1]
		add_child(animal)
		animals.append(animal)

## Nút "Ngủ qua ngày" trên HUD.
func on_sleep_pressed() -> void:
	day_cycle.sleep()

## Dựng HUD theo lưới gọn: một thẻ lịch + thẻ nhiệm vụ tự ẩn.
func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.name = "HudRoot"
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud_root)

	var column := VBoxContainer.new()
	column.name = "TopLeft"
	column.set_anchors_preset(Control.PRESET_TOP_LEFT)
	column.offset_left = HUD_MARGIN
	column.offset_top = HUD_MARGIN
	column.offset_right = HUD_MARGIN + HUD_CARD_WIDTH
	column.offset_bottom = 200
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	hud_root.add_child(column)

	column.add_child(_build_calendar_card())

	quest_card = QUEST_CARD_SCRIPT.new()
	quest_card.name = "QuestCard"
	quest_card.ui_font = UI_FONT
	column.add_child(quest_card)

	refresh_date_label()
	_refresh_clock()


func _build_calendar_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "CalendarCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _card_style(Color("#243b35f2"), Color("#8fc6a5"), 7))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	card.add_child(row)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(32, 0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style := _card_style(Color("#182d27"), Color("#5f8f77"), 4)
	badge_style.content_margin_left = 3
	badge_style.content_margin_right = 3
	badge_style.content_margin_top = 3
	badge_style.content_margin_bottom = 3
	badge.add_theme_stylebox_override("panel", badge_style)
	row.add_child(badge)

	var badge_box := VBoxContainer.new()
	badge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_box.add_theme_constant_override("separation", -2)
	badge.add_child(badge_box)

	var caption := _hud_label("NGÀY", 7, Color("#9fcbb4"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_box.add_child(caption)

	day_number_label = _hud_label("1", 17, Color("#fff1c9"))
	day_number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_box.add_child(day_number_label)

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)

	month_label = _hud_label("", 9, Color("#f5e9c7"))
	info.add_child(month_label)
	season_label = _hud_label("", 8, Color("#a9d8bd"))
	info.add_child(season_label)
	weather_label = _hud_label("", 8, Color("#d9efff"))
	info.add_child(weather_label)
	weather_detail_label = _hud_label("", 7, Color("#8ea89f"))
	info.add_child(weather_detail_label)

	day_bar = ProgressBar.new()
	day_bar.custom_minimum_size = Vector2(0, 4)
	day_bar.max_value = 24.0
	day_bar.show_percentage = false
	day_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := _bar_style(Color("#17251f"))
	var fill := _bar_style(Color("#8fc6a5"))
	track.set_corner_radius_all(2)
	fill.set_corner_radius_all(2)
	day_bar.add_theme_stylebox_override("background", track)
	day_bar.add_theme_stylebox_override("fill", fill)
	info.add_child(day_bar)

	clock_label = _hud_label("", 7, Color("#a9d8bd"))
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.add_child(clock_label)
	return card


func refresh_date_label() -> void:
	if month_label == null:
		return
	day_number_label.text = str(day_cycle.day_in_month)
	month_label.text = "%s · Năm %d" % [MONTH_NAMES.get(month, str(month)), year]
	season_label.text = SEASON_NAMES.get(season, str(season))
	weather_label.text = "%s %s · %d°C" % [
		WEATHER_ICONS.get(weather, ""),
		WEATHER_NAMES.get(weather, str(weather)),
		temperature,
	]
	var detail: Dictionary = WEATHER_DETAILS.get(weather, WEATHER_DETAILS[WEATHER.CLEAR])
	weather_detail_label.text = "Ẩm %d%% · Gió %d km/h" % [
		int(detail["humidity"]), int(detail["wind"]),
	]
	_refresh_clock()


func _process(_delta: float) -> void:
	_refresh_clock()


func _refresh_clock() -> void:
	if day_cycle == null or clock_label == null or day_bar == null:
		return
	var minutes := int(day_cycle.time_of_day * 24.0 * 60.0) % (24 * 60)
	var clock := "%02d:%02d" % [floori(float(minutes) / 60.0), minutes % 60]
	if clock != _last_clock_text:
		clock_label.text = clock
		_last_clock_text = clock
	day_bar.value = day_cycle.time_of_day * 24.0


func _card_style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0, 0, 0, 0.28)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	return style


func _hud_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UI_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label

## Cập nhật lại số lượng kho trên hotbar.
func hotbar_update_stocks() -> void:
	var hotbar = get_node_or_null("HUD/HotBar")
	if hotbar != null:
		hotbar.update_stocks()

func time_skip() -> void:
	
	hud.hide()
	transition_screen.animation_player.play("fade_in_out")
	#get_tree().paused = true
	
	# Crops and soil changes for the month
	# (tăng trưởng cây chuyển sang theo ngày trong day_cycle.gd)
	for coords in tilemap.soildata_instances:
		var soildata: SoilData = tilemap.soildata_instances[coords]
		# If the field cell has a crop
		if tilemap.crop_instances.has(coords):
			var crop: Crop = tilemap.crop_instances[coords]
			soildata.total_nitrogen -= crop.nitrogen_consumption
			soildata.current_crop = crop
			#_propagate_disease()
			if crop.sick == false:
				crop.sick = _gamble_sick(soildata)
				print(crop.sick)
			else:
				_propagate_disease(coords, crop.family)
		# If the field is bare, during fallow for exemple
		else:
			soildata.total_nitrogen += QTY_REPLENISH_NITROGEN
			soildata.current_crop = null
	# Changing to new month
	_advance_calendar()
	temperature = _random_temperature(month)
	_roll_weather()
	season_fx.refresh()
	couple.on_month()
	
	await transition_screen.exited
	hud.show()
	refresh_date_label()
	save_manager.save_game()

func _advance_calendar() -> void:
	# Seasons
	if month in [MONTHS.MAY, MONTHS.AUGUST, MONTHS.NOVEMBER]:
		@warning_ignore("int_as_enum_without_cast")
		season += 1
	elif month == MONTHS.FEBRUARY:
		season = SEASONS.SPRING
	# Months & Year
	if month == MONTHS.DECEMBER:
		month = MONTHS.JANUARY
		year += 1
	else:
		@warning_ignore("int_as_enum_without_cast")
		month += 1
	
## Compute the growth for the plant given crop and soil data
func _compute_growth(crop: Crop, soildata: SoilData) -> int:
	# Parameters:
	# - Current world temperature (before change)
	# every degree above baseline = 1 GDD, multiplied by 30 days
	# https://en.wikipedia.org/wiki/Growing_degree-day
	# - Current nitrogen level (if > 3*consumption: 1,
	# if bewteen 1c et 3c: 0.8, if below 1c: 0.3
	# THIS TIERING IS NOT BASED ON REAL CONCEPT/DATA
	# - is the plant sick (0.8 factor)
	var days := 30 #90 IF SEASON
	var delta_T := temperature - crop.baseline_temperature
	var sick_factor := 0.8 if crop.sick else 1.0
	var NO3_ratio := float(soildata.total_nitrogen) / crop.nitrogen_consumption
	var NO3_factor: float
	if NO3_ratio >= 3 or NO3_ratio < 0: # negative is consumption also is
		NO3_factor = 1.0
	elif 1 <= NO3_ratio and NO3_ratio < 3:
		NO3_factor = 0.8
	else:
		NO3_factor = 0.3
	# print(days, " ", delta_T, " ", sick_factor, " ", NO3_factor)
	var growth: int = round(days*delta_T*sick_factor*NO3_factor)
	return growth

## Pick a random temperature from a certain month, based on the medium
## temperature for the month and a variation that follows an uniform law.
func _random_temperature(current_month: MONTHS) -> int:
	var med_temp: int = MED_TEMP[current_month]
	return med_temp + randi_range(-2, 2)

## Uses the cumulative distribution function of a geometric distribution.
## With k the `total_month_unchanged` & p probability of getting sick 1st month:
## P("getting sick") = 1 - (1-p)**k
func _gamble_sick(soildata: SoilData) -> bool:
	var proba := 1 - pow((1-P_GEOM_DISTRIB), soildata.total_month_unchanged)
	return randf() < proba

func _propagate_disease(cell: Vector2i, family: Crop.FAMILIES) -> void:
	var neighbors := tilemap.get_surrounding_cells(cell)
	for neighbor_cell in neighbors:
		if not tilemap.crop_instances.has(neighbor_cell):
			break
		var neighbor_crop: Crop = tilemap.crop_instances[neighbor_cell]
		if not neighbor_crop.sick and neighbor_crop.family == family:
			neighbor_crop.sick = Global.bernoulli(P_PROPAGATION)
		

## Chọn thời tiết cho tháng mới theo mùa (chỉ là hiệu ứng hình ảnh).
func _roll_weather() -> void:
	var roll := randf()
	if season == SEASONS.SPRING:
		weather = WEATHER.RAIN if roll < 0.40 else WEATHER.CLEAR
	elif season == SEASONS.SUMMER:
		if roll < 0.15:
			weather = WEATHER.DROUGHT
		elif roll < 0.40:
			weather = WEATHER.RAIN
		else:
			weather = WEATHER.CLEAR
	elif season == SEASONS.FALL:
		weather = WEATHER.RAIN if roll < 0.45 else WEATHER.CLEAR
	else:
		if roll < 0.55:
			weather = WEATHER.SNOW
		elif roll < 0.75:
			weather = WEATHER.FROST
		else:
			weather = WEATHER.CLEAR
