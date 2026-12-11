extends Node

## Nhiệm vụ Chương 1 (M6): dọn vườn, trồng, tưới, nuôi, nấu.
## Khi hoàn tất tất cả -> sự kiện cuối chương (hội thoại A-B + lò sưởi).

signal quest_changed(quest_name: String, progress: int, target: int)
signal chapter_finished

const EmoteBubble := preload("res://world/emote_bubble.gd")

## Tên hiển thị từng loại cây/nhiệm vụ (dùng cho cả nông sản giữ được).
const LABELS := {
	"beet": "Củ dền", "potato": "Khoai tây", "tomato": "Cà chua",
	"french_beans": "Đậu cove", "pumpkin": "Bí ngô", "carrot": "Cà rốt",
	"onion": "Hành tây", "cauliflower": "Súp lơ", "turnip": "Củ cải",
	"wheat": "Lúa mì", "strawberry": "Dâu tây",
}

const QUESTS := [
	{"id": "clear", "name": "Dọn vườn: nhổ 2 cây cũ", "kind": "remove", "target": 2},
	{"id": "hoe", "name": "Chuẩn bị: cuốc 4 ô đất", "kind": "hoe", "target": 4},
	{"id": "sow", "name": "Gieo hạt: trồng 4 hạt", "kind": "sow", "target": 4},
	{"id": "water", "name": "Tưới 4 ô đất", "kind": "water", "target": 4},
	{"id": "feed", "name": "Cho 3 con vật ăn", "kind": "feed", "target": 3},
	{"id": "cook", "name": "Nấu 1 món trong nhà", "kind": "cook", "target": 1},
]

## Nhiệm vụ chương 2 (M7): hoàn thành qua hệ thống mở rộng thế giới.
const CHAPTER2_QUESTS := [
	{"id": "bridge", "name": "Sửa cây cầu trong rừng (5 gỗ, hai người cùng)"},
	{"id": "garden", "name": "Làm nở vườn hoa bí mật (hai người cùng tưới)"},
	{"id": "dinner", "name": "Bữa tối đôi (cùng ăn món nấu đôi ở bàn ăn)"},
]

const INTRO_LETTER := [
	{"speaker": "Bức thư", "text": "Gửi hai bạn, ta đã đi xa. Vườn cũ trên đồi giờ thuộc về các bạn."},
	{"speaker": "Bức thư", "text": "Hãy dọn vườn, cuốc đất, gieo hạt và tưới nước. Đừng quên đàn vật còn đói."},
	{"speaker": "Bức thư", "text": "Nhà cũ còn chiếc lò sưởi... Mọi thứ nhờ cả hai người cùng nhau nhé."},
]

const FINALE_DIALOGUE := [
	{"speaker": "Anh", "text": "Vườn đã xanh lại rồi... Em nhìn kìa."},
	{"speaker": "Em", "text": "Ừ. Cảm giác như ông nội vẫn ở đây cùng mình."},
	{"speaker": "Anh", "text": "Tối nay ngồi cạnh lò sưởi nhé, kể chuyện về những mùa gặt cũ."},
	{"speaker": "Em", "text": "Đồng ý! Mùa tới ta còn mở rộng vườn, ra rừng và câu cá nữa."},
]

var world
var quest_index := 0
var progress := 0
var chapter := 0
var ch2_index := 0
var finale_running := false

var dialogue_box: CanvasLayer
var quest_label: Control


func _ready() -> void:
	world = get_parent()
	dialogue_box = load("res://story/dialogue_box.gd").new()
	add_child(dialogue_box)
	if not InputMap.has_action("dialogue_next"):
		InputMap.add_action("dialogue_next")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_SPACE
		InputMap.action_add_event("dialogue_next", key)


func setup_hud(label: Control) -> void:
	quest_label = label
	_refresh_hud()


func load_state(saved_chapter: int, saved_quest: int, saved_progress: int, saved_ch2 := 0) -> void:
	chapter = saved_chapter
	if chapter >= 2:
		quest_index = QUESTS.size()
		ch2_index = CHAPTER2_QUESTS.size()
	elif chapter == 1:
		quest_index = QUESTS.size()
		ch2_index = clampi(saved_ch2, 0, CHAPTER2_QUESTS.size())
		if ch2_index >= CHAPTER2_QUESTS.size():
			chapter = 2
	else:
		quest_index = clampi(saved_quest, 0, QUESTS.size() - 1)
		progress = clampi(saved_progress, 0, QUESTS[quest_index]["target"])
	_refresh_hud()


## Nhiệm vụ chương 2 hiện tại có id này không.
func ch2_active(quest_id: String) -> bool:
	return chapter == 1 and ch2_index < CHAPTER2_QUESTS.size() \
			and CHAPTER2_QUESTS[ch2_index]["id"] == quest_id


