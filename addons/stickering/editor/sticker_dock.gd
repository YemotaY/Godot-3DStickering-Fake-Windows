@tool
extends Control
## Editor dock that lists the bundled sticker templates and lets the user
## drop them into the currently selected [Node3D] (or the scene root).

const Sticker := preload("res://addons/stickering/runtime/sticker.gd")
const StickerLibrary := preload("res://addons/stickering/runtime/sticker_library.gd")
const Sticker3D := preload("res://addons/stickering/runtime/sticker_3d.gd")
const TEMPLATES_DIR := "res://addons/stickering/templates"

var editor_interface: EditorInterface

@onready var _list: ItemList = %StickerList
@onready var _info: Label = %InfoLabel
@onready var _library_path: LineEdit = %LibraryPath
@onready var _reload_btn: Button = %ReloadButton
@onready var _add_btn: Button = %AddButton

var _library: StickerLibrary


func _ready() -> void:
	_library_path.text = TEMPLATES_DIR
	_reload_btn.pressed.connect(_reload)
	_add_btn.pressed.connect(_add_selected_to_scene)
	_list.item_activated.connect(func(_i): _add_selected_to_scene())
	_reload()


func _reload() -> void:
	_list.clear()
	_library = StickerLibrary.new()
	var path := _library_path.text.strip_edges()
	if path == "":
		path = TEMPLATES_DIR

	# If the user pointed at a saved StickerLibrary resource, use that.
	# Otherwise scan the directory for textures and create stickers on the
	# fly — this matches the runtime behaviour and avoids depending on a
	# typed-array .tres file.
	if path.ends_with(".tres") or path.ends_with(".res"):
		if ResourceLoader.exists(path):
			var res := load(path)
			if res is StickerLibrary:
				_library = res
			else:
				_info.text = "Resource is not a StickerLibrary: %s" % path
				return
		else:
			_info.text = "Library not found: %s" % path
			return
	else:
		_scan_directory(path, _library)

	for s in _library.stickers:
		if s == null:
			continue
		var idx := _list.add_item(s.display_name)
		if s.texture:
			_list.set_item_icon(idx, s.texture)
		_list.set_item_metadata(idx, s)
	_info.text = "%d stickers. Double-click or use Add to place." % _list.item_count


func _scan_directory(dir_path: String, lib: StickerLibrary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		_info.text = "Cannot open: %s" % dir_path
		return
	for file_name in dir.get_files():
		var lower := file_name.to_lower()
		# Strip Godot's import side files; keep source images.
		if lower.ends_with(".import"):
			continue
		var ext := lower.get_extension()
		if ext != "png" and ext != "jpg" and ext != "jpeg" and ext != "webp" and ext != "svg":
			continue
		var path := "%s/%s" % [dir_path, file_name]
		if not ResourceLoader.exists(path):
			continue
		var tex := load(path) as Texture2D
		if tex == null:
			continue
		var s := Sticker.new()
		s.id = StringName(file_name.get_basename())
		s.display_name = file_name.get_basename().capitalize()
		s.texture = tex
		lib.stickers.append(s)


func _add_selected_to_scene() -> void:
	var sel := _list.get_selected_items()
	if sel.is_empty():
		_info.text = "Select a sticker first."
		return
	var sticker = _list.get_item_metadata(sel[0])
	if sticker == null:
		return
	if editor_interface == null:
		_info.text = "Editor interface unavailable."
		return

	var edited := editor_interface.get_edited_scene_root()
	if edited == null:
		_info.text = "Open a scene to place stickers."
		return

	# Prefer the user's current selection if it is a Node3D, otherwise
	# fall back to the scene root.
	var parent: Node = edited
	var selection := editor_interface.get_selection().get_selected_nodes()
	for n in selection:
		if n is Node3D:
			parent = n
			break

	var node := Sticker3D.new()
	node.sticker = sticker
	node.name = String(sticker.id) if sticker.id != &"" else "Sticker3D"
	parent.add_child(node)
	node.owner = edited
	if parent is Node3D:
		node.global_transform = (parent as Node3D).global_transform
	editor_interface.get_selection().clear()
	editor_interface.get_selection().add_node(node)
	_info.text = "Placed '%s' under %s." % [sticker.display_name, parent.name]
