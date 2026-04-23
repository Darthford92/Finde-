extends Node2D

var tree_texture: Texture2D
var sprite_pool = []
var POOL_SIZE = 50
var camera_x = 0.0

var width = 1024
var height = 600
var road_width = 1700
var seg = 175
var cam = 0.8
var lines = []
var pos = 0.0
var num
var speed = 0.0
var max_road_speed = 8000.0
var cam_x_offset = 0.0
var horizon_screen_y = 300.0


func _ready():
	width = int(get_viewport_rect().size.x)
	height = int(get_viewport_rect().size.y)
	horizon_screen_y = height * 0.57
	get_viewport().size_changed.connect(_on_viewport_size_changed)

	# Limpiar sprites viejos del TreePool
	for child in get_node("../TreePool").get_children():
		child.queue_free()

	var bg = get_node("Background")
	bg.z_index = -1
	bg.centered = false

	for i in range(1600):
		lines.append({
			"x": 0, "y": 0, "z": 0,
			"X": 0, "Y": 0, "W": 0,
			"scale": 0, "curve": 0,
			"sprite": "", "sprite_x": 0.0
		})
		lines[i]["z"] = i * seg

		if i > 10 and i < 600:
			lines[i]["curve"] = 6.0
		if i > 800 and i < 1200:
			lines[i]["curve"] = -0.7
		if i > 1200:
			lines[i]["curve"] = 0.2
		if i > 750:
			lines[i]["y"] = sin(i / 30.0 - 25) * 1500

	num = lines.size()

	tree_texture = load("res://assets/Tree1.png")
	var shared_frames = SpriteFrames.new()
	shared_frames.add_animation("default")
	shared_frames.add_frame("default", tree_texture)

	get_node("../TreePool").z_index = 10

	for i in range(POOL_SIZE):
		var sp = AnimatedSprite2D.new()
		sp.sprite_frames = shared_frames
		sp.centered = true
		sp.visible = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		get_node("../TreePool").add_child(sp)
		sprite_pool.append(sp)

	# En _ready(), esto define CUÁNDO y DÓNDE aparece cada árbol:
	for i in range(num):
		if i % 30 == 0:          # cada 20 segmentos → árbol derecha
			lines[i]["sprite"] = "tree"
			lines[i]["sprite_x"] = randf_range(1.0, 2.0)   # derecha, posición aleatoria
		if i % 30 == 10:         # 10 segmentos después → árbol izquierda  
			lines[i]["sprite"] = "tree"
			lines[i]["sprite_x"] = randf_range(-3.0, -5.0) # izquierda, posición aleatoria


func _update_sprites():
	var startPos = int(pos / seg) % num
	var cam_h = 1800 + lines[startPos]["y"]
	var x = 0.0
	var dx = 0.0
	var pool_index = 0
	var sprite_maxy = float(height)  # 👈 igual que en _draw()

	for sp in sprite_pool:
		sp.visible = false

	for n in range(startPos, startPos + 800):
		if pool_index >= POOL_SIZE:
			break

		var curr = lines[n % num]
		var l = line(curr, -x + camera_x / 100.0, cam_h, pos)
		x += dx
		dx += l["curve"]

		# Actualizar maxy igual que en _draw()
		if l["Y"] >= sprite_maxy:
			if abs(curr["y"]) < 100:
				# Este segmento está tapado por una colina, ocultar árbol si lo hay
				if curr["sprite"] != "":
					continue
		if l["Y"] > 0:
			sprite_maxy = l["Y"]

		if curr["sprite"] == "":
			continue

		if l["Y"] < 0 or l["Y"] > height:
			continue

		var obj_scale = l["scale"] * 8000.0
		var obj_x = l["X"] + l["W"] * curr["sprite_x"]
		var obj_y = l["Y"]

		var sp = sprite_pool[pool_index]
		sp.visible = true
		sp.position = Vector2(obj_x, obj_y)
		sp.scale = Vector2(obj_scale, obj_scale)
		sp.z_index = int(1000 - (n - startPos))
		sp.play("default")
		pool_index += 1

	cam_x_offset = x  # 👈 sincronizar con _draw()


func _on_viewport_size_changed():
	width = int(get_viewport_rect().size.x)
	height = int(get_viewport_rect().size.y)
	horizon_screen_y = height * 0.57


func _process(delta):
	pos += speed * delta
	pos = fmod(pos, float(num * seg))
	_update_background()
	_update_sprites()
	queue_redraw()


