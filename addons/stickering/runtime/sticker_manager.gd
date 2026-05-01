extends Node
## Singleton entry point for placing stickers at runtime.
##
## Registered automatically as the `StickerManager` autoload by the plugin.
## Typical use:
## [codeblock]
## # Spray the sticker the player currently has selected at the
## # crosshair, projecting onto whatever surface their camera sees.
## StickerManager.spray_from_camera(get_viewport().get_camera_3d(), &"smiley")
## [/codeblock]

const Sticker := preload("res://addons/stickering/runtime/sticker.gd")
const StickerLibrary := preload("res://addons/stickering/runtime/sticker_library.gd")
const Sticker3D := preload("res://addons/stickering/runtime/sticker_3d.gd")
const TEMPLATES_DIR := "res://addons/stickering/templates"
const USER_STICKER_DIR := "user://stickers"

# Built-in template definitions. Loaded into [member library] in [method
# _ready] so the manager doesn't depend on a fragile typed-array .tres.
const _TEMPLATE_DEFS := [
	{ "id": &"smiley",    "name": "Smiley",        "file": "smiley.svg",    "size": Vector2(0.5, 0.5), "emit": 0.0, "tags": ["fun"] },
	{ "id": &"heart",     "name": "Heart",         "file": "heart.svg",     "size": Vector2(0.4, 0.4), "emit": 0.0, "tags": ["fun"] },
	{ "id": &"star",      "name": "Star",          "file": "star.svg",      "size": Vector2(0.5, 0.5), "emit": 0.5, "tags": ["fun", "glow"] },
	{ "id": &"poster",    "name": "Wanted Poster", "file": "poster.svg",    "size": Vector2(0.7, 0.9), "emit": 0.0, "tags": ["decor"] },
	{ "id": &"warning",   "name": "Warning",       "file": "warning.svg",   "size": Vector2(0.6, 0.6), "emit": 0.0, "tags": ["sign"] },
	{ "id": &"checkmark", "name": "Checkmark",     "file": "checkmark.svg", "size": Vector2(0.5, 0.5), "emit": 0.0, "tags": ["sign"] },
	{ "id": &"pwned",     "name": "Pwned",         "file": "pwned.svg",     "size": Vector2(0.8, 0.4), "emit": 0.0, "tags": ["graffiti"] },
]
const MAX_USER_STICKER_BYTES := 4 * 1024 * 1024 # 4 MiB safety cap.

signal sticker_placed(sticker: Sticker, node: Sticker3D)
signal sticker_rejected(reason: String)

## Library used when [method spray] is called by id.
var library: StickerLibrary
## Optional parent that placed stickers are attached to. If null they are
## parented to the current scene root so they persist with the level.
var sticker_parent: Node = null
## Default lifetime in seconds applied to runtime-sprayed stickers (0 =
## permanent). Tweak this from your game to make graffiti decay.
var default_lifetime: float = 0.0
## Hard cap for active runtime stickers. Oldest are removed first when full.
## Use 0 to disable the cap.
var max_active_stickers: int = 256
## Collision mask used when raycasting for [method spray_from_camera].
var spray_collision_mask: int = 0xFFFFFFFF
## Maximum spray distance from the camera in metres.
var spray_max_distance: float = 50.0
## When true, players may register their own textures via
## [method register_user_sticker]. Set to false in shipping builds where
## you don't want players importing arbitrary images.
var allow_user_stickers: bool = true

var _user_library: StickerLibrary
var _active: Array[Sticker3D] = []


func _ready() -> void:
	library = _build_template_library()
	_user_library = StickerLibrary.new()
	if allow_user_stickers:
		_load_user_stickers()


func _build_template_library() -> StickerLibrary:
	var lib := StickerLibrary.new()
	for def in _TEMPLATE_DEFS:
		var path: String = "%s/%s" % [TEMPLATES_DIR, def["file"]]
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path)
		if tex == null:
			continue
		var s := Sticker.new()
		s.id = def["id"]
		s.display_name = def["name"]
		s.texture = tex
		s.size = def["size"]
		s.emission_energy = def["emit"]
		s.tags = PackedStringArray(def["tags"])
		lib.stickers.append(s)
	return lib


