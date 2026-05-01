extends "res://addons/fake_windows/runtime/fake_window_scene.gd"
## Spaceship porthole: deep starfield, drifting nebula, a planet with
## atmospheric rim, and a tiny ship that occasionally crosses the view.

const NEAR_STAR_COUNT := 60
const FAR_STAR_COUNT := 120

var _planet: Control
var _planet_phase: float = 0.0


func _build() -> void:
	# Pure black void.
	var bg := ColorRect.new()
	bg.size = Vector2(view_size) * 1.4
	bg.position = -Vector2(view_size) * 0.2
	bg.color = Color(0.01, 0.01, 0.03)
	add_layer(bg, 0.0)

	# Far stars (tiny parallax, dim).
	var far := Control.new()
	far.size = Vector2(view_size) * 1.4
	for i in FAR_STAR_COUNT:
		var s := ColorRect.new()
		s.size = Vector2(1, 1)
		s.color = Color(1, 1, 1, randf_range(0.2, 0.5))
		s.position = Vector2(
			randf_range(0, far.size.x),
			randf_range(0, far.size.y)
		)
		far.add_child(s)
	add_layer(far, 0.05)

	# Nebula clouds.
	for i in 4:
		var n := ColorRect.new()
		n.size = Vector2(randf_range(160, 260), randf_range(80, 160))
		n.color = Color(
			randf_range(0.3, 0.6),
			randf_range(0.1, 0.3),
			randf_range(0.4, 0.7),
			0.18
		)
		n.position = Vector2(
			randf_range(0, view_size.x),
			randf_range(0, view_size.y)
		)
		add_layer(n, randf_range(0.10, 0.20))

	# Near stars (more parallax, brighter).
	var near := Control.new()
	near.size = Vector2(view_size) * 1.5
	for i in NEAR_STAR_COUNT:
		var s := ColorRect.new()
		var sz := randf_range(1.5, 2.5)
		s.size = Vector2(sz, sz)
		s.color = Color(1, randf_range(0.9, 1.0), randf_range(0.85, 1.0), randf_range(0.6, 1.0))
		s.position = Vector2(
			randf_range(0, near.size.x),
			randf_range(0, near.size.y)
		)
		near.add_child(s)
	add_layer(near, 0.18)

	# Planet — soft glow ring + body + terminator shadow.
	_planet = Control.new()
	_planet.size = Vector2(view_size) * 1.3
	var glow := ColorRect.new()
	glow.size = Vector2(220, 220)
	glow.color = Color(0.5, 0.7, 1.0, 0.18)
	glow.position = Vector2(view_size.x * 0.55, view_size.y * 0.55)
	_planet.add_child(glow)
	var body := ColorRect.new()
	body.size = Vector2(160, 160)
	body.color = Color(0.30, 0.45, 0.65, 1.0)
	body.position = glow.position + Vector2(30, 30)
	_planet.add_child(body)
	var shadow := ColorRect.new()
	shadow.size = Vector2(110, 160)
	shadow.color = Color(0.05, 0.07, 0.12, 0.8)
	shadow.position = body.position + Vector2(50, 0)
	_planet.add_child(shadow)
	add_layer(_planet, 0.08)


func _process(delta: float) -> void:
	# Slow planet rotation feel — slide the shadow back and forth.
	_planet_phase += delta * 0.05
	if _planet and _planet.get_child_count() >= 3:
		var shadow := _planet.get_child(2) as ColorRect
		var body := _planet.get_child(1) as ColorRect
		var slide := sin(_planet_phase) * 8.0
		shadow.position = body.position + Vector2(50 + slide, 0)

	# Occasionally launch a passing ship.
	if randf() < delta * 0.05:
		_spawn_ship()


func _spawn_ship() -> void:
	var ship := ColorRect.new()
	ship.size = Vector2(8, 2)
	ship.color = Color(1.0, 0.85, 0.5, 0.9)
	var y := randf_range(view_size.y * 0.2, view_size.y * 0.8)
	var dir := 1 if randf() < 0.5 else -1
	ship.position = Vector2(-20 if dir > 0 else view_size.x + 20, y)
	add_child(ship)
	var tween := create_tween()
	tween.tween_property(
		ship, "position:x",
		ship.position.x + dir * (view_size.x + 40),
		randf_range(2.5, 5.0)
	)
	tween.tween_callback(ship.queue_free)
