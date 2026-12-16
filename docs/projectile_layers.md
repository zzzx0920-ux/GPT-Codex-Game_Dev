# Projectile layer study

Open `demo/projectile_layers.tscn` in Godot and press F6. Press **1 / 2 / 3** to isolate the faceted 3D head, crossed ribbon, or timed impact ring. **Space** replays, **P** pauses and **I** pauses immediately after contact.

The original demo slows the projectile during flight but retains the same world-length ribbon once it has traveled far enough. Ribbon UVs are computed from traveled distance, and the visible stripe accents use distance rather than frame history. At 0.82 s, the head and ribbon disappear, and a separate 0.34 s impact appears at the sampled endpoint. The target is a timing reference, not a physics collider. No game scene, imported effect asset or third-party shader is used.

## Source study and limits

- Local Unity Vefects Water and Void sources separate cast, projectile and hit prefabs. Projectile layers include a mesh, center glow, trail and accents. The shared shader has independent horizontal UV repetition and time scrolling, with packed emissive detail. The source trail's distance mapping was **not** confirmed from its shader alone. This demo independently chooses distance-based UVs.
- Water's hit separates directional splash from flare and droplets. Void uses a different combination of ring, spikes, and darker accents. This demo uses a single original ring to isolate hit timing and is not a vendor effect recreation.
- Local Unreal Anime Stylized VFX inventory listed separate FireBall Niagara cast/projectile/hit assets alongside Blueprint and sound assets. The binary Niagara graphs were **not** inspected.

[Godot particles reference](https://docs.godotengine.org/en/4.4/classes/class_gpuparticles3d.html) · [Epic Niagara render modules, including ribbon UV distance options](https://dev.epicgames.com/documentation/unreal-engine/render-module-reference-for-niagara-effects-in-unreal-engine)

Run the automated scene check from the project root with `godot --headless --script res://tools/check_projectile_layers.gd`. This checks scene state, not visual parity or rendered output.
