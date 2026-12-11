extends Node2D

const BarnScript := preload("res://world/farm_barn.gd")
const PLACEMENTS := [
	{"id": "chuong_ga", "species": "chicken", "pos": Vector2(120, 730)},
	{"id": "chuong_heo", "species": "pig", "pos": Vector2(250, 730)},
	{"id": "chuong_bo", "species": "cow", "pos": Vector2(500, 730)},
	{"id": "chuong_de", "species": "goat", "pos": Vector2(780, 730)},
]


func _ready() -> void:
	z_index = 1
	for entry in PLACEMENTS:
		var barn := BarnScript.new()
		barn.name = str(entry["id"]).capitalize()
		barn.barn_id = str(entry["id"])
		barn.species = str(entry["species"])
		barn.position = entry["pos"]
		add_child(barn)
