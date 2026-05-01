@tool
class_name FakeWindow3D
extends MeshInstance3D
## A 3D mesh that displays an animated "outside world" via a SubViewport.
##
## Drop one into your scene, assign a [FakeWindowTheme], and the node
## takes care of:
## - building a SubViewport and instantiating the theme's scene into it,
## - projecting the rendered texture onto the mesh,
## - tracking the nearest [Camera3D] every frame and feeding its
##   normalised position to the scene as a parallax offset, so the
##   contents shift like a real window with depth behind it.
##
## Replaces the static [code]albedo_texture = viewport.get_texture()[/code]
## pattern with parallax-driven motion that sells the illusion of an
## actual outside view.

const FakeWindowTheme := preload("res://addons/fake_windows/runtime/fake_window_theme.gd")
const FakeWindowScene := preload("res://addons/fake_windows/runtime/fake_window_scene.gd")
const DEFAULT_THEME_PATH := "res://addons/fake_windows/themes/rainy_city.tres"

@export var theme: FakeWindowTheme:
	set(value):
		theme = value
		if is_inside_tree():
			_rebuild()

## Multiplier on top of [member FakeWindowTheme.parallax_strength].
@export_range(0.0, 4.0, 0.05) var parallax_scale: float = 1.0

## Camera tracked for parallax. When null, the active [Camera3D] from the
## current viewport is used (the usual case).
@export var camera_override: NodePath

## Mesh size, in metres. Auto-applied to a [QuadMesh] when no mesh is set
## by the user.
@export var window_size: Vector2 = Vector2(2.0, 2.0):
	set(value):
		window_size = value
		_apply_window_size()

## When true the window stops simulating once the camera is further away
## than [member sleep_distance]. Big optimisation for levels with many
## fake windows.
@export var sleep_when_far: bool = true
@export_range(1.0, 500.0, 1.0) var sleep_distance: float = 40.0

var _viewport: SubViewport
var _scene_instance: FakeWindowScene
var _material: StandardMaterial3D


func _ready() -> void:
	if mesh == null:
		mesh = QuadMesh.new()
	_apply_window_size()
	_rebuild()


func _process(_delta: float) -> void:
	if _viewport == null or _scene_instance == null or theme == null:
		return

	var cam := _resolve_camera()
	if cam == null:
		return

	# Sleep if the viewer is far away. Stops the SubViewport from
	# rendering and the scene from processing.
	var distance := global_position.distance_to(cam.global_position)
	var asleep := sleep_when_far and distance > sleep_distance
	_viewport.render_target_update_mode = (
		SubViewport.UPDATE_DISABLED if asleep else SubViewport.UPDATE_ALWAYS
	)
	_scene_instance.process_mode = (
		Node.PROCESS_MODE_DISABLED if asleep else Node.PROCESS_MODE_INHERIT
	)
	if asleep:
		return

	# Project the camera position into this window's local space, then
	# normalise by the window's half-size so the X/Y components are
	# roughly in [-1..1] when the camera is in front of the window. The
	# Z component (depth) is folded in so very-close cameras get extra
	# parallax — same trick parallax-mapped windows use.
	var local := global_transform.affine_inverse() * cam.global_position
	var half := window_size * 0.5
	var nx: float = clamp(local.x / max(half.x, 0.001), -2.0, 2.0)
	var ny: float = clamp(local.y / max(half.y, 0.001), -2.0, 2.0)

	# Local +Z points out of the window; flip so positive depth = in
	# front of the glass.
	var depth_factor: float = clamp(1.0 / max(absf(local.z), 0.5), 0.0, 2.0)

	var strength := theme.parallax_strength * parallax_scale * depth_factor
	# Negate so layers move *opposite* to the viewer — same direction the
	# real world would parallax.
	_scene_instance.set_view_offset(Vector2(-nx, ny) * strength)


# ---------------------------------------------------------------- internals --

func _rebuild() -> void:
	_clear()
	if theme == null:
		theme = _load_default_theme()
	if theme == null or theme.scene == null:
		return

	_viewport = SubViewport.new()
	_viewport.size = theme.viewport_size
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.disable_3d = true
	add_child(_viewport)

	var instance := theme.scene.instantiate()
	if instance is FakeWindowScene:
		_scene_instance = instance
		_scene_instance.view_size = theme.viewport_size
	else:
		push_warning(
			"FakeWindow3D: theme scene must extend FakeWindowScene; got %s"
			% instance.get_class()
		)
	_viewport.add_child(instance)

	_material = StandardMaterial3D.new()
	_material.albedo_texture = _viewport.get_texture()
	_material.albedo_color = theme.modulate
	if theme.emission_energy > 0.0:
		_material.emission_enabled = true
		_material.emission_texture = _viewport.get_texture()
		_material.emission_energy_multiplier = theme.emission_energy
	# Window glass should not bend the rest of the lighting too much; keep
	# the projected image readable from any angle.
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Render double-sided so the window is visible no matter which way
	# the QuadMesh was rotated. Saves the user from having to worry about
	# face orientation when slotting it into a wall.
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _material


func _clear() -> void:
	if _viewport and is_instance_valid(_viewport):
		_viewport.queue_free()
	_viewport = null
	_scene_instance = null
	_material = null
	material_override = null


func _load_default_theme() -> FakeWindowTheme:
	if ResourceLoader.exists(DEFAULT_THEME_PATH):
		var res := load(DEFAULT_THEME_PATH)
		if res is FakeWindowTheme:
			return res
	return null


func _apply_window_size() -> void:
	if mesh is QuadMesh:
		(mesh as QuadMesh).size = window_size


func _resolve_camera() -> Camera3D:
	if camera_override != NodePath() and has_node(camera_override):
		var n := get_node(camera_override)
		if n is Camera3D:
			return n
	var vp := get_viewport()
	return vp.get_camera_3d() if vp else null
