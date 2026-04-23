extends Node2D

var max_lateral_speed = 800.0
var current_speed = 0.0
var acceleration = 400.0
var friction = 600.0
var brake_force = 800.0
var center_x = 0.0
var road_speed = 0.0
var max_road_speed = 8000.0
var road_acceleration = 3000.0
var road_friction = 4000.0
var road_brake = 6000.0
var road
var on_grass = false
var grass_friction = 2000.0

func _ready():
	center_x = get_viewport_rect().size.x / 2.0
	position = Vector2(center_x, get_viewport_rect().size.y * 0.85)
	road = get_node("../Road")

func _process(delta):
	var input = 0.0
	if Input.is_action_pressed("ui_left"):
		input = -1.0
	elif Input.is_action_pressed("ui_right"):
		input = 1.0

	var startPos = int(road.pos / road.seg) % road.num
	var road_center_x = road.lines[startPos]["X"]
	var road_half_width = road.lines[startPos]["W"]

	# Solo detectar pasto si el camino ya se calculó
	if road_half_width > 0:
		var distance_from_road = abs(position.x - road_center_x)
		on_grass = distance_from_road > road_half_width
	else:
		on_grass = false

	var current_curve = road.lines[startPos]["curve"]
	var current_friction = grass_friction if on_grass else friction
	var current_brake_f = grass_friction if on_grass else brake_force

	if Input.is_action_pressed("ui_down"):
		current_speed = move_toward(current_speed, 0.0, current_brake_f * delta)
		road_speed = move_toward(road_speed, 0.0, road_brake * delta)
	elif Input.is_action_pressed("ui_up"):
		if on_grass:
			road_speed = move_toward(road_speed, max_road_speed * 0.3, road_acceleration * 0.2 * delta)
			current_speed = move_toward(current_speed, max_lateral_speed * input * 0.3, acceleration * 0.2 * delta)
		else:
			current_speed = move_toward(current_speed, max_lateral_speed * input, acceleration * delta)
			road_speed = move_toward(road_speed, max_road_speed, road_acceleration * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, current_friction * delta)
		road_speed = move_toward(road_speed, 0.0, road_friction * delta)

	var speed_factor = road_speed / road.max_road_speed
	position.x -= current_curve * speed_factor * delta * 50.0
	position.x += current_speed * delta

	road.speed = road_speed

	var offset = position.x - center_x
	road.camera_x = lerp(road.camera_x, offset * 0.5, delta * 2.0)

	_update_sprite()

func _update_sprite():
	var sprite = $Car_Sprite
	var offset = position.x - center_x
	if current_speed < -30:
		if offset < -100:
			sprite.play("turn_left_hard")
		else:
			sprite.play("turn_left_soft")
	elif current_speed > 30:
		if offset > 100:
			sprite.play("turn_right_hard")
		else:
			sprite.play("turn_right_soft")
	elif offset < -30:
		sprite.play("turn_right_soft")
	elif offset > 30:
		sprite.play("turn_left_soft")
	else:
		sprite.play("idle")
