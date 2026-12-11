extends Node2D

## Trái tim bay lên khi tình cảm tăng, dùng sprite fx_heart thay vì vẽ code.

const HEART_TEX := preload("res://farm_pixel/effects/fx_heart.png")
const LIFETIME := 1.6

var _frames: SpriteFrames

func _ready() -> void:
	z_index = 3
	_frames = SpriteFrames.new()
	_frames.remove_animation("default")
	_frames.add_animation("pulse")
	_frames.set_animation_speed("pulse", 10.0)
	_frames.set_animation_loop("pulse", false)
	for i in range(int(HEART_TEX.get_width()) / 24):
		var at := AtlasTexture.new()
		at.atlas = HEART_TEX
		at.region = Rect2(i * 24, 0, 24, 24)
		_frames.add_frame("pulse", at)

func spawn(pos: Vector2) -> void:
	var heart := AnimatedSprite2D.new()
	heart.sprite_frames = _frames
	heart.animation = &"pulse"
	heart.position = pos
	add_child(heart)
	heart.play()
	var tw := heart.create_tween()
	tw.set_parallel(true)
	tw.tween_property(heart, "position:y", pos.y - 26.0, LIFETIME)
	tw.tween_property(heart, "position:x", pos.x + randf_range(-6.0, 6.0), LIFETIME)
	tw.tween_property(heart, "modulate:a", 0.0, LIFETIME * 0.5).set_delay(LIFETIME * 0.5)
	tw.finished.connect(heart.queue_free)
