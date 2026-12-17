# Projectile layer study

Open `demo/projectile_layers.tscn` in Godot and press F6. Press **1 / 2 / 3** to toggle the 3D head, trail or impact. **4 / 5 / 6 / 7** select Water, Fire, Void and Ice. **Space** replays, **T** switches between the generated masks and flat data, **P** pauses and **J** freezes the first flash and **I** the later hit layers. **D** toggles Void refraction.

The original demo slows the projectile during flight but retains the same world-length ribbon once it has traveled far enough. The trail uses two genuinely 3D tapered tube surfaces. Their longitudinal UVs and stripe accents are computed from traveled distance, not frame history. The main shapes use the same banded toon shader as the gallery, with perspective framing, a matte stage, a shadow-casting light, and a short light at contact. At 0.82 s, the head and ribbon disappear, and separate impact geometry appears at the sampled endpoint for up to 0.34 s. The target is a timing reference, not a physics collider. No game scene, imported effect asset or third-party shader is used.

## Four effect styles

| Style | Flight | Contact |
| --- | --- | --- |
| Water | Rounded teal core, rippling ribbon, trailing droplets | Directional splash with arcing droplets and a flattened ripple |
| Fire | Elongated hot core, flickering ribbon, ascending embers | Brief expanding shock ring and rising flame fragments |
| Ice | Smooth blue core, separate soft halo and a double spiral | Cold flash, then a fan of ten crystal shards and mist |
| Void | Dark faceted core and a bright moving crest on two crossed ribbons | Two offset rings, a dark flash and restrained radial spikes |

The lab uses deterministic motion and a marker at a fixed endpoint, not gameplay collision. All four effects share flight timing and camera so their shapes can be compared. No vendor textures or meshes are needed.

## Inspect the Ice shot

Press **7**, then **F**. The clock stops at **0.32 s**. Tap **←** or **→** to move the perspective camera by 15° without advancing either the geometry or the shader. **R** restores the home view. **Space** rewinds while retaining the pause state; **P** resumes playback.

1. **Core.** Toggle **2** to hide the trail. The [Ice shader](../vfx/shared/shaders/vfx_projectile_ice.gdshader) samples the flight mask in two local directions on a smooth sphere. The viewing angle attenuates the outline. A second, larger sphere supplies a faint halo. Neither sphere writes depth or casts a solid shadow.
2. **Trail.** Restore **2**, then hide the head with **1**. The two tapered tubes wind around the shot axis half a turn apart. Their centers converge at the leading edge. **T** removes the texture detail without replacing the geometry. UV travel follows distance; the filaments scroll on the sampled clock.
3. **Hit.** Press **J** (+35 ms) to see the flash, then **I** (+125 ms) for the shatter. At +100 ms the flash hands off to mist and ten pointed meshes that spread in depth and fall away. Nothing remains after +340 ms. **3** hides every contact layer, including the light.

The [viewport capture](images/projectile_ice_preview.gif) combines a cropped orbit at a fixed time with a wider pass sampled at 36 frames per second and played back at 16. The Ice study borrows the separation of core, glow, trail and delayed debris from the reference workflow. The spiral, textures and timings are original; this is not a converted Unity prefab.

## Impact timing and screen refraction

The DragonFly comparison exposed a compositing difference, not just a mask difference. The demo now separates the Water cue into a brief white flash at contact and a directional splash that starts **65 ms later**. The two are independently animated: the flash shrinks out while the splash grows and erodes. The timing values are this study's own choices.

Void adds a low-luminance center with a violet edge, separate from the two 3D rings. A second camera-facing quad distorts pixels behind the hit, starting 32 ms after contact. It reads the **opaque scene copy**, does not tint it, and does not affect HUD or other transparent effects. The shader uses a local radial/tangential offset measured in viewport pixels, with a fade at the edge. This is an original screen-space implementation, not the vendor's shader. Fire is unchanged.

- **J** freezes the initial impact at +35 ms; **I** freezes the later impact at +125 ms.
- **D** toggles Void's refraction without changing the dark flare or hit rings. Compare at the same frame against the target's straight opaque edge.
- **T** still toggles packed texture data; the two new impact shaders are independent of that control.

![Matched Godot renders: early water flash versus later splash, Void refraction off versus on, and unchanged Fire](images/projectile_impact_phase_comparison.png)

The matched Void frames freeze all other layers and change only the refraction quad. In this 640 × 360 capture, 4,555 pixels exceeded four RGB levels of difference and all changes were bounded to the impact region, including the straight target edge. Fire was pixel-identical at three matched frames.

## Reference-driven correction

The first Godot pass had visible diamonds or droplets, but it omitted the area-filling silhouette of the source water hit. On rereading the package, the directional splash material was confirmed on a plane mesh, separate from the glow, chromatic flare and distortion layers. The replacement uses a dedicated original splash sheet with a connected trough, seven asymmetrically tapering strokes, and detached drops. It opens backward toward the caster in this lab. The compact flash and floor ripple remain separate. Its third PNG is a full 256 × 256 texture rather than a tile atlas and uses a dedicated shader for the age-dependent contour. This implementation does not reproduce the vendor's screen distortion.

