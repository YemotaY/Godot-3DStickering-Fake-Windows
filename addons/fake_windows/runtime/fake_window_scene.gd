@tool
class_name FakeWindowScene
extends Control
## Base class for the contents of a fake window.
##
## Subclasses build their own visuals (sky, clouds, rain, stars, ...) and
## register their own animated layers. [FakeWindow3D] feeds this scene a
## normalised view offset every frame; the base class then shifts each
## layer by [code]offset * layer.parallax_factor[/code], producing the
## "fake depth" effect when the viewer moves around the window.

class Layer:
	var node: CanvasItem
	var base_position: Vector2
	var parallax_factor: float

var _layers: Array[Layer] = []
## Filled in by [FakeWindow3D] before [method _ready] runs.
var view_size: Vector2i = Vector2i(512, 512)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = Vector2(view_size)
	_build()


## Override in subclasses. Add CanvasItems with [method add_layer] so the
## base class can parallax them automatically.
func _build() -> void:
	pass


## Register [param node] as a parallax layer. [param parallax_factor]
## scales the view offset; 0 = pinned, 1 = full parallax. Layers further
## "behind" the glass should use small factors; foreground layers (e.g.
## raindrops, glass smudges) should use larger factors or stay at 0 for
## the rain that lives on the window itself.
func add_layer(node: CanvasItem, parallax_factor: float) -> void:
	add_child(node)
	var layer := Layer.new()
	layer.node = node
	layer.parallax_factor = parallax_factor
	if node is Control:
		layer.base_position = (node as Control).position
	elif node is Node2D:
		layer.base_position = (node as Node2D).position
	else:
		layer.base_position = Vector2.ZERO
	_layers.append(layer)


## Called by [FakeWindow3D] each frame with the viewer's parallax offset
## (already scaled by [member FakeWindowTheme.parallax_strength]).
func set_view_offset(offset: Vector2) -> void:
	for layer in _layers:
		var pos := layer.base_position + offset * layer.parallax_factor
		if layer.node is Control:
			(layer.node as Control).position = pos
		elif layer.node is Node2D:
			(layer.node as Node2D).position = pos
