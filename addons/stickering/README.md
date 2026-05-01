# 3D Stickering — Godot 4.6 sticker/decal plugin

A small Godot 4.6 plugin for placing stickers (Decals) on 3D surfaces, both
from the editor and at runtime. Ships with seven template stickers and a
runtime API your players can use to spray their own.

## Features

- `Sticker` resource type — texture + size + projection depth + tint + tags.
- `StickerLibrary` resource — a named collection of stickers.
- `Sticker3D` node — a `Decal` configured from a `Sticker` resource. Optional
  lifetime + fade-out for runtime graffiti that decays.
- `StickerSprayer` node — drop-in component for players. Optional
  auto-input mode tied to a configurable input action.
- `StickerManager` autoload (added automatically by the plugin) — runtime
  API for `place`, `place_by_id`, `spray_from_camera`, `spray_ray`,
  `register_user_sticker`, `clear_all`. Enforces an active-sticker cap so
  graffiti spam can't blow up memory.
- Editor dock — browse the library, double-click to add a `Sticker3D`
  under the selected node.
- 7 template stickers (smiley, heart, star, wanted poster, warning,
  checkmark, "PWNED!").

## Install

Copy `addons/stickering/` into your project and enable **Stickering** under
*Project → Project Settings → Plugins*. The plugin registers a
`StickerManager` autoload and two custom node types (`Sticker3D` and
`StickerSprayer`).

## Editor usage

1. Open the **Stickering** dock (left-bottom by default).
2. Select a `Node3D` in your scene (or just leave the scene root selected).
3. Double-click a sticker — a `Sticker3D` is added as a child. Move and
   rotate it like a regular `Decal`.

You can point the dock at any custom `StickerLibrary` resource by editing
the path field and pressing **Reload**.

## Runtime usage

```gdscript
# Spray whatever the player is looking at:
StickerManager.spray_from_camera(get_viewport().get_camera_3d(), &"smiley")

# Or place explicitly when you already have a hit point + normal:
StickerManager.place_by_id(&"heart", hit.position, hit.normal)

# Make graffiti decay after 30 seconds:
StickerManager.default_lifetime = 30.0

# Clear every runtime-placed sticker:
StickerManager.clear_all()
```

### Player-supplied stickers

If you want players to upload their own images, leave
`StickerManager.allow_user_stickers = true` (the default) and call:

```gdscript
var s := StickerManager.register_user_sticker(
    &"my_tag",
    "/absolute/path/picked/by/file/dialog.png",
    "My Tag",
    Vector2(0.6, 0.6),
)
if s:
    StickerManager.spray_from_camera(camera, s)
```

The image is re-encoded as PNG and saved to `user://stickers/`, with a
4 MiB size cap. Set `allow_user_stickers = false` in shipping builds where
you don't want players importing arbitrary content.

### `StickerSprayer` node

Add a `StickerSprayer` as a child of your camera, set
`current_sticker`, enable `auto_input` and bind the `spray_sticker` input
action — pressing it sprays the current sticker on whatever the camera
looks at. Or call `sprayer.spray()` manually from your own input code.

## Demo

Open the project root in Godot 4.6 and run — the demo scene
(`demo/demo.tscn`) builds a small room, captures the mouse and lets you:

- Move with **WASD/QE**, look with the mouse.
- **1-7** to pick a template sticker.
- **Left mouse** to spray. **Right mouse** to clear all stickers.
- **Esc** to release/recapture the cursor.

## Notes

- Decals require the **Forward+** or **Mobile** renderer. The demo
  project is configured for Forward+.
- Surfaces being stickered need physics colliders if you use
  `spray_from_camera` / `spray_ray`. The demo's `CSG*` nodes set
  `use_collision = true` for this reason.
- Stickers parent themselves to the hit collider when possible, so they
  follow moving geometry (vehicles, doors, …).

