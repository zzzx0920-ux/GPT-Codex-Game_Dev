# Projectile layer study

Open `demo/projectile_layers.tscn` in Godot and press F6. Press **1 / 2 / 3** to isolate the faceted 3D head, volumetric trail, or timed impact ring. **4 / 5 / 6** switch Water, Fire, and Void. **Space** replays, **P** pauses and **I** pauses immediately after contact.

The original demo slows the projectile during flight but retains the same world-length ribbon once it has traveled far enough. The trail uses two genuinely 3D tapered tube surfaces. Their longitudinal UVs and stripe accents are computed from traveled distance, not frame history. The main shapes use the same banded toon shader as the gallery, with perspective framing, a matte stage, a shadow-casting light, and a short light at contact. At 0.82 s, the head and ribbon disappear, and separate impact geometry appears at the sampled endpoint for up to 0.34 s. The target is a timing reference, not a physics collider. No game scene, imported effect asset or third-party shader is used.

## Three effect styles

| Style | Flight | Contact |
| --- | --- | --- |
| Water | Rounded teal core, rippling ribbon, trailing droplets | Directional splash with arcing droplets and a flattened ripple |
| Fire | Elongated hot core, flickering ribbon, ascending embers | Brief expanding shock ring and rising flame fragments |
| Void | Dark faceted core against a purple shell and orbiting flecks | Rotating ring and radially oriented spikes |

The lab uses deterministic motion and a marker at a fixed endpoint, not gameplay collision. The three effects share flight timing and camera so their shapes can be compared. No vendor textures or meshes are needed.

## Source study and limits

- Local Unity Vefects Water and Void sources separate cast, projectile and hit prefabs. Projectile layers include a mesh, center glow, trail and accents. The shared shader has independent horizontal UV repetition and time scrolling, with packed emissive detail. The source trail's distance mapping was **not** confirmed from its shader alone. This demo independently chooses distance-based UVs.
- Water's hit separates directional splash from flare and droplets. Void uses a different combination of ring, spikes, and darker accents. The Godot effects are original interpretations, not vendor recreations.
- Local Unreal Anime Stylized VFX inventory listed separate FireBall Niagara cast/projectile/hit assets alongside Blueprint and sound assets. The binary Niagara graphs were **not** inspected.

[Godot particles reference](https://docs.godotengine.org/en/4.4/classes/class_gpuparticles3d.html) · [Epic Niagara render modules, including ribbon UV distance options](https://dev.epicgames.com/documentation/unreal-engine/render-module-reference-for-niagara-effects-in-unreal-engine)

Run the automated scene check from the project root with `godot --headless --script res://tools/check_projectile_layers.gd`. This checks scene state, depth of the trail bounds, and impact cleanup. The README GIF was captured separately from a running Godot Compatibility viewport, not synthesized from the state checks.