The Void reference had a continuous wavy glow texture on a ribbon independent of the dark core, not a fully shaded luminous tube. The Void profile now uses two intersecting ribbon strips with a concentrated scrolling wave crest, a dark core, and a brief second offset ring on contact. Water and Fire continue using the tapered 3D tube geometry. Fire's behavior and its texture tile are unchanged in this pass.

For review, freeze on flight and near contact. Hide the head or trail independently, or toggle **T** to see how the new splash shape and wave crest depend on the masks. Compare both the visible outline and the order in which it erodes. All source textures, shaders and physics behavior remain original to the study; no vendor asset files are included.

## Texture workshop: from asset observation to original masks

The inspected Unity shader has separate horizontal tiling and time scrolling: its U coordinate is tiled by `TrailScale` and offset using time multiplied by `TrailSpeed`. Texture detail from the R and G channels contributes to emission, modulated by material intensity and particle tint/alpha. Water's hit keeps directional splash, droplets and flare separate; Void separates the ring, spikes and dark accents. Those observations do not establish how the vendor's renderer generated its UVs. The Unreal archive only confirmed asset separation by phase; its binary node graphs were not inspected.

This study incorporates those **techniques**, not any vendor files. Both masks below are independently authored using analytic curved bands and periodic value noise. The channel assignments are original and are not compatible with the vendor shader.

| Channel | What it controls in the Godot shader |
| --- | --- |
| R | Main body density and contour |
| G | Thin bright detail: foam ridge, hot filament or facet edge |
| B | Local erosion order when contact breaks up |
| A | Coverage, combined with a geometry fade along the trail |

Each PNG is a **256 × 256** atlas. Its **128 × 128** tiles are Water (top-left), Fire (top-right), Void (bottom-left), and Ice (bottom-right). Two duplicate edge pixels protect the tile during bilinear sampling. The shader samples between texel centers with linear filtering and does not apply `source_color` to mask data. For this atlas study do not add mipmapping or switch to lossy compression without checking the tile borders. Color comes from material parameters, not from the PNG RGB.

| File | Study use |
| --- | --- |
| [Generator](../tools/generate_projectile_masks.py) | Rebuild the three PNGs; inspect the four style branches in `flight` and `contact`. |
| [Flight mask](../vfx/shared/textures/projectile_flight_mask.png) · [Contact mask](../vfx/shared/textures/projectile_contact_mask.png) · [Directional splash mask](../vfx/shared/textures/projectile_water_splash_mask.png) | Inspect RGBA channels separately in any image editor. |
| [Godot shader](../vfx/shared/shaders/vfx_projectile_atlas.gdshader) | Read atlas tiles, scroll longitudinal UVs on flight, and erode the contact layer based on age. |
| [Demo controller](../demo/projectile_layers.gd) | Owns the sampled playback clock and connects the two materials to separate phase layers. |

### Reproduce and compare

```sh
python3 tools/generate_projectile_masks.py
python3 tools/generate_projectile_masks.py --check
godot --headless --path . --import
godot --headless --path . --script res://tools/check_projectile_layers.gd
```

Open the scene with **F6**, use **4–7** to choose an element and **T** to compare packed masks against flat data without replacing any mesh or camera. Use **P** to freeze the trail, **I** for contact, and **1–3** to isolate the layers. To experiment, change one shape function, rebuild, and compare at the same time and angle. The trail's distance UVs and the independent time offset are separate controls; an application can pass a different flight time without scaling a given ribbon segment's UVs. The hit timing uses a scripted contact point, not a collision object.

## Source study and limits

- Local Unity Vefects Water and Void sources separate cast, projectile and hit prefabs. Projectile layers include a mesh, center glow, trail and accents. The shared shader has independent horizontal UV repetition and time scrolling, with packed emissive detail. The source trail's distance mapping was **not** confirmed from its shader alone. This demo independently chooses distance-based UVs.
- Water's hit separates directional splash from flare and droplets. Void uses a different combination of ring, spikes, and darker accents. The Godot effects are original interpretations, not vendor recreations.
- Local Unreal Anime Stylized VFX inventory listed separate FireBall Niagara cast/projectile/hit assets alongside Blueprint and sound assets. The binary Niagara graphs were **not** inspected.

[Godot particles reference](https://docs.godotengine.org/en/4.4/classes/class_gpuparticles3d.html) · [Epic Niagara render modules, including ribbon UV distance options](https://dev.epicgames.com/documentation/unreal-engine/render-module-reference-for-niagara-effects-in-unreal-engine)

Run the automated scene check from the project root with `godot --headless --script res://tools/check_projectile_layers.gd`. This checks scene state, depth of the trail bounds, and impact cleanup. The README motion preview was captured separately from a running Godot Compatibility viewport, not synthesized from the state checks.