func _update_background():
	var bg = get_node("Background")
	var bg_texture_width = float(bg.texture.get_width())
	var bg_texture_height = float(bg.texture.get_height())

	var horizon_y = float(height) * 0.57
	var scale_x = (float(width) * 1.5) / bg_texture_width
	var scale_y = horizon_y / bg_texture_height
	bg.scale = Vector2(scale_x, scale_y)
	bg.centered = false

	var scaled_width = bg_texture_width * scale_x
	var scaled_height = bg_texture_height * scale_y
	var max_offset = (scaled_width - float(width)) / 2.0
	var raw_offset = -cam_x_offset * 0.05
	var clamped_offset = clamp(raw_offset, -max_offset, max_offset)

	bg.position = Vector2(
		clamped_offset - max_offset,
		horizon_y - scaled_height
	)


func line(line_data, cam_x, cam_y, cam_z):
	var l = line_data.duplicate()
	var dz = l["z"] - cam_z
	if dz <= 0.0001:
		dz = 0.0001
	l["scale"] = cam / dz
	l["X"] = (1 + l["scale"] * (l["x"] - cam_x)) * width / 2.0
	l["Y"] = (1 - l["scale"] * (l["y"] - cam_y)) * height / 2.0
	l["W"] = l["scale"] * road_width * width / 2.0
	return l


func drawRoad(col, x1, y1, w1, x2, y2, w2):
	if y2 >= y1:
		return
	if abs(y1 - y2) < 1:
		return
	var points = PackedVector2Array([
		Vector2(int(x1 - w1), int(y1)),
		Vector2(int(x2 - w2), int(y2)),
		Vector2(int(x2 + w2), int(y2)),
		Vector2(int(x1 + w1), int(y1))
	])
	draw_polygon(points, [col, col, col, col])


func _draw():
	var startPos = int(pos / seg) % num
	var cam_h = 1800 + lines[startPos]["y"]
	var x = 0.0
	var dx = 0.0
	var maxy = float(height)
	var prev_line = null
	var first_visible = true

	for n in range(startPos, startPos + 800):
		var curr = lines[n % num]
		var l = line(curr, -x + camera_x / 100.0, cam_h, pos)
		x += dx
		dx += l["curve"]

		if l["Y"] >= maxy:
			if abs(curr["y"]) < 100:
				continue
		if l["Y"] > 0:
			maxy = l["Y"]

		if first_visible:
			horizon_screen_y = l["Y"]
			first_visible = false

		if prev_line != null:
			var alt    = (n % 2) < 1
			var altRoad = (n % 2) < 1
			var altLine = (n % 6) < 3

			var grass  = Color(0.0,   0.118, 0.016, 1.0) if alt     else Color(0.0,   0.118, 0.016, 1.0)
			var rumble = Color(0.333, 0.227, 0.302, 1.0) if alt     else Color(0.333, 0.227, 0.302, 1.0)
			var road   = Color(0.114, 0.082, 0.169, 1.0) if altRoad else Color(0.114, 0.082, 0.169, 1.0)
			var lane1  = Color(1.00,  1.00,  1.00)       if altLine else Color(0.40,  0.40,  0.40)
			var lane2  = Color(0.718, 0.478, 0.0,   1.0) if altLine else Color(0.718, 0.478, 0.0,   1.0)
			var center = Color(0.631, 0.518, 0.851, 1.0) if altLine else Color(0.114, 0.082, 0.169, 1.0)

			drawRoad(grass,  width/2.0,     prev_line["Y"], width,               width/2.0, l["Y"], width)
			drawRoad(rumble, prev_line["X"], prev_line["Y"], prev_line["W"]*1.03, l["X"],    l["Y"], l["W"]*1.03)
			drawRoad(road,   prev_line["X"], prev_line["Y"], prev_line["W"]*1.00, l["X"],    l["Y"], l["W"]*1.00)
			drawRoad(lane1,  prev_line["X"], prev_line["Y"], prev_line["W"]*0.38, l["X"],    l["Y"], l["W"]*0.38)
			drawRoad(road,   prev_line["X"], prev_line["Y"], prev_line["W"]*0.35, l["X"],    l["Y"], l["W"]*0.35)
			drawRoad(lane2,  prev_line["X"], prev_line["Y"], prev_line["W"]*0.67, l["X"],    l["Y"], l["W"]*0.67)
			drawRoad(road,   prev_line["X"], prev_line["Y"], prev_line["W"]*0.65, l["X"],    l["Y"], l["W"]*0.65)
			drawRoad(center, prev_line["X"], prev_line["Y"], prev_line["W"]*0.01, l["X"],    l["Y"], l["W"]*0.01)

		prev_line = l

	cam_x_offset = x
