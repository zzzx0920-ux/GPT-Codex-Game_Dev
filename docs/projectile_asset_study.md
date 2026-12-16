# Projectile VFX study: cast, flight, contact

This is a source-structure study, not a port or a visual match. No vendor meshes, textures, shader code, package files, audio, or captures are included.

| Reference | Verified in the supplied files | Godot design takeaway |
| --- | --- | --- |
| Vefects Water Magic (Unity) | Independent cast, projectile and hit prefabs. The flight prefab has mesh, center glow, trail/ribbon and small accents. The hit has separate directional splash and general splash layers. | Keep the splash at the contact point. Give one layer a direction and let smaller drops break up its silhouette. |
| Vefects Void Magic (Unity) | Independent cast, projectile and hit prefabs. Dark accents are separate from the main glow; the contact prefab has separate spikes and ring layers. | Keep the bright contact cue short, and use darker secondary shapes to preserve contrast instead of just increasing emission. |
| Anime Stylized VFX (Unreal) | Archive inventory contains separate FireBall cast, projectile and hit Niagara assets, a projectile Blueprint, and distinct phase SFX. Binary Niagara and Blueprint graphs were not inspected. | Treat movement and lifecycle as gameplay responsibilities; keep phase visuals and sounds replaceable. |

The shared Unity trail shader exposes separate horizontal UV repeat and time-scroll controls. It also uses two channels of a packed texture to contribute to emission. That supports designing both the silhouette and the inner moving detail separately. The shader alone does **not** establish whether the source renderer uses distance-based UVs.

## Original Godot implementation plan

1. **Cast:** attach a brief source cue to the caster socket. Spawn flight only at the release event.
2. **Flight:** track a readable mesh head, a tapered ribbon, and sparse accents independently. In a custom ribbon, assign horizontal UVs from cumulative segment distance divided by tile length so extending the trail does not stretch its pattern. Drive scrolling from the demo clock so pause and frame-step also stop the material.
3. **Contact:** use the confirmed hit position and surface normal to place the flash and accents. Stop emitting from the head; let the old trail recede separately. Keep the expiry/miss path free of the hit burst.
4. **Review:** fix camera and exposure; compare head only, head plus ribbon, and all layers. Check short and long travel, a ground hit and a side hit, and the frame before and after contact. Compare silhouette and timing before increasing brightness.

For built-in trails, see [Godot GPUParticles3D](https://docs.godotengine.org/en/4.4/classes/class_gpuparticles3d.html). For the distance-based tiling concept, see the [Epic Niagara renderer reference](https://dev.epicgames.com/documentation/unreal-engine/render-module-reference-for-niagara-effects-in-unreal-engine). The design above is independent and has not been visually compared with the source effects.
