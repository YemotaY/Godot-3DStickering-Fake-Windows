@tool
extends EditorPlugin

const AUTOLOAD_NAME := "StickerManager"
const AUTOLOAD_PATH := "res://addons/stickering/runtime/sticker_manager.gd"
const DOCK_SCENE := preload("res://addons/stickering/editor/sticker_dock.tscn")

var _dock: Control


func _enter_tree() -> void:
	# Register custom node types so users can drop them in any scene.
	add_custom_type(
		"Sticker3D",
		"Decal",
		preload("res://addons/stickering/runtime/sticker_3d.gd"),
		preload("res://addons/stickering/icons/sticker.svg")
	)
	add_custom_type(
		"StickerSprayer",
		"Node3D",
		preload("res://addons/stickering/runtime/sticker_sprayer.gd"),
		preload("res://addons/stickering/icons/spray.svg")
	)

	# Register the runtime manager as an autoload so games can call
	# `StickerManager.spray(...)` from anywhere without manual setup.
	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)

	# Editor dock: browse the bundled template library + drag stickers
	# into the 3D viewport.
	_dock = DOCK_SCENE.instantiate()
	_dock.editor_interface = get_editor_interface()
	add_control_to_dock(DOCK_SLOT_LEFT_BR, _dock)


func _exit_tree() -> void:
	if _dock:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null

	remove_autoload_singleton(AUTOLOAD_NAME)
	remove_custom_type("StickerSprayer")
	remove_custom_type("Sticker3D")
