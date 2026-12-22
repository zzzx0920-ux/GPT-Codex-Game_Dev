# Stylized effects: position, direction, textures

`StylizedVfx` plays 69 finished effects by name. 27 ship with their own texture files; the other 42 are drawn by shaders and noise that Godot generates, marked below, and each is played at a world position and, where it makes sense, in a direction. The effects are third-party work; the few edits are named under [Sources](#sources).

![Each effect at three points and in three directions, with its textures](images/stylized_effects.gif)

![Fire slash, claw, muzzle flashes, fire, dark and lightning effects, and ground warnings](images/stylized_effects_2.gif)

![Sword wave, thrust, ice spikes, level up, loot tiers, bullet hits, dust, fireworks, rain, fireflies, dissolve and shield](images/stylized_effects_3.gif)

![Impact, steel, ice and dark hits, blast, ground slam, meteor, ice burst, summoning circle, charge, heal, buff, level up beam, coins, water splash and four auras](images/stylized_effects_4.gif)

Run `demo/stylized_showcase.tscn` (**F6**): the dot is the position, the arrow is the direction, the images at the bottom are the texture files. The GIFs were recorded in the Compatibility renderer.

## Use

```gdscript
# Name, parent, world position, world direction, size
StylizedVfx.play("slash_steel", self, hand.global_position, -global_basis.z, 1.5)
StylizedVfx.play("lightning_strike", get_tree().current_scene, hit_point)            # default direction: up
StylizedVfx.play("campfire", get_tree().current_scene, hit.position, hit.normal)     # stands on any slope

# Muzzle flash, flying bolt and hit, from A to B
StylizedVfx.shoot(get_tree().current_scene, muzzle.global_position, target_point, _on_hit)

# Another bolt: "laser" (default), "fire", "dark" or "wave"
StylizedVfx.shoot(get_tree().current_scene, hand.global_position, target_point, _on_hit, 18.0, 0.7, "fire")

# Recolour a Binbun effect (sword_wave, thrust, claw, fire, dark and electric ones)
StylizedVfx.tint(StylizedVfx.play("claw", self, hand.global_position, -global_basis.z), Color.CRIMSON)

# A shield around the player that ripples where it is hit
var shield := StylizedVfx.play("shield", player, player.global_position, Vector3.ZERO, 2.0)
StylizedVfx.hit_shield(shield, hit_point)

# Burn a defeated enemy's mesh to ash, starting at the hit
StylizedVfx.dissolve(enemy_mesh, hit_point)

# A beam held between two points, until you let go
var link := StylizedVfx.beam(get_tree().current_scene, tool.global_position, target_point)
link.set_ends(tool.global_position, target.global_position)   # each frame while they move
link.stop()

# Lightning from the first point through each of the others (two to four points)
StylizedVfx.chain(get_tree().current_scene, [hand, enemy_1, enemy_2], _on_hop)

# Any other maneki-vfx effect file, for example a portal
StylizedVfx.play_file("res://addons/maneki_vfx/examples/energy/portal_3d.vfx.json", self, door.global_position)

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
| `sword_wave` | where it flies | generated noise | yes | Binbun Battle FX |
| `thrust` | where the stab goes | generated noise | | Binbun Battle FX, squeezed to a lance |
| `ice_spikes` | where the spikes run | generated | | Frost Lance |
| `level_up` | not used (faces the camera) | star burst, smoke puff, spark glint | | seloc0des Pickup & Buff Lite |
| `shield` | not used | generated noise | yes | nojoule Energy Shield |
| `loot_common`, `loot_uncommon`, `loot_rare`, `loot_epic`, `loot_legendary`, `loot_mythic` | surface normal | generated | yes | Binbun Loot VFX |
| `bullet_concrete`, `bullet_metal`, `bullet_wood` | surface normal | generated | | gennai MUZZLUX |
| `step_dust` | surface normal | generated | | gennai TERRALUX |
| `fireworks` | not used | generated | yes | Didi's Godot Lab |
| `rain`, `fireflies` | not used (fills the area around it) | generated | yes | gennai NIMBLUX, ATMOLUX |
| `laser_muzzle` | where it points | painted flipbook, sparks | | AnvilFX starter |
| `laser_flight` | where it points | painted flipbook | yes | AnvilFX starter |
| `laser_hit` | where it points | painted flipbook | | AnvilFX starter |
| `repair_beam` | where it points | painted flipbook | yes | AnvilFX starter |
| `repair_aura` | not used (stays upright) | painted flipbook | yes | AnvilFX starter |
| `ping_move` | not used (lies on the ground) | painted flipbook | | AnvilFX starter |
| `ping_attack` | not used (lies on the ground) | painted flipbook | | AnvilFX starter |
| `shell_impact` | not used (stays upright) | painted flipbooks | | AnvilFX starter |
| `impact` | not used | generated | | maneki-vfx |
| `hit_steel` | surface normal | generated | | gennai EDGEFLUX |
| `hit_ice` | surface normal | generated | | gennai GLACILUX |
| `hit_dark` | not used (lies flat) | generated | | gennai GLYPHLUX |
| `blast` | surface normal | smoke flipbook | | maneki-vfx |
| `meteor` | surface normal | fire flipbook | | maneki-vfx |
| `ground_slam`, `ice_burst`, `water_splash`, `coins` | surface normal | generated | | maneki-vfx |
| `summon`, `level_up_beam`, `heal` | surface normal | generated | | maneki-vfx |
| `charge_up` | not used | generated | | maneki-vfx |
| `buff` | surface normal | generated | yes | maneki-vfx |
| `aura_poison`, `aura_burn`, `aura_frost`, `aura_curse` | surface normal | generated | yes | maneki-vfx body aura in four palettes (`vfx/status/`) |

To change a look, open the effect's scene or preset under `addons/` or `effects/` and swap the texture there.

The Muzzle Flash pack has 24 flashes; the other 22 are in `addons/binbun_vfx/muzzle_flash/effects/` and are drawn along +X.

## Ground warnings

`GroundWarning` shows where an attack will land: circle, ring, cone, line or cross. The shape fills until the hit, then calls you back.

```gdscript
# Parent, shape, position, direction, reach in metres, seconds until the hit, callback, colour
GroundWarning.warn(self, "cone", global_position, -global_basis.z, 6.0, 1.2, _on_hit)
GroundWarning.warn(self, "circle", target.global_position, Vector3.ZERO, 3.0, 1.0, _on_hit, GroundWarning.ALLY)

# Optional, once: draw them on slopes and stairs instead of on a flat plane
GroundWarning.use_floor($Terrain)
```

Demo: `demo/ground_warnings.tscn`. The drawing is Dezimos' constructive telegraphs; `ConTelegraphInstance3D` nodes combine boxes, cylinders and spheres into any other shape, and `ConTelegraphUtils.is_node_in_telegraph()` tests who is inside.

## Known limits

- Every effect was run in Godot 4.4.1 in the Compatibility and the Forward+ renderer (Forward+ on a software Vulkan driver, so speed on a real GPU was not measured). Colours are richer in Forward+.
- Bullet hits, dust and ice are lit by the scene; without a light they are dark.
- `ice_spikes` builds its crystals in script when it is played: play it once behind a loading screen if the first cast stutters.
- `dissolve()` has the ash style only; the other styles are in gennai's paid pack.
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
| `addons/binbun_vfx_vol2/StatusFX` | Binbun, the body overlay of the free version of [Status FX](https://binbun3d.itch.io/status-fx), CC0 | copy in rogue-gauntlet 36de2c0 |
| `addons/maneki_vfx` | [Pluh Inc., maneki-vfx](https://github.com/francosae/maneki-vfx), MIT. Its docs ask for Godot 4.7; the runtime also works in 4.4.1. What was left out or added: `addons/maneki_vfx/README_included_files.md` | 38e2a71 |
| `addons/fiery_slash` | [Priyansh Singh, Fiery Slash](https://github.com/priyanshsingh102005/Fiery-Slash-Shader-for-Godot-Dynamic-Sword-Trail-VFX-3D-), MIT; made in [his video tutorial](https://youtu.be/xV3y3iBSbvI) | 23cf87d |
| `addons/constructive_telegraphs` | [Dezimos, Constructive telegraph decals](https://github.com/Dezimos/constructive-telegraph-decals-godot), MIT | 75a80dd |

itch.io downloads could not be fetched directly, so the Binbun files come from the public repositories named above. Only the packs' free versions are used. Changes: folder paths, and the way animation libraries are written, so that Godot 4.4 reads them. Files that no included effect uses were left out.
| `addons/binbun_vfx/loot_effects` | Binbun, [Loot VFX](https://binbun3d.itch.io/loot-vfx), CC0 (the free pack's six tiers, grounded) | copy in godot-3d-player-controller-v3 553ac38 |
| `addons/frost_lance` | [358100557, godot-ice-spike-vfx](https://github.com/358100557/godot-ice-spike-vfx), MIT, adapted from LinearAbiltyCastingThreeJS (MIT, notice included). Changed: one call that Godot 4.4 lacks, paths, console messages removed | 937187c |
| `addons/buff_pickup_vfx_lite` | [Sean Elovirta (seloc0des)](https://github.com/seloc0des/godot-pickup-buff-vfx-lite), MIT | 209f0ce |
| `addons/nojoule-energy-shield` | [nojoule, Energy Shield](https://github.com/nojoule/energy-shield), MIT. Changed: it looks at the renderer in use instead of the project setting | cdd6d7f |
| `addons/didi_fireworks` | [Didi-Dev-Lab](https://github.com/ffttasd/Didi-Dev-Lab) firework, CC0. The demo's screen overlay and environment were taken out | fe8bb31 |
| `addons/muzzlux_fx`, `nimblux_fx`, `atmolux_fx`, footfall files in `terralux_fx` (one light colour written out, because the installed core is the fuller one) | [gennai](https://github.com/kai777123/godot-4-free-vfx), MIT; fog from [the fog sample](https://github.com/kai777123/godot-4-free-fog-vfx) (476e7b8) | 7549d83 |
| dissolve files in `addons/cinelux_fx`, with that sample's `cinelux.gd` and `cinelux_meshes.gd` | [gennai, Dissolve](https://github.com/kai777123/godot-4-free-dissolve-vfx), MIT | a85f58c |

In Binbun's Loot VFX one class was renamed (`VFXEffectBinbun`), because REEBOO's pack uses the same name.

### Looked at, not included

- [KanaWorks SAKUGA VFX](https://github.com/kanaworksai-hue/kanaworks-sakuga-vfx): 90 hand-drawn flipbooks with a Godot addon. Free to use inside a game with credit (for revenue under USD 1M), but its license forbids redistributing the images as an asset pack, so they cannot be in this repository.
- GDQuest's Godot 4 VFX assets: the art is CC BY-NC-SA (non-commercial).
- gennai's VULNALUX hits and BLASTLUX dust ring (MIT): the hits are too faint at this size, and the dust covers the whole fight.
- GODOT-VFX-LIBRARY's poison, frozen and burning shaders and Juicee's afterimage (MIT): 2D only.
- [Advanced Hologram](https://github.com/AnnieIsthar/Advance-hologram-shader-AAA) (MIT): not needed, the body overlay serves for the echoes as well.
- The paid versions of Binbun's packs: only the free ones are used here.
- REEBOO's three effects: MIT, drawn with noise only. They are in `addons/reeboo_vfx/`.
- Binbun's Hit FX, Explosion FX and Magic Projectiles (CC0): they work, but show large white discs in the Compatibility renderer.
- gennai's effects (used elsewhere in this repository): drawn by shaders, without texture files.
