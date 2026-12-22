# Free Fog VFX for Godot 4 (from NIMBLUX)

*Part of the [Free Godot 4 VFX](https://github.com/kai777123/godot-4-free-vfx) collection, MIT licensed.*
<!-- vfxpack:rate -->
If this free pack saved you time, a quick rating on itch helps other Godot devs find it:
https://gennai.itch.io/free-fog-vfx-godot-4/rate?utm_source=github&utm_medium=readme&utm_campaign=fog
<!-- /vfxpack:rate -->

Free version of NIMBLUX. It contains 3D ground fog, one node and three presets:

- `NimbluxFog3D` - ground fog that creeps along the floor, with light halos around nearby
  lamps and an optional WorldEnvironment height fog. Geometry-based, so it looks the same on
  Forward+, Mobile and Compatibility.
- Three presets: `presets/3d/fog_morning.tscn`, `presets/3d/fog_ground_thick.tscn`,
  `presets/3d/fog_night_blue.tscn` - a thin pale veil, a dense grey blanket and a deep blue,
  glowing night fog, different in density, height and color, not just opacity
- `drift` (Vector3, metres per second) sets which way and how fast the fog flows; the presets use about 1 m/s so the mist visibly rolls past
- A demo scene that switches between the three with the keys 1 / 2 / 3

Godot 4.4 or newer. Tested on 4.4.1 and 4.7.2 with Forward+, Mobile and Compatibility.
Released under the MIT License (see [LICENSE](LICENSE)). Version 1.0.

## What the Full version adds

Weather VFX for Godot 4 (https://gennai.itch.io/weather-vfx-godot-4?utm_source=github&utm_medium=readme&utm_campaign=fog) is the full pack this
fog comes from. It adds:

- Drifting fog banks, on top of the ground fog
- 3D rain and snow: drizzle to downpour with ground ripples and splash crowns, snow that
  settles with ground drifts and a coat on upward-facing surfaces
- `NimbluxShelter3D`: rain, snow and fog stop under roofs, in tunnels or indoors
- Wind shared by rain, snow and fog, with gusts and changing direction; wind lines,
  tumbling leaves or cherry petals, dust motes
- Sandstorm, cloud shadows, storm lightning and lens raindrops
- A weather controller: `weather.transition_to(heavy_snow, 10.0)` blends whole weather
  states, with 12 weather profiles
- 2D rain, snow, fog and wind for side view and top-down, with a pixel-art mode
- 32 presets, 3D and 2D showcase scenes, a weather playground and a benchmark scene

The full pack's page has a browser demo. To upgrade, copy its `addons/nimblux_fx/` over
this one; scenes that use the Lite fog keep their saved values.

## What Lite doesn't do

Each of these is in the full version, Weather VFX for Godot 4
(https://gennai.itch.io/weather-vfx-godot-4?utm_source=github&utm_medium=readme&utm_campaign=fog):

- **No fog banks.** The full version adds drifting fog-bank cards on top of the ground fog.
- **The fog never drifts with a shared wind.** In the full version rain, snow and fog follow
  a shared wind with gusts and changing direction, and your own shaders can read it.
- **No rain or snow.** The full version has 3D rain (drizzle to downpour, ground ripples and
  splash crowns) and snow (light flurries to big botan-yuki flakes, with accumulation).
- **The fog is never blocked by a roof.** The full version has `NimbluxShelter3D`: put a box
  under a roof or around a room and nothing is drawn inside it.
- **No wind lines and leaves, sandstorm, cloud shadows, storm lightning or lens raindrops.**
- **No weather changes.** The full version has a weather controller:
  `weather.transition_to(heavy_snow, 10.0)` blends rain, snow, wind, fog, darkness and
  lightning, with 12 weather profiles.
- **No 2D.** The full version has 2D rain, snow, fog and wind for side view and top-down,
  with a pixel-art mode.

To upgrade, copy the full version's `addons/nimblux_fx/` over this one. Scenes that use the
Lite fog keep their saved values.

## Install

Copy `addons/nimblux_fx/` into your project. The node appears in the Add Node dialog
(search "Nimblux"). Open this folder in Godot to run the demo (keys 1 / 2 / 3 or the buttons:
preset).

## Quick start

Drop one of `addons/nimblux_fx/presets/3d/fog_morning.tscn`, `fog_ground_thick.tscn` or
`fog_night_blue.tscn` into your scene. It follows the active camera by itself. From code:

```gdscript
var fog := NimbluxFog3D.new()
add_child(fog)
fog.set_amount_smooth(1.0, 5.0)   # fade the fog in over 5 seconds
```

Common properties: `amount` (0..1), `time_scale`, `fade_time`, `play()` / `stop()`,
`area_size`, `follow_camera`, `follow_target`, `random_seed`, `preview_in_editor`.
Ground fog: `thickness`, `ground_density`, `coverage`, `patch_size`, `radius`, `churn`,
`color`, `emission`, `drift`. Light halos: `light_halos`, `halo_strength`, `halo_size`.
Environment fog: `environment_fog`, `environment_density`, `environment_height`,
`environment_height_density`.

The ground fog is a stack of flat noise layers computed in the vertex/fragment shader, so the
CPU cost does not grow with `layer_count`. On Forward+ and Mobile the layers soften where they
meet geometry (a depth-texture trick); on Compatibility they still draw, just without that
extra softening.

## Support

If something breaks or you have a question, leave a comment on its itch page and I will answer.

## Changelog

- 1.0 - First release.

## Tested

Godot 4.4.1 and 4.7.2, each on Forward+, Mobile and Compatibility. Importing the project and running the demo gave no errors and no warnings.


## License

MIT, like everything in this repository: see [LICENSE](LICENSE). Use it in commercial or non-commercial projects, change it, ship it. `CREDITS.txt` lists where everything came from.
