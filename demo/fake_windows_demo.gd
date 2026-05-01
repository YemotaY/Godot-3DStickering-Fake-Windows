extends Node3D
## Demo scene for FakeWindows. Builds a small dark room with four windows
## (one per bundled theme) and a fly-camera so you can see the parallax
## effect kick in as you move.

@onready var camera: Camera3D = $Camera3D
@onready var hud: Label = $HUD/Label

const FakeWindow3D := preload("res://addons/fake_windows/runtime/fake_window_3d.gd")
const THEMES := [
	"res://addons/fake_windows/themes/rainy_city.tres",
	"res://addons/fake_windows/themes/day_sky.tres",
	"res://addons/fake_windows/themes/night_sky.tres",
	"res://addons/fake_windows/themes/space.tres",
]

var _yaw: float = 0.0
var _pitch: float = 0.0
var _move_speed: float = 4.0


func _ready() -> void:
	_build_room()
	_spawn_windows()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.text = (
		"FakeWindows demo\n"
		+ "WASD/QE: move   Mouse: look   Esc: release cursor\n"
		+ "Move side-to-side near a window to see parallax."
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * 0.003
		_pitch = clamp(_pitch - event.relative.y * 0.003, -1.4, 1.4)
		camera.rotation = Vector3(_pitch, _yaw, 0)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)


func _process(delta: float) -> void:
	var input := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): input.z -= 1
	if Input.is_key_pressed(KEY_S): input.z += 1
	if Input.is_key_pressed(KEY_A): input.x -= 1
	if Input.is_key_pressed(KEY_D): input.x += 1
	if Input.is_key_pressed(KEY_Q): input.y -= 1
	if Input.is_key_pressed(KEY_E): input.y += 1
	if input == Vector3.ZERO:
		return
	var basis := camera.global_transform.basis
	var motion := basis.x * input.x + Vector3.UP * input.y + basis.z * input.z
	camera.global_position += motion.normalized() * _move_speed * delta


# ----------------------------------------------------------------- world --

func _build_room() -> void:
	# Floor + ceiling.
	_box(Vector3(0, -0.05, 0), Vector3(16, 0.1, 16), Color(0.18, 0.16, 0.16))
	_box(Vector3(0, 4.05, 0), Vector3(16, 0.1, 16), Color(0.12, 0.12, 0.14))
	# Walls.
	_box(Vector3(0, 2, -8), Vector3(16, 4, 0.2), Color(0.22, 0.20, 0.22))
	_box(Vector3(0, 2, 8), Vector3(16, 4, 0.2), Color(0.22, 0.20, 0.22))
	_box(Vector3(-8, 2, 0), Vector3(0.2, 4, 16), Color(0.22, 0.20, 0.22))
	_box(Vector3(8, 2, 0), Vector3(0.2, 4, 16), Color(0.22, 0.20, 0.22))

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 30, 0)
	light.light_energy = 0.15
	add_child(light)

	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.02, 0.03)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.25, 0.25, 0.3)
	environment.ambient_light_energy = 0.5
	environment.glow_enabled = true
	env.environment = environment
	add_child(env)


func _spawn_windows() -> void:
	# One window on each wall. QuadMesh faces +Z by default, so each
	# rotation below points the textured side back toward the room
	# centre. The position offset puts the window 15 cm in front of the
	# wall (which is at ±8 with 0.2 m thickness, so its inner face is at
	# ±7.9) so it's never z-fighting with the wall.
	var positions := [
		# pos                       rotation_y_deg   theme_index
		[Vector3(0, 2, -7.75),       0.0,            0], # wall at z = -8, faces +Z (into room)
		[Vector3(7.75, 2, 0),     -90.0,             1], # wall at x = +8, faces -X
		[Vector3(0, 2, 7.75),     180.0,             2], # wall at z = +8, faces -Z
		[Vector3(-7.75, 2, 0),     90.0,             3], # wall at x = -8, faces +X
	]
	for entry in positions:
		var window := FakeWindow3D.new()
		window.theme = load(THEMES[entry[2]])
		window.window_size = Vector2(2.4, 2.4)
		window.position = entry[0]
		window.rotation_degrees = Vector3(0, entry[1], 0)
		add_child(window)

		# Decorate with a frame so the windows read as windows.
		_frame_around(window.position, entry[1], Vector2(2.4, 2.4))


func _frame_around(center: Vector3, yaw_deg: float, size: Vector2) -> void:
	var thickness := 0.08
	var depth := 0.05
	var basis := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	# Top + bottom + sides — small CSGBoxes pushed slightly out from the wall.
	var offsets := [
		Vector3(0, size.y * 0.5 + thickness * 0.5, depth),
		Vector3(0, -size.y * 0.5 - thickness * 0.5, depth),
		Vector3(size.x * 0.5 + thickness * 0.5, 0, depth),
		Vector3(-size.x * 0.5 - thickness * 0.5, 0, depth),
	]
	var sizes := [
		Vector3(size.x + thickness * 2, thickness, 0.1),
		Vector3(size.x + thickness * 2, thickness, 0.1),
		Vector3(thickness, size.y, 0.1),
		Vector3(thickness, size.y, 0.1),
	]
	for i in 4:
		var b := CSGBox3D.new()
		b.size = sizes[i]
		b.position = center + basis * offsets[i]
		b.rotation_degrees = Vector3(0, yaw_deg, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.08, 0.07, 0.06)
		b.material = mat
		add_child(b)


func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	var b := CSGBox3D.new()
	b.size = size
	b.position = pos
	b.use_collision = true
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	b.material = mat
	add_child(b)
