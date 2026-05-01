extends "res://addons/fake_windows/runtime/fake_window_scene.gd"
## Rainy night-city window: gradient sky, distant skyline silhouette,
## drifting clouds, occasional lightning, and rain droplets sliding down
## the glass. The user's original RainWindow logic, modernised and split
## into parallax layers.

const DROP_COUNT := 70
const STAR_COUNT := 25

var _drops: Array = []
var _trails: Array = []
var _lightning: ColorRect
var _lightning_t: float = 0.0
var _lightning_next: float = 6.0
var _fog: ColorRect


func _build() -> void:
	# --- Sky gradient (deepest layer, tiny parallax) ----------------------
	var sky := _gradient_rect([
		Color(0.04, 0.05, 0.09),
		Color(0.10, 0.10, 0.18),
		Color(0.18, 0.16, 0.22),
	])
	sky.size = Vector2(view_size) * 1.4
	sky.position = -Vector2(view_size) * 0.2
	add_layer(sky, 0.05)

	# --- Stars peeking through clouds -------------------------------------
	var stars := Control.new()
	stars.size = Vector2(view_size) * 1.4
	for i in STAR_COUNT:
		var star := ColorRect.new()
		star.size = Vector2(2, 2)
		star.color = Color(1, 1, 1, randf_range(0.2, 0.6))
		star.position = Vector2(
			randf_range(0, stars.size.x),
			randf_range(0, stars.size.y * 0.5)
		)
		stars.add_child(star)
	add_layer(stars, 0.08)

	# --- Far city silhouette ---------------------------------------------
	var far_city := _silhouette(Color(0.06, 0.08, 0.12), 18, 30, 70)
	far_city.size = Vector2(view_size) * 1.4
	far_city.position = Vector2(-view_size.x * 0.2, view_size.y * 0.45)
	add_layer(far_city, 0.20)

	# --- Near city silhouette with lit windows ---------------------------
	var near_city := _silhouette(Color(0.02, 0.03, 0.05), 12, 60, 130, true)
	near_city.size = Vector2(view_size) * 1.5
	near_city.position = Vector2(-view_size.x * 0.25, view_size.y * 0.55)
	add_layer(near_city, 0.45)

	# --- Drifting cloud band ---------------------------------------------
	var clouds := _cloud_band()
	add_layer(clouds, 0.12)

	# --- Lightning flash overlay (no parallax) ---------------------------
	_lightning = ColorRect.new()
	_lightning.color = Color(0.9, 0.92, 1.0, 0.0)
	_lightning.size = Vector2(view_size)
	_lightning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lightning)

	# --- Fog veil --------------------------------------------------------
	_fog = ColorRect.new()
	_fog.color = Color(0.7, 0.75, 0.85, 0.08)
	_fog.size = Vector2(view_size)
	add_child(_fog)

	# --- Rain on the glass (no parallax — they're on the window) ---------
	for i in DROP_COUNT:
		var is_big := randf() < 0.25
		var w := randf_range(1.0, 2.5) * (1.8 if is_big else 1.0)
		var h := randf_range(8.0, 20.0) * (1.5 if is_big else 1.0)
		var drop := ColorRect.new()
		drop.size = Vector2(w, h)
		drop.color = Color(0.7, 0.8, 1.0, 0.6 if is_big else 0.35)
		drop.position = Vector2(randf_range(0, view_size.x), randf_range(0, view_size.y))
		add_child(drop)
		_drops.append({
			"node": drop,
			"speed": randf_range(60.0, 140.0) if is_big else randf_range(120.0, 300.0),
			"sway": randf_range(-20.0, 20.0),
			"mass": randf_range(0.8, 2.0) if is_big else randf_range(0.3, 1.0),
			"trail_timer": 0.0,
			"is_big": is_big,
		})


func _process(delta: float) -> void:
	_update_drops(delta)
	_update_lightning(delta)
	_update_fog()


# --------------------------------------------------------------- helpers --

func _gradient_rect(colors: Array) -> TextureRect:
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


