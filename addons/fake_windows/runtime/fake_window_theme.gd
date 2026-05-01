@tool
class_name FakeWindowTheme
extends Resource
## Description of one outside-world scene a [FakeWindow3D] can render.
##
## A theme pairs a [PackedScene] (which must derive from
## [FakeWindowScene]) with viewport sizing and parallax tuning. Bundled
## themes live in [code]res://addons/fake_windows/themes/[/code]; create
## your own by saving a new [code].tres[/code] pointing at your own
## [FakeWindowScene] subclass.

@export var display_name: String = "Fake Window"
@export var scene: PackedScene
## SubViewport resolution. Higher = sharper window but more GPU cost.
@export var viewport_size: Vector2i = Vector2i(512, 512)
## Multiplied with the per-layer parallax factor inside the scene. Bigger
## numbers feel like the window has more depth behind it.
@export_range(0.0, 200.0, 0.5) var parallax_strength: float = 40.0
## Optional emission energy on the projected texture. Useful for night /
## space themes so the window glows in dark rooms.
@export_range(0.0, 8.0, 0.05) var emission_energy: float = 0.0
## Optional per-theme tint applied to the projected texture.
@export var modulate: Color = Color.WHITE
