extends Node3D
## Tiny self-contained demo for the Stickering plugin.
##
## Builds a small room procedurally, drives a free-look camera and lets you
## spray each template sticker by pressing 1-7. Left mouse button sprays the
## currently selected sticker. Right mouse button captures/releases the
## cursor.

const Sticker := preload("res://addons/stickering/runtime/sticker.gd")

@onready var camera: Camera3D = $Camera3D
@onready var hud: Label = $HUD/Label

var _yaw: float = 0.0
var _pitch: float = 0.0
var _move_speed: float = 6.0
var _selected_index: int = 0
var _ids: Array[StringName] = []


func _ready() -> void:
	_build_room()
	_register_input_actions()
	_ids = StickerManager.library.ids() if StickerManager.library else []
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hud()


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
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_spray_current()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			StickerManager.clear_all()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_9:
			var idx: int = k - KEY_1
			if idx < _ids.size():
				_selected_index = idx
				_update_hud()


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
	var motion := (basis.x * input.x + Vector3.UP * input.y + basis.z * input.z)
	camera.global_position += motion.normalized() * _move_speed * delta


func _spray_current() -> void:
	if _ids.is_empty():
		return
	StickerManager.spray_from_camera(camera, _ids[_selected_index])


func _update_hud() -> void:
	var name := "(none)"
	if _selected_index < _ids.size():
		var s := StickerManager.get_sticker(_ids[_selected_index])
		if s:
			name = s.display_name
	hud.text = (
		"Stickering demo\n"
		+ "WASD/QE: move   Mouse: look   Esc: release cursor\n"
		+ "1-%d: pick sticker   LMB: spray   RMB: clear all\n"
		+ "Selected: %s"
	) % [_ids.size(), name]


# --------------------------------------------------------------- world setup --

func _build_room() -> void:
	# Floor
	_make_box(Vector3(0, -0.05, 0), Vector3(20, 0.1, 20), Color(0.85, 0.83, 0.78))
	# Walls
	_make_box(Vector3(0, 2, -10), Vector3(20, 4, 0.2), Color(0.7, 0.7, 0.78))
	_make_box(Vector3(0, 2, 10), Vector3(20, 4, 0.2), Color(0.7, 0.7, 0.78))
	_make_box(Vector3(-10, 2, 0), Vector3(0.2, 4, 20), Color(0.78, 0.7, 0.7))
	_make_box(Vector3(10, 2, 0), Vector3(0.2, 4, 20), Color(0.7, 0.78, 0.7))
	# A pillar to demonstrate stickers on rounded geometry.
	var pillar := CSGCylinder3D.new()
	pillar.radius = 0.6
	pillar.height = 4
	pillar.position = Vector3(0, 2, 0)
	pillar.use_collision = true
	add_child(pillar)
	# Light + environment
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 35, 0)
	light.light_energy = 0.9
	add_child(light)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment = environment
	add_child(env)


func _make_box(pos: Vector3, size: Vector3, color: Color) -> void:
	var box := CSGBox3D.new()
	box.size = size
	box.position = pos
	box.use_collision = true
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	add_child(box)


func _register_input_actions() -> void:
	# Optional: nothing required here, demo reads input directly. Provided
	# as a place to demonstrate adding a "spray_sticker" action for the
	# StickerSprayer auto_input mode.
	if not InputMap.has_action(&"spray_sticker"):
		InputMap.add_action(&"spray_sticker")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event(&"spray_sticker", ev)
