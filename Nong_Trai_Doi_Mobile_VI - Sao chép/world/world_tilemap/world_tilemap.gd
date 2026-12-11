extends TileMap

## The TileMap for our main level where the farm exist

## For access by name to the different layers. Should be kept
## up to date if modifying the layers / their order in the inspector!
enum LAYERS {
	soil_data,
	dirt,
	ground,
	crops,
	obstacles,
	tile_selector
}

const DEFAULT_SELECTOR_POS := Vector2i(-1000, -1000)

## Source id của tile đất khô và đất ướt trong world_map_tileset.tres
const DIRT_SOURCE_ID: int = 4
const WET_DIRT_SOURCE_ID: int = 3
## Cho phép gieo trực tiếp trên nền đất trồng được. Ô đất sẽ tự cuốc khi gieo.
const AUTO_TILL_ON_PLANT: bool = true

@export var tile_selector_source_id: int = 5

# Public variables
""
## Dictionary of node references to the crops existing on the TileMap.
var crop_instances: Dictionary
## Dictionary of node references to the SoilData nodes on the TileMap.
var soildata_instances: Dictionary
## Tên loại cây (id trong CropsPreloader) đã gieo ở mỗi ô, dùng khi thu
## hoạch và lưu game.
var crop_ids: Dictionary
# Note: Erasing elements while iterating over dictionaries is not supported and
# will result in unpredictable behavior. https://docs.godotengine.org/en/stable/classes/class_dictionary.html

# Private variables

## Cursor position
var _selector_pos : Vector2i = DEFAULT_SELECTOR_POS
## Packed SoilData scene
var _packed_soil: PackedScene = preload("res://world/world_tilemap/soil_data.tscn")

@onready var crop_scenes: ResourcePreloader = get_node("/root/CropsPreloader")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_setup_soil_data()

# Public methods

## Place a crop tile to the TileMap at the given coordinates. Will place beet by
## default if no id specified. Only allowed on tilled soil.
func add_crop(coords: Vector2i, crop_name: StringName) -> void:
	if not crop_scenes.has_resource(crop_name):
		push_warning("Invalid name ('%s') for the crop. \
			Does not exist in the crops Autoload." % crop_name)
		return
	elif not _can_place_crop(coords):
		# push_warning("Invalid tile (%s) for crop placement." % coords)
		return
	else:
		# Gieo hạt là thao tác chính trên mobile, nên tự chuẩn bị luống đất
		# nếu người chơi chưa cuốc ô này trước đó.
		if AUTO_TILL_ON_PLANT and not is_tilled(coords):
			if not till(coords):
				return
		if not is_tilled(coords):
			return
		# Add the crop to the scene as a child of the TileMap
		var new_crop: Crop = CropsPreloader.get_resource(crop_name).instantiate()
		new_crop.position = map_to_local(coords)
		add_child(new_crop)
		new_crop.owner = self # self is the TileMap
		# Add the crop to the dictionary for presence lookup.
		crop_instances[coords] = new_crop
		crop_ids[coords] = crop_name
		#print_debug(crop_instances)
		

## Removes a crop from the tilemap and the crop scene from the Tree.
func remove_crop(coords: Vector2i) -> void:
	if crop_instances.has(coords):
		# Remove the crop from the ScenesTree
		crop_instances[coords].queue_free()
		# And then remove it from the dictionary
		crop_instances.erase(coords)
		crop_ids.erase(coords)

## Cuốc đất ở ô chỉ định. Chỉ cuốc được trên nền đất có thể trồng
## (custom data "can_place") và chưa có cây. Trả về true nếu thành công.
func till(coords: Vector2i) -> bool:
	if not _can_place_crop(coords) or not soildata_instances.has(coords):
		return false
	var soildata: SoilData = soildata_instances[coords]
	if soildata.tilled:
		return false
	soildata.tilled = true
	refresh_soil_tile(coords)
	return true

## Tưới nước ở ô chỉ định. Chỉ tưới được đất đã cuốc. Trả về true nếu thành công.
func water(coords: Vector2i) -> bool:
	if not soildata_instances.has(coords):
		return false
	var soildata: SoilData = soildata_instances[coords]
	if not soildata.tilled:
		return false
	soildata.watered = true
	refresh_soil_tile(coords)
	return true

