extends "res://addons/fake_windows/runtime/fake_window_scene.gd"
## Quiet night: gradient sky, twinkling stars, drifting moon, occasional
## shooting stars and a low silhouette of trees on the horizon.

const STAR_COUNT := 80
const SHOOTING_STAR_INTERVAL_RANGE := Vector2(4.0, 12.0)

var _stars_root: Control
var _stars: Array = []
var _moon: ColorRect
var _next_shooter: float = 5.0
var _shooter_t: float = 0.0


func _build() -> void:
	var sky := _gradient([
		Color(0.02, 0.02, 0.07),
		Color(0.05, 0.05, 0.12),
		Color(0.08, 0.08, 0.18),
	])
	sky.size = Vector2(view_size) * 1.3
	sky.position = -Vector2(view_size) * 0.15
	add_layer(sky, 0.04)

	# Stars layer (twinkle handled in _process).
	_stars_root = Control.new()
	_stars_root.size = Vector2(view_size) * 1.3
	for i in STAR_COUNT:
		var star := ColorRect.new()
		var s := randf_range(1.5, 3.0)
		star.size = Vector2(s, s)
		star.position = Vector2(
			randf_range(0, _stars_root.size.x),
			randf_range(0, _stars_root.size.y * 0.7)
		)
		var base := randf_range(0.4, 1.0)
		star.color = Color(1, 1, randf_range(0.85, 1.0), base)
		_stars_root.add_child(star)
		_stars.append({
			"node": star,
			"phase": randf() * TAU,
			"speed": randf_range(0.8, 2.5),
			"base": base,
		})
	add_layer(_stars_root, 0.08)

	# Moon (slow parallax, big visual anchor).
	_moon = ColorRect.new()
	_moon.size = Vector2(70, 70)
	_moon.color = Color(0.95, 0.96, 0.85, 1.0)
	_moon.position = Vector2(view_size.x * 0.7, view_size.y * 0.18)
	add_layer(_moon, 0.12)

	# Tree-line silhouette.
	var trees := _tree_line()
	trees.size = Vector2(view_size) * 1.5
	trees.position = Vector2(-view_size.x * 0.25, view_size.y * 0.7)
	add_layer(trees, 0.55)


func _process(delta: float) -> void:
	# Twinkle.
	for s in _stars:
		s["phase"] += delta * s["speed"]
		var a: float = s["base"] * (0.6 + 0.4 * sin(s["phase"]))
		(s["node"] as ColorRect).color.a = clamp(a, 0.0, 1.0)

	# Slow moon drift.
	_moon.position.x += delta * 1.5

	# Shooting stars.
	_shooter_t += delta
	if _shooter_t >= _next_shooter:
		_shooter_t = 0.0
		_next_shooter = randf_range(SHOOTING_STAR_INTERVAL_RANGE.x, SHOOTING_STAR_INTERVAL_RANGE.y)
		_spawn_shooting_star()


func _spawn_shooting_star() -> void:
	var streak := ColorRect.new()
	streak.size = Vector2(60, 2)
	streak.color = Color(1, 1, 1, 0.0)
	streak.position = Vector2(
		randf_range(0, view_size.x * 0.6),
		randf_range(0, view_size.y * 0.4)
	)
	streak.rotation = deg_to_rad(randf_range(15, 35))
	add_child(streak)
	var travel := Vector2(220, 80).rotated(streak.rotation)
	var tween := create_tween()
	tween.tween_property(streak, "color:a", 1.0, 0.08)
	tween.parallel().tween_property(
		streak, "position", streak.position + travel, 0.5
	)
	tween.tween_property(streak, "color:a", 0.0, 0.2)
	tween.tween_callback(streak.queue_free)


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


func _tree_line() -> Control:
	var root := Control.new()
	var x: float = 0.0
	while x < view_size.x * 1.5:
		var w := randf_range(30, 70)
		var h := randf_range(40, 80)
		var tri := Polygon2D.new()
		tri.polygon = PackedVector2Array([
			Vector2(0, 0),
			Vector2(w * 0.5, -h),
			Vector2(w, 0),
		])
		tri.color = Color(0.02, 0.04, 0.06)
		tri.position = Vector2(x, 0)
		root.add_child(tri)
		x += w * 0.7
	return root
