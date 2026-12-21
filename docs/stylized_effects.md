# Stylized effects: position, direction, textures

`StylizedVfx` plays 21 finished effects by name. Each one ships with its own texture files, and each is played at a world position and, where it makes sense, in a direction. The effects are third-party work; the one edited line is named under [Sources](#sources).

![Each effect at three points and in three directions, with its textures](images/stylized_effects.gif)

Run `demo/stylized_showcase.tscn` (**F6**): the dot is the position, the arrow is the direction, the images at the bottom are the texture files. The GIF was recorded in the Compatibility renderer.

## Use

```gdscript
# Name, parent, world position, world direction, size
StylizedVfx.play("slash_steel", self, hand.global_position, -global_basis.z, 1.5)
StylizedVfx.play("lightning_strike", get_tree().current_scene, hit_point)            # default direction: up
StylizedVfx.play("campfire", get_tree().current_scene, hit.position, hit.normal)     # stands on any slope

# Muzzle flash, flying bolt and hit, from A to B
StylizedVfx.shoot(get_tree().current_scene, muzzle.global_position, target_point, _on_hit)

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
| `laser_muzzle` | where it points | painted flipbook, sparks | | AnvilFX starter |
| `laser_flight` | where it points | painted flipbook | yes | AnvilFX starter |
| `laser_hit` | where it points | painted flipbook | | AnvilFX starter |
| `repair_beam` | where it points | painted flipbook | yes | AnvilFX starter |
| `repair_aura` | not used (stays upright) | painted flipbook | yes | AnvilFX starter |
| `ping_move` | not used (lies on the ground) | painted flipbook | | AnvilFX starter |
| `ping_attack` | not used (lies on the ground) | painted flipbook | | AnvilFX starter |
| `shell_impact` | not used (stays upright) | painted flipbooks | | AnvilFX starter |

To change a look, open the effect's scene or preset under `addons/` or `effects/` and swap the texture there.

## Known limits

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

### Looked at, not included

- [KanaWorks SAKUGA VFX](https://github.com/kanaworksai-hue/kanaworks-sakuga-vfx): 90 hand-drawn flipbooks with a Godot addon. Free to use inside a game with credit (for revenue under USD 1M), but its license forbids redistributing the images as an asset pack, so they cannot be in this repository.
- GDQuest's Godot 4 VFX assets: the art is CC BY-NC-SA (non-commercial).
- [maneki-vfx](https://github.com/francosae/maneki-vfx): MIT, but it needs Godot 4.7 or newer.
- REEBOO's three effects and nojoule's energy shield: MIT, but they are drawn with noise only. REEBOO's are still in `addons/reeboo_vfx/`.
- gennai's effects (used elsewhere in this repository): drawn by shaders, without texture files.
