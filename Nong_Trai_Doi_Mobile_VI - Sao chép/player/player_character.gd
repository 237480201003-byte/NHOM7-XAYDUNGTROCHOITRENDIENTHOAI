extends CharacterBody2D

#Variables for controlling player movement
var input_vector = Vector2.ZERO
const speed : float = 80.0

#Variables for local co-op (player 1 uses WASD only while co-op is active)
var player_id : int = 1
var coop_active : bool = false
var facing : Vector2 = Vector2.DOWN
## Bị khóa điều khiển khi đang chạy hoạt ảnh tương tác đôi (ôm, vẫy tay...)
var action_locked : bool = false

#variables for controlling player animations
@onready var anim : AnimatedSprite2D = $AnimatedSprite2D
var direction : String = "down"




func _ready():
	add_to_group("players")
	anim.play("down_idle")

#player physics
func _physics_process(_delta):
	move_player()
	move_and_slide()
	update_animation()



#----- ACTIONS -----
#--------------------
func move_player():
	var act_left := "ui_left"
	var act_right := "ui_right"
	var act_up := "ui_up"
	var act_down := "ui_down"
	if player_id == 2:
		act_left = "p2_left"
		act_right = "p2_right"
		act_up = "p2_up"
		act_down = "p2_down"
	elif coop_active:
		act_left = "p1_left"
		act_right = "p1_right"
		act_up = "p1_up"
		act_down = "p1_down"
	input_vector.x = Input.get_action_strength(act_right) - Input.get_action_strength(act_left)
	input_vector.y = Input.get_action_strength(act_down) - Input.get_action_strength(act_up)
	input_vector = input_vector.normalized()
	if action_locked:
		input_vector = Vector2.ZERO
	if input_vector != Vector2.ZERO:
		if absf(input_vector.x) > absf(input_vector.y):
			facing = Vector2(signf(input_vector.x), 0.0)
		else:
			facing = Vector2(0.0, signf(input_vector.y))
	if input_vector != Vector2.ZERO:
		velocity = input_vector * speed
	else:
		velocity = Vector2.ZERO


#----- ANIMATIONS -----
#----------------------

## Chọn hoạt ảnh theo hướng đang nhìn; đứng yên hoặc bị tường chặn thì dùng idle
func update_animation():
	if facing.x < 0:
		direction = "left"
	elif facing.x > 0:
		direction = "right"
	elif facing.y < 0:
		direction = "up"
	else:
		direction = "down"
	if get_real_velocity().length() > 5.0:
		anim.play("walk_" + direction)
	else:
		anim.play(direction + "_idle")
