# Tidal Breaker · water-only rebuild

`demo/water_comparison.tscn`: F6 to see the previous Tidal Roll and the rebuild at the same scale and time.
Side and three-quarter views alternate. 1 = side, 2 = three-quarter, A = auto, Space = replay, P = pause.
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
