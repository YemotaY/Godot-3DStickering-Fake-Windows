@tool
class_name StickerSprayer
extends Node3D
## Drop-in spray component for players.
##
## Add it as a child of a [Camera3D] (or any Node3D pointing where you want
## to spray) and call [method spray] from your input handler. The component
## delegates to [StickerManager] so all global limits/lifetimes apply.

## Sticker fired when [method spray] is called without arguments.
@export var current_sticker: Sticker
## If true, [method _unhandled_input] handles the configured action and
## sprays automatically. Disable to drive the component from your own
## input code.
@export var auto_input: bool = false
## Input action consulted when [member auto_input] is enabled.
@export var spray_action: StringName = &"spray_sticker"
## Optional camera override. When null the spray uses this node's forward
## axis from its own [member global_transform].
@export var camera: Camera3D
## Per-spray cooldown in seconds.
@export_range(0.0, 5.0, 0.01) var cooldown: float = 0.15

var _next_time: float = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not auto_input:
		return
	if spray_action == &"":
		return
	if event.is_action_pressed(spray_action):
		spray()


## Spray [param sticker_override] (or [member current_sticker] if null)
## using either the assigned camera or this node's forward direction.
func spray(sticker_override: Sticker = null) -> Node:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _next_time:
		return null
	_next_time = now + cooldown

	var sticker := sticker_override if sticker_override != null else current_sticker
	if sticker == null:
		return null

	var manager := _get_manager()
	if manager == null:
		push_warning("StickerSprayer: StickerManager autoload missing.")
		return null

	if camera != null:
		return manager.spray_from_camera(camera, sticker)
	return manager.spray_ray(
		global_position,
		-global_transform.basis.z,
		manager.spray_max_distance,
		sticker
	)


func _get_manager() -> Node:
	# Look the autoload up by name so this node still works if the user
	# renamed the singleton.
	var tree := get_tree()
	if tree == null:
		return null
	return tree.root.get_node_or_null("StickerManager")
