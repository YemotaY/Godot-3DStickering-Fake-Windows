@tool
extends EditorPlugin

func _enter_tree() -> void:
	add_custom_type(
		"FakeWindow3D",
		"MeshInstance3D",
		preload("res://addons/fake_windows/runtime/fake_window_3d.gd"),
		preload("res://addons/fake_windows/icon.svg")
	)


func _exit_tree() -> void:
	remove_custom_type("FakeWindow3D")
