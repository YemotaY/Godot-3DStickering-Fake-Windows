@tool
class_name Sticker
extends Resource
## A single sticker definition.
##
## Stickers are simple resources that pair a texture with placement defaults
## (size, fade, modulate). They are the unit of content the [StickerManager]
## spawns at runtime and the editor dock lists.

@export var id: StringName = &""
@export var display_name: String = "Sticker"
@export var texture: Texture2D
## Default world size in metres (X = width, Y = height).
@export var size: Vector2 = Vector2(0.5, 0.5)
## How deep the decal projects into the surface. Larger = bleeds onto more
## faces, smaller = only the directly hit face.
@export_range(0.01, 5.0, 0.01) var projection_depth: float = 0.25
@export var modulate: Color = Color.WHITE
## Per-sticker emission strength (0 = unlit decal, >0 = glows).
@export_range(0.0, 16.0, 0.05) var emission_energy: float = 0.0
## If true the sticker fades with distance from the camera.
@export var distance_fade: bool = true
## Tags useful for filtering in the dock or limiting what players can spray.
@export var tags: PackedStringArray = PackedStringArray()


func is_valid() -> bool:
	return texture != null
