# Tidal Breaker · water-only rebuild

`demo/water_comparison.tscn`: F6 to see the previous Tidal Roll and the rebuild at the same scale and time.
Side and three-quarter views alternate. 1 = side, 2 = three-quarter, A = auto, Space = replay, P = pause. Left/Right pauses and steps backward/forward by 1/60 s inside the current loop. While paused, switching the camera keeps the current instant, so you can inspect the crest or contact from both angles.
Press I to jump to the impact and pause in the current loop (0.80 s for the wave, or 0.12 s after obstacle contact in the surroundings scene). Compare the same moment with 1 / 2 or step from there with Left / Right.

This GitHub study is additive: the existing default demo and combo are unchanged.

## Visual reference
- [Stevenson-Regla, Rohmer, Barthe and Cani, 2025, Figure 19, p. 13](https://damienrohmer.fr/publications/cache/pdfs/hal-05471896.pdf#page=13): isolated the negative space under the hooked crest, the narrow white tip, and the drop from the hook into a shallow broken front. The board includes cropped author-generated Fig. 19 panels, CC BY, with credit. It is a visual comparison, not frame tracing or a reproduction of the paper's fluid simulator.
- [Daniele Ellimah's water material breakdown](https://80.lv/articles/making-layered-water-vfx-inspired-by-avatar-the-last-airbender): darker body, separate bright foam and erosion. The blue palette, control curves and mask channels are authored here.

## What changed
Five keyed cross-sections deform one mesh from swell to rollover. The deepest body is west of the foam lip; the opening is deliberately readable from the side. Thin trails and wet color move independently of the white cap. The throw begins at the lip; after collapse, a separate shallow foam layer spreads and breaks in place instead of leaving a perfect ring. Approximate sequence after launch: hooked profile ~0.45–0.61 s, collapse ~0.69–0.92 s, runout ~0.85–1.52 s.

`vfx/tidal_breaker/bake_water_maps.py` uses NumPy, Pillow and SciPy. It outputs an RGBA position profile (two bytes per axis) and an RGBA foam/detail mask. In Godot import these packed textures losslessly, with alpha-border repair off.

## Layer recipe to reuse on future 3D effects
| Layer | Main job | What to verify by soloing the layer |
|---|---|---|
| Moving 3D mesh | Main silhouette, motion and weight | The hook and the air gap read without particles or highlights. |
| Mask and material | Separate deep body, bright crest, and the timing of torn foam | The crest is not a white blanket; it breaks first where it curls. |
| Detached particles | Carry momentum away from the lip or contact point | Seeding and birth time put spray around the curl and impact, not ahead of the wave. |
| Ground aftermath | Connect the effect to the floor and show where the motion ended | The shallow wash spreads forward and outlives the main mesh. |

Review the shape / break / aftermath on the same camera. Capture the previous pass under the same conditions. Record the renderer and project version with each study.

## Verification
Godot 4.7.2, Compatibility/OpenGL using Mesa software renderer. The preview was captured from `water_comparison.tscn`. Windows and Godot 4.4 were not tested for this study.

## Impact pass: preserve the curl, add what happens on contact
`demo/water_impact_comparison.tscn`: previous Tidal Breaker on the left, the same wave with contact overlays on the right. This is not the older Tidal Roll comparison. The water profile map, main material and initial droplet paths are unchanged.

- At 0.80 s, two asymmetric near-ground sheets open from the contact point, then tear at their thin edges. The sheet should never obscure the curl ahead of contact.
- A flat foam footprint grows into the travel direction and lasts after the sheet drops. It is not a circular shockwave.
- Small arcs start where selected existing drops physically return to the ground. The time and point use the same ballistic equation as the droplet mesh. These are effects only, not collision or gameplay.
- A/B uses the exported `impact_layers` switch to isolate the added layers. It compares both at the same time, scale and angle; the model remains deterministic when scrubbed.

Reference cue: [Stylization at Pixar, water in Luca](https://renderman.pixar.com/stories/stylization-at-pixar) treats foam silhouette as an art-directed moving layer. This scene uses original, stylized shapes and does not recreate Pixar's simulation. Verification: Godot 4.7.2 Compatibility A/B capture, and `godot --headless --rendering-method gl_compatibility --script res://tools/check_tidal_impact.gd`.

## Surface-flow pass
Open `demo/water_surface_comparison.tscn` for the old shading on the left and the moving surface on the right. Both sides keep the previously approved wave mesh and impact additions. The `surface_flow` switch changes only the material.

- R/G of `wave_current_mask.png` carry the original UV direction field. The flow follows the curl toward the crest and spreads outward across the shoulders.
- B contains broken foam webs; A is a separate band of long surface highlights. A soft shoulder mask and a narrower crest mask keep those details out of the dark back and underside.
- Two short distortion windows are offset by half a cycle and smoothly cross-faded, so the UV restart is hidden. Foam recedes during the existing collapse instead of uniformly covering the whole wave.
- Bake the packed data using `python vfx/tidal_breaker/bake_surface_current.py`. Keep the texture lossless and disable alpha-border repair (A is a highlight mask).

References: [Alex Vlachos, Valve, SIGGRAPH 2010](https://cdn.cloudflare.steamstatic.com/apps/valve/2010/siggraph2010_vlachos_waterflow.pdf), specifically the staggered UV phases, adapted here to authored foam and highlights instead of normals; [Caycee Martindale's water and ripples](https://caycee_martindale.artstation.com/projects/8BNKN6), specifically the distinction between foam and refraction near rocks. The water-attack shader uses no imported reference maps or screen refraction.

Validation: actual side/three-quarter Game view captured on Godot 4.7.2 Compatibility; `godot --headless --rendering-method gl_compatibility --script res://tools/check_tidal_surface.gd` verifies the two versions share geometry timing, droplets, and contact effects. Windows and Godot 4.4 remain untested.

Other references reviewed for the next contact study (not implemented here): [Alice Duarte's render-texture ripple trail and separate foam graph](https://liiceduarte.artstation.com/projects/b55d6m), [Ghislain Girardot's Tropical Diorama technical breakdown](https://www.youtube.com/watch?v=r3mkjFxMgoQ). Useful when testing interactive contacts on actual level geometry, not as justification for adding refraction or full-screen distortion to this effect.

## Surroundings: obstacle, wet mark, and return ripples
`demo/water_surround_comparison.tscn` uses the exact same wave and stone arrangement in both panels. On the right only, a marked obstacle contact adds:
- A thin fan of droplets with a bias along the obstacle face and an outward component from its normal.
- Darkness and a narrow wet sheen in a spreading patch on the flagstones and the lower struck side of the stone.
- Short return ripples where four of the rebound droplets hit the ground.

The study uses an authored contact position, normal and time. It **does not** automatically detect arbitrary world/actor collisions or change the water skill's damage. A game can feed its hit point and normal to the reusable surroundings node. No extra glow, simulation or screen distortion is used.

References: [Caycee Martindale: contact foam and radiating ripples](https://caycee_martindale.artstation.com/projects/8BNKN6), [Sébastien Lagarde: physically based wet surfaces](https://seblagarde.wordpress.com/2013/03/19/water-drop-3a-physically-based-wet-surfaces/), and [Alice Duarte: separate ripple-trail and foam graphs](https://liiceduarte.artstation.com/projects/b55d6m). No reference assets imported.

## Automated regression checks
The Godot smoke workflow runs the three water checks on Linux with the repository's pinned Godot version. It requires the pass marker from each script and fails on engine or script errors or a timeout. To reproduce locally from the repository root:

```sh
godot --headless --import
godot --headless --rendering-method gl_compatibility --script res://tools/check_tidal_impact.gd
godot --headless --rendering-method gl_compatibility --script res://tools/check_tidal_surface.gd
godot --headless --rendering-method gl_compatibility --script res://tools/check_tidal_surround.gd
```

These checks cover scene state and timing. They do not replace a visual comparison in the editor or verify Windows rendering.