func _silhouette(
	color: Color,
	building_count: int,
	min_h: int,
	max_h: int,
	lit_windows: bool = false,
) -> Control:
	var root := Control.new()
	var x: float = 0.0
	var width: float = view_size.x * 1.4
	var step: float = width / building_count
	for i in building_count:
		var w := step * randf_range(0.7, 1.0)
		var h := randf_range(min_h, max_h)
		var bld := ColorRect.new()
		bld.color = color
		bld.size = Vector2(w, h)
		bld.position = Vector2(x, -h)
		root.add_child(bld)
		if lit_windows:
			_decorate_windows(bld)
		x += step
	return root


func _decorate_windows(building: ColorRect) -> void:
	var rows := int(building.size.y / 12)
	var cols := int(building.size.x / 8)
	for r in rows:
		for c in cols:
			if randf() > 0.35:
				continue
			var win := ColorRect.new()
			win.size = Vector2(2, 2)
			win.position = Vector2(2 + c * 8, 4 + r * 12)
			win.color = Color(1.0, 0.85, 0.5, randf_range(0.5, 0.95))
			building.add_child(win)


func _cloud_band() -> Control:
	var root := Control.new()
	root.size = Vector2(view_size) * 1.5
	for i in 8:
		var cloud := ColorRect.new()
		cloud.size = Vector2(randf_range(120, 220), randf_range(20, 40))
		cloud.color = Color(0.15, 0.16, 0.22, randf_range(0.25, 0.55))
		cloud.position = Vector2(
			randf_range(-100, root.size.x),
			randf_range(view_size.y * 0.1, view_size.y * 0.45)
		)
		# Soft edges via a light scale + alpha trick
		cloud.modulate = Color(1, 1, 1, 1)
		root.add_child(cloud)
		# Drift across the sky.
		var travel := root.size.x + 200
		var tween := cloud.create_tween().set_loops()
		tween.tween_property(
			cloud, "position:x",
			cloud.position.x + travel,
			randf_range(40.0, 80.0)
		).from(cloud.position.x - 200)
	return root


func _update_drops(delta: float) -> void:
	for d in _drops:
		var drop: ColorRect = d["node"]
		d["speed"] += 30.0 * d["mass"] * delta
		drop.position.y += d["speed"] * delta
		drop.position.x += sin(
			Time.get_ticks_msec() * 0.003 + drop.position.y
		) * d["sway"] * delta
		if randf() < 0.01:
			d["speed"] *= 0.5
		d["trail_timer"] -= delta
		if d["trail_timer"] <= 0.0:
			_spawn_trail(drop)
			d["trail_timer"] = randf_range(0.05, 0.2)
		if drop.position.y > view_size.y:
			drop.position.y = -10
			drop.position.x = randf_range(0, view_size.x)
			d["speed"] = randf_range(80.0, 200.0)


func _spawn_trail(parent_drop: ColorRect) -> void:
	var trail := ColorRect.new()
	trail.size = Vector2(
		parent_drop.size.x * randf_range(0.6, 1.0),
		randf_range(4.0, 10.0)
	)
	trail.color = Color(0.7, 0.8, 1.0, 0.15)
	trail.position = parent_drop.position + Vector2(
		randf_range(-1.0, 1.0), randf_range(-2.0, 2.0)
	)
	add_child(trail)
	var tween := create_tween()
	tween.tween_property(
		trail, "position:y",
		trail.position.y + randf_range(10, 30),
		0.6
	)
	tween.parallel().tween_property(trail, "modulate:a", 0.0, 0.6)
	tween.tween_callback(trail.queue_free)


func _update_lightning(delta: float) -> void:
	_lightning_t += delta
	if _lightning_t >= _lightning_next:
		_lightning_t = 0.0
		_lightning_next = randf_range(8.0, 22.0)
		# Two short flashes for that distant-storm feel.
		var tween := create_tween()
		tween.tween_property(_lightning, "color:a", 0.55, 0.05)
		tween.tween_property(_lightning, "color:a", 0.0, 0.25)
		tween.tween_interval(randf_range(0.05, 0.2))
		tween.tween_property(_lightning, "color:a", 0.35, 0.05)
		tween.tween_property(_lightning, "color:a", 0.0, 0.4)


func _update_fog() -> void:
	if _fog == null:
		return
	var t := Time.get_ticks_msec() * 0.0001
	_fog.color.a = 0.08 + sin(t * 0.5) * 0.03
