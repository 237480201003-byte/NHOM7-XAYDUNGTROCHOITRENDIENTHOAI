extends Node

func _ready() -> void:
	var world: Node = load("res://world/world.tscn").instantiate()
	add_child(world)
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("C:/Users/ASUS/AppData/Local/Temp/shot_farm2.png")
	print("animals=", world.animals.size())
	var p1: Node2D = world.coop.p1
	p1.global_position = Vector2(472, 398)
	await get_tree().create_timer(0.2).timeout
	Input.action_press("p1_up")
	await get_tree().create_timer(1.0).timeout
	Input.action_release("p1_up")
	await get_tree().create_timer(0.3).timeout
	print("after walk-in p1=", p1.global_position, " p2=", world.coop.p2.global_position)
	img = get_viewport().get_texture().get_image()
	img.save_png("C:/Users/ASUS/AppData/Local/Temp/shot_walkin.png")
	p1.global_position = Vector2(2060, 285)
	await get_tree().create_timer(0.2).timeout
	Input.action_press("p1_down")
	await get_tree().create_timer(0.6).timeout
	Input.action_release("p1_down")
	await get_tree().create_timer(0.3).timeout
	print("after walk-out p1=", p1.global_position, " p2=", world.coop.p2.global_position)
	img = get_viewport().get_texture().get_image()
	img.save_png("C:/Users/ASUS/AppData/Local/Temp/shot_walkout.png")
	get_tree().quit()
