# Stylized effects: position, direction, textures

`StylizedVfx` plays 32 finished effects by name. Most ship with their own texture files (eight are drawn with noise that Godot generates, marked below), and each is played at a world position and, where it makes sense, in a direction. The effects are third-party work; the few edits are named under [Sources](#sources).

![Each effect at three points and in three directions, with its textures](images/stylized_effects.gif)

![Fire slash, claw, muzzle flashes, fire, dark and lightning effects, and ground warnings](images/stylized_effects_2.gif)

Run `demo/stylized_showcase.tscn` (**F6**): the dot is the position, the arrow is the direction, the images at the bottom are the texture files. The GIFs were recorded in the Compatibility renderer.

## Use

```gdscript
# Name, parent, world position, world direction, size
StylizedVfx.play("slash_steel", self, hand.global_position, -global_basis.z, 1.5)
StylizedVfx.play("lightning_strike", get_tree().current_scene, hit_point)            # default direction: up
StylizedVfx.play("campfire", get_tree().current_scene, hit.position, hit.normal)     # stands on any slope

# Muzzle flash, flying bolt and hit, from A to B
StylizedVfx.shoot(get_tree().current_scene, muzzle.global_position, target_point, _on_hit)

# Another bolt: "laser" (default), "fire" or "dark"
StylizedVfx.shoot(get_tree().current_scene, hand.global_position, target_point, _on_hit, 18.0, 0.7, "fire")

# A beam held between two points, until you let go
var link := StylizedVfx.beam(get_tree().current_scene, tool.global_position, target_point)
link.set_ends(tool.global_position, target.global_position)   # each frame while they move
link.stop()

# The images an effect is drawn with
for path in StylizedVfx.textures("explosion"):
    print(path)
```

One-shots free themselves. A looping effect returns a node: free it when you are done, or make it a child of something that moves.

## Effects

| Name | Direction is | Textures | Loops | Source |
| --- | --- | --- | --- | --- |
| `explosion` | not used (faces the camera) | fireball, smoke plume, spark glint | | seloc0des Explosion Lite |
| `fire_impact` | not used | fireball, smoke puff, spark glint | | seloc0des Elemental Impact Lite |
| `rune_circle` | not used | rune circle, smoke puff, spark glint | | seloc0des Magic Cast Lite |
| `hit_spark` | not used | soft noise | | Emberset Lite |
| `lightning_strike` | surface normal | soft noise | | Emberset Lite |
| `campfire` | surface normal | soft noise, wisp noise | yes | Emberset Lite |
| `loot_beam` | surface normal | soft noise, wisp noise | yes | Emberset Lite |
| `portal` | where it faces | ridge, soft and wisp noise | yes | Emberset Lite |
| `slash_steel` | where the attack goes | spark burst | | Rigmatik |
| `slash_blood` | where the attack goes | droplets, bright splash, dark splash, mist | | Rigmatik |
| `slash_feather` | where the attack goes | feather shape, dissolve mask, highlight | | XSXB-Slash |
| `parry` | where the long sparks fly | star, ring flash, spark, smoke | | XSXB-Slash |
| `parry_light` | not used | star, ring flash, spark | | XSXB-Slash |
| `fire_slash` | where the attack goes | flame | | Priyansh Singh |
| `claw` | where the attack goes | generated noise | | Binbun Battle FX |
| `muzzle_flash` | where the shot goes | flash from the front, from the side, long flame | | Binbun Muzzle Flash |
| `muzzle_flash_long` | where the shot goes | flash from the front, from the side, long flame | | Binbun Muzzle Flash |
| `fire_bolt` | where it flies | generated noise | yes | Binbun Elemental Magic FX |
| `fire_ring` | surface normal | generated noise | yes | Binbun Elemental Magic FX |
| `dark_bolt` | where it flies | generated noise | yes | Binbun Dark Magic FX |
| `dark_orb` | not used | generated noise | yes | Binbun Dark Magic FX |
| `dark_ring` | surface normal | generated noise | yes | Binbun Dark Magic FX |
| `ball_lightning` | not used | generated noise | yes | Binbun Electric FX |
| `zap` | surface normal | generated noise | | Binbun Electric FX |
| `laser_muzzle` | where it points | painted flipbook, sparks | | AnvilFX starter |
| `laser_flight` | where it points | painted flipbook | yes | AnvilFX starter |
| `laser_hit` | where it points | painted flipbook | | AnvilFX starter |
| `repair_beam` | where it points | painted flipbook | yes | AnvilFX starter |
| `repair_aura` | not used (stays upright) | painted flipbook | yes | AnvilFX starter |
| `ping_move` | not used (lies on the ground) | painted flipbook | | AnvilFX starter |
| `ping_attack` | not used (lies on the ground) | painted flipbook | | AnvilFX starter |
| `shell_impact` | not used (stays upright) | painted flipbooks | | AnvilFX starter |

To change a look, open the effect's scene or preset under `addons/` or `effects/` and swap the texture there.

The Muzzle Flash pack has 24 flashes; the other 22 are in `addons/binbun_vfx/muzzle_flash/effects/` and are drawn along +X.

## Ground warnings

`GroundWarning` shows where an attack will land: circle, ring, cone, line or cross. The shape fills until the hit, then calls you back.

```gdscript
# Parent, shape, position, direction, reach in metres, seconds until the hit, callback, ally colour
GroundWarning.warn(self, "cone", global_position, -global_basis.z, 6.0, 1.2, _on_hit)
GroundWarning.warn(self, "circle", target.global_position, Vector3.ZERO, 3.0, 1.0, _on_hit, true)

# Optional, once: draw them on slopes and stairs instead of on a flat plane
GroundWarning.use_floor($Terrain)
```

Demo: `demo/ground_warnings.tscn`. The drawing is Dezimos' constructive telegraphs; `ConTelegraphInstance3D` nodes combine boxes, cylinders and spheres into any other shape, and `ConTelegraphUtils.is_node_in_telegraph()` tests who is inside.

## Known limits

- Without `use_floor()`, two warnings that overlap are drawn twice where their planes overlap, so they look brighter there.
- The dark bolt's head and the fire bolt look very bright without tonemapping.

- The slashes are weapon trails. `StylizedVfx` swings an invisible blade for them; on a real weapon, instance the scene under it as Rigmatik's comments describe.
- In `slash_steel` and `slash_blood` the slash shape is drawn by a shader; the textures are the sparks, droplets and mist. In `slash_feather` the shape comes from the textures.
- To put `slash_feather` on a real weapon, make `vfx/stylized/feather_slash.tscn` a child of it (blade along +Y), move `Hilt` and `Tip` to the blade's ends and call `play()`.
- `parry` has a heat-ripple ring that drew black in the Compatibility renderer, so it is off there. Its clash sound is off by default (`sound` on `vfx/stylized/parry.tscn`).
- `slash_blood` uses sub-emitters, which the Compatibility renderer does not draw: some droplets are missing there.
- The dark multiply layer of the AnvilFX sheets drew as a box in the Compatibility renderer, so it is off (`holdout` 0).

## Sources

| Folder | Author and license | Commit |
| --- | --- | --- |
| `addons/anvilfx`, `effects/anvilfx-starter` | [The Pixel Goblin, AnvilFX](https://github.com/P51moustache/anvilfx), MIT. Its `trials/` folder is **not** MIT and is not included | c7d36ff |
| `addons/emberset` | [jv18creator, Emberset Lite](https://github.com/jv18creator/emberset-lite), MIT | a6c1021 |
| `addons/explosion_vfx_lite` | [Sean Elovirta (seloc0des)](https://github.com/seloc0des/godot-explosion-vfx-lite), MIT | d871925 |
| `addons/elemental_impacts_lite` | [Sean Elovirta (seloc0des)](https://github.com/seloc0des/godot-elemental-impact-vfx-lite), MIT | 55b7d95 |
| `addons/magic_cast_vfx_lite` | [Sean Elovirta (seloc0des)](https://github.com/seloc0des/godot-magic-cast-vfx-lite), MIT | b7ebf91 |
| `addons/rigmatik_sword_slash_vfx` | [Rigmatik](https://github.com/aturkkan94/rigmatik-sword-slash-vfx), **CC BY 4.0**: credit "VFX by Rigmatik, rigmatik.com" in your game. Only the two slashes with image textures are included | bf5bb67 |
| `addons/xsxb_slash` | [XSXB-Slash](https://github.com/sparklecatta-lang/XSXB-Slash), MIT. Its author states that the textures are made with tools or AI, and the clash sounds with AI. One line changed: a type written out in `XsxbParryBurst.gd`, which Godot 4.4.1 could not infer. Only the two example recipes are included | d3c23c8 |
| `addons/binbun_vfx` | [Binbun, Muzzle Flash VFX](https://binbun3d.itch.io/muzzle-flash-vfx), CC0 (free pack) | copy in [godot-3d-player-controller-v3](https://github.com/kirbycope/godot-3d-player-controller-v3) 553ac38 |
| `addons/binbun_vfx_vol2` | Binbun, free versions of [Battle FX](https://binbun3d.itch.io/battle-fx) (claw only), Dark Magic FX, Electric FX and Elemental Magic FX, CC0 (license file in each) | copy in [rogue-gauntlet](https://github.com/arabold/rogue-gauntlet) 36de2c0 |
| `addons/fiery_slash` | [Priyansh Singh, Fiery Slash](https://github.com/priyanshsingh102005/Fiery-Slash-Shader-for-Godot-Dynamic-Sword-Trail-VFX-3D-), MIT; made in [his video tutorial](https://youtu.be/xV3y3iBSbvI) | 23cf87d |
| `addons/constructive_telegraphs` | [Dezimos, Constructive telegraph decals](https://github.com/Dezimos/constructive-telegraph-decals-godot), MIT | 75a80dd |

itch.io downloads could not be fetched directly, so the Binbun files come from the public repositories named above. Only the packs' free versions are used. Changes: folder paths, and the way animation libraries are written, so that Godot 4.4 reads them. Files that no included effect uses were left out.

### Looked at, not included

- [KanaWorks SAKUGA VFX](https://github.com/kanaworksai-hue/kanaworks-sakuga-vfx): 90 hand-drawn flipbooks with a Godot addon. Free to use inside a game with credit (for revenue under USD 1M), but its license forbids redistributing the images as an asset pack, so they cannot be in this repository.
- GDQuest's Godot 4 VFX assets: the art is CC BY-NC-SA (non-commercial).
- [maneki-vfx](https://github.com/francosae/maneki-vfx): MIT, but it needs Godot 4.7 or newer.
- REEBOO's three effects and nojoule's energy shield: MIT, but they are drawn with noise only. REEBOO's are still in `addons/reeboo_vfx/`.
- Binbun's Hit FX, Explosion FX and Magic Projectiles (CC0): they work, but show large white discs in the Compatibility renderer.
- gennai's effects (used elsewhere in this repository): drawn by shaders, without texture files.
