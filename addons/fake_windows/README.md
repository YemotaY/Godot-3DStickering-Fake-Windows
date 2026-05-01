# FakeWindows — Godot 4.6 fake outside-world plugin

A drop-in `FakeWindow3D` node that turns any flat surface into a window
showing an animated outside world. Each window owns a `SubViewport` that
renders a parallax-driven 2D scene (sky + clouds + skyline + rain + …);
as the player moves the layers shift opposite the viewer, faking real
depth behind the glass.

## Bundled themes

- **Rainy City** — dark stormy night, distant skyline with lit windows,
  drifting clouds, occasional lightning, droplets sliding down the glass
  (a parallax-aware version of the original `RainWindow` script).
- **Day Sky** — blue sky, sun + halo, three layers of rolling hills,
  drifting clouds, distant birds.
- **Night Sky** — gradient night, twinkling stars, drifting moon,
  shooting stars, tree-line silhouette.
- **Space** — black void, layered starfield, nebulae, a planet with
  shifting terminator, occasional passing ships.

## Install

Copy `addons/fake_windows/` into your project and enable **FakeWindows**
under *Project → Project Settings → Plugins*.

## Usage

1. Add a **FakeWindow3D** to your scene (it appears in the *Add Node*
   dialog — it extends `MeshInstance3D`).
2. Set the **Theme** export to one of the bundled `.tres` files (or your
   own `FakeWindowTheme`).
3. Optional: tweak `window_size`, `parallax_scale`, `sleep_distance`.

That's it. The node:

- builds its own `SubViewport`, instantiates the theme scene into it and
  projects the result onto its mesh (a `QuadMesh` is created
  automatically when no mesh is assigned);
- finds the active `Camera3D` every frame and feeds its position to the
  scene as a parallax offset, so foreground layers shift more than far
  ones;
- pauses rendering when the camera goes past `sleep_distance` so a level
  full of fake windows stays cheap.

## Custom scenes

Create a new script extending
`res://addons/fake_windows/runtime/fake_window_scene.gd`, override
`_build()`, and register your CanvasItems with `add_layer(node, factor)`:

```gdscript
extends "res://addons/fake_windows/runtime/fake_window_scene.gd"

func _build() -> void:
    var sky := ColorRect.new()
    sky.size = Vector2(view_size) * 1.4
    sky.position = -Vector2(view_size) * 0.2
    sky.color = Color(0.5, 0.7, 1.0)
    add_layer(sky, 0.05)        # 0 = pinned, 1 = full parallax

    var mountain := ColorRect.new()
    mountain.size = Vector2(400, 160)
    mountain.color = Color(0.3, 0.4, 0.5)
    add_layer(mountain, 0.4)
```

Save the scene as a `.tscn`, point a new `FakeWindowTheme.tres` at it,
and assign it to your `FakeWindow3D`.

## Notes

- Demo scene: [demo/fake_windows_demo.tscn](demo/fake_windows_demo.tscn).
  Run the project and pick *FakeWindowsDemo* to see all four themes
  arranged around a small dark room — strafe near a window to see the
  parallax.
- `parallax_strength` (on the theme) and `parallax_scale` (on the node)
  multiply together. Bigger numbers = more pronounced fake-depth.
- For a window that should appear glowing in dark interiors (night
  city, space, …), set `emission_energy` on the theme.
- The plugin keeps all scenes 2D inside the viewport (`disable_3d = true`)
  so it stays cheap; if you want to drop a real 3D scene behind your
  window instead, just instance any `Node3D` scene and assign the
  viewport texture yourself.
