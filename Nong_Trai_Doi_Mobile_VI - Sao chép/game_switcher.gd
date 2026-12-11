extends Node

## Autoload: cấu hình độ phân giải và phím F10 (về màn hình chính).
const SEASONS_SCENE := "res://game.tscn"
const SEASONS_RESOLUTION := Vector2i(640, 360)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		open_seasons()

## Quay về màn hình chính (title screen) của game.
func open_seasons() -> void:
	get_tree().paused = false
	var window := get_window()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_size = SEASONS_RESOLUTION
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	SoundHandler.can_play = true
	SoundHandler.play_music()
	get_tree().change_scene_to_file(SEASONS_SCENE)