## Thu hoạch cây chín ở ô chỉ định. Trả về id loại cây nếu thu được,
## ngược lại trả về chuỗi rỗng. Người gọi chịu trách nhiệm cộng kho.
func harvest_crop(coords: Vector2i) -> StringName:
	if not crop_instances.has(coords):
		return &""
	var crop: Crop = crop_instances[coords]
	if not crop.is_mature():
		return &""
	var crop_id: StringName = crop_ids.get(coords, &"")
	remove_crop(coords)
	return crop_id

## Cập nhật tile đất (khô / ướt) theo trạng thái SoilData của ô.
func refresh_soil_tile(coords: Vector2i) -> void:
	if not soildata_instances.has(coords):
		return
	var soildata: SoilData = soildata_instances[coords]
	if not soildata.tilled:
		erase_cell(LAYERS.dirt, coords)
	elif soildata.watered:
		set_cell(LAYERS.dirt, coords, WET_DIRT_SOURCE_ID, Vector2i(0, 0))
	else:
		set_cell(LAYERS.dirt, coords, DIRT_SOURCE_ID, Vector2i(0, 0))

## Ô đã được cuốc hay chưa.
func is_tilled(coords: Vector2i) -> bool:
	return soildata_instances.has(coords) and soildata_instances[coords].tilled

## Returns a reference to the crop Scene at the given coordinates if it exists,
## otherwise returns null. YOU SHOULD NOT USE THE REFERENCE TO DELETE THE SCENE
func get_crop(coords: Vector2i) -> Crop:
	if crop_instances.has(coords):
		return crop_instances[coords]
	else:
		return null

## Move the tile selector (square cursor) to the given coordinate.
func set_tile_selector(coords: Vector2i) -> void:
	if coords == _selector_pos:
		return
	elif _can_place_crop(coords):
		set_cell(LAYERS.tile_selector, coords, tile_selector_source_id, Vector2i(0,0))
		erase_cell(LAYERS.tile_selector, _selector_pos)
		_selector_pos = coords
	else:
		set_cell(LAYERS.tile_selector, coords, tile_selector_source_id, Vector2i(0,1))
		erase_cell(LAYERS.tile_selector, _selector_pos)
		_selector_pos = coords
#		erase_cell(LAYERS.tile_selector, _selector_pos)
#		_selector_pos = Vector2i(-100, -100)

## Edit the tileset (tilemap?) to change the season visually.
func set_season_tileset() -> void:
	pass

# Private methods

## Check if a given cell at a certain layer has a tile in it. Return true if
## the cell is empty. 
func _is_cell_empty(layer: LAYERS, coords: Vector2i) -> bool:
	if layer == LAYERS.crops:
		return !crop_instances.has(coords)
	else:
		return get_cell_tile_data(layer, coords) == null

## Check if given coordinates on the tilemap are a valid space to place a crop.
## Should have no obstacle, no crop already in place, and the "can_place"
## custom data for the tile on the ground layer.
func _can_place_crop(coords: Vector2i) -> bool:
	if (
		_is_cell_empty(LAYERS.obstacles, coords)
		and _is_cell_empty(LAYERS.crops, coords)
	):
		var ground_cell_data: TileData = get_cell_tile_data(LAYERS.ground, coords)
		if ground_cell_data and ground_cell_data.get_custom_data("can_place"):
			return true
	return false

func _setup_soil_data() -> void:
	var used_rect: Rect2i = get_used_rect()
	for x in range(used_rect.position[0], used_rect.end[0]):
		for y in range(used_rect.position[1], used_rect.end[1]):
			# Add the SoilData to the scene as a child of the TileMap
			var coords := Vector2i(x,y)
			if _can_place_crop(coords):
				var new_soildata: SoilData = _packed_soil.instantiate()
				new_soildata.position = map_to_local(coords)
				add_child(new_soildata)
				new_soildata.owner = self # self is the TileMap
				# Add the SoilData to the dictionary for quick lookup.
				soildata_instances[coords] = new_soildata
	# print_debug(soildata_instances)

	