# ---------------------------------------------------------------- public api --

func get_library() -> StickerLibrary:
	return library


func get_user_library() -> StickerLibrary:
	return _user_library


func get_sticker(id: StringName) -> Sticker:
	if library:
		var s := library.find(id)
		if s:
			return s
	if _user_library:
		return _user_library.find(id)
	return null


## Place a sticker resource at [param world_position] facing along
## [param normal]. Returns the spawned [Sticker3D] or null if rejected.
func place(
	sticker: Sticker,
	world_position: Vector3,
	normal: Vector3,
	parent_override: Node = null,
	rotation_degrees: float = 0.0,
) -> Sticker3D:
	if sticker == null or not sticker.is_valid():
		sticker_rejected.emit("invalid sticker")
		return null

	var parent := parent_override
	if parent == null:
		parent = sticker_parent
	if parent == null:
		var tree := get_tree()
		parent = tree.current_scene if tree else self

	var node := Sticker3D.new()
	node.sticker = sticker
	node.lifetime = default_lifetime
	parent.add_child(node)

	# Decals project from local +Y down through -Y, so the local +Y axis
	# must equal the surface's outward normal for the texture to land on
	# the hit face.
	var up := normal.normalized()
	if up.is_zero_approx():
		up = Vector3.UP
	var reference := Vector3.FORWARD
	if absf(up.dot(reference)) > 0.99:
		reference = Vector3.RIGHT
	var right := reference.cross(up).normalized()
	var forward := right.cross(up).normalized()
	var basis := Basis(right, up, forward)
	if rotation_degrees != 0.0:
		basis = basis.rotated(up, deg_to_rad(rotation_degrees))
	node.global_transform = Transform3D(basis, world_position)

	_track(node)
	sticker_placed.emit(sticker, node)
	return node


## Convenience: place by id, looking up [method get_sticker].
func place_by_id(
	id: StringName,
	world_position: Vector3,
	normal: Vector3,
	parent_override: Node = null,
	rotation_degrees: float = 0.0,
) -> Sticker3D:
	var s := get_sticker(id)
	if s == null:
		sticker_rejected.emit("unknown id: %s" % id)
		return null
	return place(s, world_position, normal, parent_override, rotation_degrees)


## Raycast from [param camera] forward and place a sticker on whatever it
## hits. Returns the spawned node or null on miss/invalid sticker.
func spray_from_camera(
	camera: Camera3D,
	sticker_or_id,
	max_distance: float = -1.0,
) -> Sticker3D:
	if camera == null:
		sticker_rejected.emit("no camera")
		return null
	var origin := camera.global_position
	var dir := -camera.global_transform.basis.z.normalized()
	var dist: float = max_distance if max_distance > 0.0 else spray_max_distance
	return spray_ray(origin, dir, dist, sticker_or_id)


## Cast a ray and place a sticker at the impact point.
func spray_ray(
	origin: Vector3,
	direction: Vector3,
	max_distance: float,
	sticker_or_id,
) -> Sticker3D:
	var sticker: Sticker = _resolve(sticker_or_id)
	if sticker == null:
		return null
	var space_state := _get_space_state()
	if space_state == null:
		sticker_rejected.emit("no physics space")
		return null
	var query := PhysicsRayQueryParameters3D.create(
		origin, origin + direction.normalized() * max_distance
	)
	query.collision_mask = spray_collision_mask
	var hit := space_state.intersect_ray(query)
	if hit.is_empty():
		sticker_rejected.emit("no surface hit")
		return null
	var parent: Node = null
	# Parent to the hit collider when possible so the sticker follows
	# moving geometry (vehicles, doors, etc).
	if hit.has("collider") and hit.collider is Node:
		parent = hit.collider
	return place(sticker, hit.position, hit.normal, parent)


## Remove every runtime-placed sticker.
func clear_all() -> void:
	for s in _active:
		if is_instance_valid(s):
			s.queue_free()
	_active.clear()