## Nhiệm vụ chương 2: gọi từ hệ thống mở rộng (cầu, vườn hoa, bữa tối).
func notify2(quest_id: String) -> void:
	if chapter != 1 or ch2_index >= CHAPTER2_QUESTS.size():
		return
	if CHAPTER2_QUESTS[ch2_index]["id"] != quest_id:
		return
	_toast("Hoàn thành: %s" % CHAPTER2_QUESTS[ch2_index]["name"])
	ch2_index += 1
	if ch2_index >= CHAPTER2_QUESTS.size():
		chapter = 2
		_toast("Chương 2 hoàn thành! Thế giới rộng mở — cứ tự do tận hưởng.")
		if world.get("memories") != null:
			world.memories.add("ch2", "Hoàn thành chương 2 — cầu, vườn hoa, bữa tối")
		if world.has_method("save_game"):
			world.save_manager.save_game()
	_refresh_hud()


## Chương mở đầu: bức thư, rồi nhiệm vụ đầu tiên.
func start_intro() -> void:
	dialogue_box.show_dialogue(INTRO_LETTER)
	dialogue_box.dialogue_finished.connect(_after_letter, CONNECT_ONE_SHOT)


func _after_letter() -> void:
	_toast("Nhiệm vụ mới: %s" % QUESTS[quest_index]["name"])
	_refresh_hud()


## Gọi từ gameplay khi người chơi làm hành động đúng loại.
func notify(kind: String, amount := 1) -> void:
	if chapter >= 1 or finale_running:
		return
	if quest_index >= QUESTS.size():
		return
	var quest: Dictionary = QUESTS[quest_index]
	if quest["kind"] != kind:
		return
	progress = mini(progress + amount, int(quest["target"]))
	_refresh_hud()
	if progress >= int(quest["target"]):
		quest_completed()


func quest_completed() -> void:
	var done: Dictionary = QUESTS[quest_index]
	_toast("Hoàn thành: %s" % done["name"])
	progress = 0
	quest_index += 1
	if quest_index >= QUESTS.size():
		_run_finale()
	else:
		_refresh_hud()


func _run_finale() -> void:
	finale_running = true
	_refresh_hud()
	var house = world.get_node_or_null("House")
	if house != null and house.has_method("finish_farmwork"):
		house.finish_farmwork()
	_toast("Chương 1 hoàn thành! Đi vào nhà để bên lò sưởi.")
	_refresh_hud()


## Sự kiện cuối chương: hội thoại A-B rồi cảnh lò sưởi.
func run_finale_dialogue() -> void:
	if finale_running and chapter < 1:
		dialogue_box.show_dialogue(FINALE_DIALOGUE)
		dialogue_box.dialogue_finished.connect(_finale_after_dialogue, CONNECT_ONE_SHOT)


func _finale_after_dialogue() -> void:
	var house = world.get_node_or_null("House")
	if house != null and house.has_method("fireplace_finale"):
		house.fireplace_finale()
	else:
		finish_chapter()


## Gọi từ nhà khi cảnh lò sưởi kết thúc.
func finish_chapter() -> void:
	if chapter < 1:
		chapter = 1
		quest_index = QUESTS.size()
		_toast("Chương 1 kết thúc! Mở ra chương 2: khám phá rừng và hồ.")
		if world.get("memories") != null:
			world.memories.add("ch1", "Hoàn thành chương 1 — bên lò sưởi")
		if world.has_method("save_game"):
			world.save_manager.save_game()
	_refresh_hud()
	chapter_finished.emit()


func _toast(text: String) -> void:
	var couple = world.get_node_or_null("CoupleActions")
	if couple != null and couple.has_method("_show_toast"):
		couple._show_toast(text)
	else:
		print("[Nhiệm vụ] ", text)


func save_data() -> Dictionary:
	return {
		"chapter": chapter,
		"quest_index": quest_index,
		"progress": progress,
		"ch2_index": ch2_index,
	}


func _refresh_hud() -> void:
	if quest_label == null:
		return
	if chapter >= 2:
		quest_label.text = "Câu chuyện đã trọn vẹn — tự do chơi nông trại!"
	elif chapter == 1:
		if ch2_index < CHAPTER2_QUESTS.size():
			quest_label.text = "Chương 2: %s" % CHAPTER2_QUESTS[ch2_index]["name"]
		else:
			quest_label.text = ""
	elif finale_running:
		quest_label.text = "Việc đồng ruộng xong! Hãy vào trong nhà bên lò sưởi cùng nhau."
	elif quest_index >= QUESTS.size():
		quest_label.text = ""
	else:
		var quest: Dictionary = QUESTS[quest_index]
		quest_label.text = "%s (%d/%d)" % [quest["name"], progress, quest["target"]]
