@tool
class_name Sticker3D
extends Decal
## A [Decal] preconfigured from a [Sticker] resource.
##
## Drop one of these into any scene and assign a [member sticker] to display
## it; the node copies the resource's texture and visual settings onto the
## underlying [Decal]. Designed to be used both in the editor (placed by hand
## or via the Stickering dock) and spawned at runtime by [StickerManager].

@export var sticker: Sticker:
	set(value):
		sticker = value
		_apply_sticker()
## Optional lifetime in seconds (0 = permanent).
@export_range(0.0, 600.0, 0.1) var lifetime: float = 0.0
## Seconds spent fading albedo/emission to zero before being freed. Only
## used when [member lifetime] > 0.
@export_range(0.0, 30.0, 0.1) var fade_out: float = 1.0

var _age: float = 0.0


func _ready() -> void:
	_apply_sticker()
	set_process(lifetime > 0.0 and not Engine.is_editor_hint())


func _apply_sticker() -> void:
	if sticker == null:
		texture_albedo = null
		return
	texture_albedo = sticker.texture
	size = Vector3(sticker.size.x, sticker.projection_depth, sticker.size.y)
	modulate = sticker.modulate
	emission_energy = sticker.emission_energy
	distance_fade_enabled = sticker.distance_fade


func _process(delta: float) -> void:
	if lifetime <= 0.0:
		return
	_age += delta
	var remaining := lifetime - _age
	if fade_out > 0.0 and remaining < fade_out:
		var t: float = clamp(remaining / fade_out, 0.0, 1.0)
		albedo_mix = t
	if _age >= lifetime:
		queue_free()
