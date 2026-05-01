extends "res://addons/fake_windows/runtime/fake_window_scene.gd"
## Bright sunny day with rolling hills, a sun, and slowly drifting puffy
## clouds. Strong parallax on the foreground hill sells the illusion that
## the viewer is moving past a real outside.

const CLOUD_COUNT := 7
const BIRD_COUNT := 4

var _birds: Array = []


func _build() -> void:
	# Sky.
	var sky := _gradient([
		Color(0.45, 0.75, 1.0),
		Color(0.75, 0.9, 1.0),
		Color(0.95, 0.96, 0.92),
	])
	sky.size = Vector2(view_size) * 1.3
	sky.position = -Vector2(view_size) * 0.15
	add_layer(sky, 0.05)

	# Sun + halo.
	var sun_root := Control.new()
	sun_root.size = Vector2(view_size) * 1.3
	var halo := ColorRect.new()
	halo.size = Vector2(180, 180)
	halo.color = Color(1.0, 0.95, 0.7, 0.35)
	halo.position = Vector2(view_size.x * 0.65, view_size.y * 0.10)
	sun_root.add_child(halo)
	var sun := ColorRect.new()
	sun.size = Vector2(60, 60)
	sun.color = Color(1.0, 0.97, 0.85, 1.0)
	sun.position = halo.position + Vector2(60, 60)
	sun_root.add_child(sun)
	add_layer(sun_root, 0.10)

	# Far hills.
	var far_hills := _hills(Color(0.55, 0.7, 0.55), 6, 30, 60)
	far_hills.size = Vector2(view_size) * 1.4
	far_hills.position = Vector2(-view_size.x * 0.2, view_size.y * 0.55)
	add_layer(far_hills, 0.20)

	# Mid hills.
	var mid_hills := _hills(Color(0.35, 0.55, 0.35), 5, 50, 90)
	mid_hills.size = Vector2(view_size) * 1.5
	mid_hills.position = Vector2(-view_size.x * 0.25, view_size.y * 0.65)
	add_layer(mid_hills, 0.40)

	# Near grass.
	var grass := ColorRect.new()
	grass.size = Vector2(view_size.x * 1.6, view_size.y * 0.4)
	grass.color = Color(0.2, 0.4, 0.22)
	grass.position = Vector2(-view_size.x * 0.3, view_size.y * 0.78)
	add_layer(grass, 0.65)

	# Clouds.
	for i in CLOUD_COUNT:
		var cloud := _cloud()
		cloud.position = Vector2(
			randf_range(-100, view_size.x + 100),
			randf_range(view_size.y * 0.05, view_size.y * 0.45)
		)
		add_layer(cloud, randf_range(0.12, 0.22))
		var tween := cloud.create_tween().set_loops()
		var travel := view_size.x + 300
		tween.tween_property(
			cloud, "position:x",
			cloud.position.x + travel,
			randf_range(40.0, 90.0)
		).from(cloud.position.x - 200)

	# Birds — distant V-shapes that swoop across the sky.
	for i in BIRD_COUNT:
		var bird := Polygon2D.new()
		bird.polygon = PackedVector2Array([
			Vector2(-8, 0), Vector2(-3, -3), Vector2(0, 0),
			Vector2(3, -3), Vector2(8, 0), Vector2(0, 2),
		])
		bird.color = Color(0.05, 0.08, 0.15, 0.7)
		bird.position = Vector2(
			randf_range(-50, view_size.x),
			randf_range(view_size.y * 0.1, view_size.y * 0.35)
		)
		add_child(bird)
		_birds.append({
			"node": bird,
			"speed": randf_range(20.0, 40.0),
			"phase": randf() * TAU,
			"amplitude": randf_range(4.0, 10.0),
			"base_y": bird.position.y,
		})


func _process(delta: float) -> void:
	for b in _birds:
		var node: Polygon2D = b["node"]
		node.position.x += b["speed"] * delta
		b["phase"] += delta * 1.5
		node.position.y = b["base_y"] + sin(b["phase"]) * b["amplitude"]
		if node.position.x > view_size.x + 50:
			node.position.x = -50
			b["base_y"] = randf_range(view_size.y * 0.1, view_size.y * 0.35)


# --------------------------------------------------------------- helpers --

func _gradient(colors: Array) -> TextureRect:
	var grad := Gradient.new()
	grad.colors = PackedColorArray(colors)
	var stops := PackedFloat32Array()
	for i in colors.size():
		stops.append(float(i) / max(1, colors.size() - 1))
	grad.offsets = stops
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 256
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	return rect


func _hills(color: Color, count: int, min_h: int, max_h: int) -> Control:
	var root := Control.new()
	var width := view_size.x * 1.4
	var step := width / count
	var x: float = 0.0
	for i in count + 1:
		var hill := ColorRect.new()
		var size_x := step * randf_range(1.2, 1.7)
		var h := randf_range(min_h, max_h)
		hill.size = Vector2(size_x, h)
		hill.color = color
		hill.position = Vector2(x - size_x * 0.3, -h * 0.5)
		root.add_child(hill)
		x += step
	return root


func _cloud() -> Control:
	var c := Control.new()
	var puffs := randi_range(3, 5)
	for i in puffs:
		var p := ColorRect.new()
		var w := randf_range(60, 120)
		var h := randf_range(20, 40)
		p.size = Vector2(w, h)
		p.color = Color(1, 1, 1, randf_range(0.7, 0.95))
		p.position = Vector2(i * w * 0.5, randf_range(-h * 0.3, h * 0.3))
		c.add_child(p)
	return c