# ------------------------------------------------- player-uploaded stickers --

## Register a player-supplied texture as a sticker. The image is copied
## into [code]user://stickers/[/code] so it survives between sessions.
##
## Returns the new sticker on success, or null when rejected (disabled,
## file too large, unreadable, etc). The reason is emitted via
## [signal sticker_rejected].
func register_user_sticker(
	id: StringName,
	source_path: String,
	display_name: String = "",
	size: Vector2 = Vector2(0.5, 0.5),
) -> Sticker:
	if not allow_user_stickers:
		sticker_rejected.emit("user stickers disabled")
		return null
	if id == &"":
		sticker_rejected.emit("empty id")
		return null
	if _user_library.find(id) != null:
		sticker_rejected.emit("id already exists")
		return null
	if not FileAccess.file_exists(source_path):
		sticker_rejected.emit("source not found")
		return null

	# Size guard so a malicious / oversized file can't blow up memory.
	var size_bytes := FileAccess.get_file_as_bytes(source_path).size()
	if size_bytes <= 0 or size_bytes > MAX_USER_STICKER_BYTES:
		sticker_rejected.emit("file too large or unreadable")
		return null

	var img := Image.new()
	var err := img.load(source_path)
	if err != OK:
		sticker_rejected.emit("decode failed")
		return null

	DirAccess.make_dir_recursive_absolute(USER_STICKER_DIR)
	var safe_id := String(id).replace("/", "_").replace("\\", "_")
	# Re-encode through Image.save_png to strip any odd metadata and to
	# normalise to a format Godot is happy importing.
	var dest := "%s/%s.png" % [USER_STICKER_DIR, safe_id]
	if img.save_png(dest) != OK:
		sticker_rejected.emit("save failed")
		return null

	var tex := ImageTexture.create_from_image(img)
	var sticker := Sticker.new()
	sticker.id = id
	sticker.display_name = display_name if display_name != "" else String(id)
	sticker.texture = tex
	sticker.size = size
	sticker.tags = PackedStringArray(["user"])
	_user_library.stickers.append(sticker)
	return sticker


func _load_user_stickers() -> void:
	if not DirAccess.dir_exists_absolute(USER_STICKER_DIR):
		return
	var dir := DirAccess.open(USER_STICKER_DIR)
	if dir == null:
		return
	for file_name in dir.get_files():
		var ext := file_name.get_extension().to_lower()
		if ext != "png" and ext != "jpg" and ext != "jpeg" and ext != "webp":
			continue
		var path := USER_STICKER_DIR + "/" + file_name
		var img := Image.new()
		if img.load(path) != OK:
			continue
		var tex := ImageTexture.create_from_image(img)
		var sticker := Sticker.new()
		sticker.id = StringName(file_name.get_basename())
		sticker.display_name = file_name.get_basename()
		sticker.texture = tex
		sticker.tags = PackedStringArray(["user"])
		_user_library.stickers.append(sticker)


# ---------------------------------------------------------------- internals --

func _resolve(sticker_or_id) -> Sticker:
	if sticker_or_id is Sticker:
		return sticker_or_id
	if sticker_or_id is StringName or sticker_or_id is String:
		var s := get_sticker(StringName(sticker_or_id))
		if s == null:
			sticker_rejected.emit("unknown id: %s" % sticker_or_id)
		return s
	sticker_rejected.emit("expected Sticker or id")
	return null


func _get_space_state() -> PhysicsDirectSpaceState3D:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	var world: World3D = null
	var scene := tree.current_scene
	if scene is Node3D:
		world = (scene as Node3D).get_world_3d()
	if world == null and tree.root:
		# Fall back to the viewport's world (handles non-Node3D roots).
		world = tree.root.world_3d
	return world.direct_space_state if world else null


func _track(node: Sticker3D) -> void:
	_active.append(node)
	node.tree_exited.connect(_on_node_freed.bind(node))
	if max_active_stickers > 0 and _active.size() > max_active_stickers:
		var oldest := _active.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()


func _on_node_freed(node: Sticker3D) -> void:
	_active.erase(node)
