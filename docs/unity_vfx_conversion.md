# Unity VFX → Godot: dependency map and cue scenes

Use this when the trail looks right but the projectile, flash or smoke does not. First collect **what the source actually draws**. Then build a Godot scene with its original hierarchy and start-delay markers. Only after that should you bind meshes, materials and particle logic.

**What works:** read-only Unity package inventory, reference traversal, OBJ shape signatures and a Godot placement / start-delay scene. **What this is not:** a material compiler, VFX Graph importer, running particle effect or proof of visual parity. The [separate projectile demo](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/pull/18) is a stylized study.

## Run from the repository root

Use Python 3.10+ (standard library), Godot 4 on PATH and packages you have permission to inspect. Test the tools **without** a commercial package first:

```sh
python3 -B tools/test_unity_vfx.py -v
```

The test builds a tiny synthetic package with a triangle, a missing mask, a trailing renderer, a nested graph and a signed 64-bit mesh ID. With Godot installed it saves, reloads and plays the generated scene across the 125 ms cue. Otherwise the Godot test is skipped.

```sh
# 1. List package index, prefab GUID and asset path; write private metadata.
python3 tools/scan_unity_vfx.py ../effects.unitypackage --list-prefabs --out ../refs.json

# 2. Replace 0 and the example GUID with an actual Shuriken prefab from that list.
godot --headless --path . --script res://tools/build_vfx_cues.gd -- ../refs.json 0 aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa

# Optional: retain ordered serialized fields, including curve keys, for one prefab.
python3 tools/scan_unity_vfx.py ../effects.unitypackage --detail aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa --out ../detail.json
```

On Windows, use `py -3` if needed. Supply additional packages **together** before `--out` when dependencies live elsewhere. ZIP wrappers containing plain Unity packages work; unpack RARs separately with a trusted archiver. Neither tool overwrites an existing output. Use only trusted inputs: these are bounded readers, not a security sandbox. They do not install packages, extract archive members to disk or run publisher scripts.

Open `build/vfx_<index>_<guid>.tscn` in Godot. Open **CueSheet → source_start** and scrub. Each `T…` node has a source label, transform ID and local transform. Each `Cue…` is a Marker3D with component, renderer, module and timing metadata. Its visibility changes at a known constant start delay, not necessarily at the first emitted particle. A marker is an editor reference, **not a visible game effect**. Hidden parents, ranged or missing delays and non-unit simulation speeds need manual timing. Confirm play-on-awake, disabled renderers, burst offsets, prewarm, looping and scripts before animating. Pure graphs with no serialized ParticleSystem are rejected.

Keep the reports, detailed parameters and generated scenes private. The JSON includes source names, identifiers and settings. `build/` is ignored here, but copying a scene into a game or exporting it is a separate decision. Do not commit package contents, generated scenes or private reports to this repository.

## Read a report

- `packages[i].assets[guid]`: path, payload hash, extension, text GUID references and selected import hints. See Unity's [asset metadata](https://docs.unity3d.com/6000.0/Documentation/Manual/AssetMetadata.html) and [text format](https://docs.unity3d.com/6000.0/Documentation/Manual/FormatDescription.html). Keep **GUID + signed fileID** together. A fileID is not a Godot surface index.
- `packages[i].references`: same-package first, then matching payloads in other packages. `ambiguous` means competing external payloads, `unresolved` means missing, `builtin_or_null` is a zero-prefix heuristic. Check importer settings separately even if payloads match. Each prefab's `closure` gives reachable `index:guid` keys and `unresolved` collects ambiguous and missing references. A saved property may be unused; inspect shader branches and active hierarchy before treating it as a blocker.
- `emitters` includes inactive objects. For each, inspect `hierarchy_active`, `modules` (enabled or unknown), `renderer`, `settings` and `constant_ranges`. A missing range is **not zero**. Only constant / two-constant delay, lifetime and speed are summarized. `--detail` is repeatable; it retains ordered main and enabled/unknown module fields, not a sampled curve evaluator. Compare module hashes for drift, not cross-engine equivalence.
- Renderer metadata includes alignment, pivot, material slots (including empty slots), mesh references, weights, sorting and vertex streams where serialized. Follow each material to its shader and texture slots. `geometry` reports OBJ position/face counts, triangle equivalent, normal/UV counts, raw min/max bounds and a hash of normalized vertex/UV/normal/face lines. It ignores material declarations and comments. It does **not** validate indices, triangulation, imported units, surface grouping or final shading. FBX needs separate inspection.
- The parser targets common Unity text layouts, not arbitrary YAML. It records other component counts but does not flatten prefab overrides, evaluate graph nodes, resolve all references in custom formats or recover runtime script state. Check nested instances, disabled variants, importer remaps, shader includes, external scripts and editor packages in the matching Unity editor. One nested Unity package level is scanned; deeper nesting and skipped nested archives produce warnings. Size limits include 128 MiB per payload and 4 GiB per uncompressed tar stream.

## Porting checklist

Use a separate record per component and phase: **source ID → feature → Godot node or resource → evidence → matched / custom / missing / unverified**. Keep a disabled layer documented even if omitted from playback. Unknown modules require review; never infer success from a component count.

| Source | Godot implementation and comparison |
| --- | --- |
| [Main, emission, shape](https://docs.unity3d.com/6000.0/Documentation/Manual/ParticleSystemModules.html) | Start with [GPUParticles3D](https://docs.godotengine.org/en/stable/classes/class_gpuparticles3d.html) and [ParticleProcessMaterial](https://docs.godotengine.org/en/stable/classes/class_particleprocessmaterial.html). Separate local/world simulation, start delay, emission duration, lifetime and flight. Rebuild timed bursts, per-distance emission and sub-emitter triggers explicitly when a single emitter cannot represent them. |
| Movement and animation | Check local axes, gravity, velocity, force, drag, collision, color/size/rotation over lifetime and by speed, light, noise and custom data. Convert gradients to GradientTexture1D, scalar tracks to CurveTexture or sampled animation tracks. Preserve tangents, modes, random bounds and correlations; use a custom particle shader or script for unsupported behavior. |
| [Renderer](https://docs.unity3d.com/6000.0/Documentation/Manual/PartSysRendererModule.html) | Bind the actual draw mesh, material slot and vertex channels. Distinguish free, stretched, horizontal and vertical billboards from authored crossed planes and solid geometry. Check sorting, bounds, culling, mesh weights, pivots and view alignment at 0°, 45° and 90°. |
| [Meshes](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) | Verify source OBJ bounds and face layout or inspect FBX in a DCC. Map each fileID to the intended imported subresource and surface; preserve UV seams, normal direction, scale and pivot. The cue transform mirrors Z once: position (x,y,−z), quaternion (−x,−y,z,w). Check importer axis conversion before changing mesh axes or winding again. |
| [Trails](https://docs.unity3d.com/6000.0/Documentation/Manual/PartSysTrailsModule.html) | **Render mode None can still carry a trail.** Rebuild minimum spacing, world history, width, age, UV distance and scrolling independently. [Godot particle trails](https://docs.godotengine.org/en/stable/tutorials/3d/particles/trails.html) require a supported renderer; for Compatibility use an explicit ribbon mesh. Test stopping, turning and teleport resets. |
| [Texture sheet](https://docs.unity3d.com/6000.0/Documentation/Manual/PartSysTexSheetAnimModule.html) | Verify grid, row, start frame, looping, phase and interpolation. Use particle animation settings plus the matching billboard or custom shader. Check [texture imports](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html): color vs mask, alpha, channel packing, wrap, mipmaps, filtering and compression. |
| [Shader Graph](https://docs.unity3d.com/Packages/com.unity.shadergraph@17.0/manual/index.html) and materials | Rebuild UV pan/distortion, vertex streams, noise, ramps, dissolve threshold, alpha, emission, blend and depth state in a [spatial shader](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html). Check black and bright backgrounds. Test refraction with a patterned opaque backplate, not a translucent tint. [Screen reads](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html) do not include all transparent layers. |
| [VFX Graph](https://docs.unity3d.com/Packages/com.unity.visualeffectgraph@17.0/manual/index.html) | Resolve prefab → graph → subgraphs, meshes, textures and exposed overrides. Rebuild spawn, initialize, update, output and events separately. A graph alternate is **not** a missing Shuriken emitter. Never combine both pipelines by default. |

## Field checks: where to look first

These are observations from local source inspection and comparison with [the public study at b0fd7dc](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/tree/b0fd7dca3f73537a144541911a75472225ec27c4), **not** a Unity runtime capture. Across the outer, nested, Electricity and Fire inventories: **729 prefabs and 5,861 serialized particle systems**. A manual check found package-local mesh references needing review in 1 outer, 3 Electricity and 20 Fire prefabs. These are not 24 proven missing meshes: check external packages and inactive variants first. No publisher files are included.

| Package or family | Inventory | Status and next check |
| --- | --- | --- |
| Ultra, outer | 471 prefabs, 2,726 serialized systems; 38 OBJ, 55 FBX, 624 materials | Inventory only. Includes helpers and variants. Of 155 None renderers, inspect each for trails before dropping geometry. |
| Outer sets | Flipbook 213, Stylized 80, Loot 42, Anime Stylized 38, Smoke Bombs 37, Level Up 28, Free Fire 17, Item Pickup 16 | Validate sheet timing; slash orientation; loot/pickup events; separated lightning flashes; smoke impulse, sustained cloud and release; level-up loops; fire masks. In a smoke test, a 3.25 s scene cut removed 20 of 28 puffs still on screen. |
| Nested graph alternate | 58 prefabs: 28 magic, 30 slash/piercing; 67 VFX Graphs, 19 Shader Graphs | No serialized Shuriken systems. All 67 graphs reference outer assets (346 distinct graph/asset pairs). A sphere for a graph hit is not interchangeable with a hemisphere from the other pipeline. |
| Standalone Water / Void | 3 prefabs and 36 / 45 systems respectively | Overlap with outer assets; avoid double-counting. |
| Electricity & Shock / separate Fire | 143 prefabs, 2,450 systems / 57 prefabs, 685 systems | Inventory, not converted. Check mesh modes, sheet rows, glow and dissolve before matching timing. |
| Unreal Anime set | 210 binary assets and one map in a separate inventory | Outside this tool. Requires editor review of Niagara systems, materials, events, blueprint and audio. |

### Projectile review

Counts are **cast / flight / hit** serialized systems, not visible layers. Use separate clocks for cast, travel and time after impact. A 0.70 s cast cue and a trail particle's lifetime are neither proof of flight duration nor a command to restart all effects. The public demo uses its own 0.82 s travel and 0.34 s hit window.

| Style | Count | Evidence and outstanding differences |
| --- | --- | --- |
| Water | 13 / 10 / 13 | Custom splash at +65 ms instead of +50 ms. Check +100 ms sparkles and distortion. Flag inactive material references separately. |
| Fire | 15 / 9 / 15 | Custom impact. Separate the +50 ms flare ring, +100 ms spikes/dark flash and +200 ms main ring rather than starting all at contact. Verify animated dissolve. |
| Void | 18 / 9 / 18 | Custom early distortion. Check the additional +300 ms dark layer. Active spike mesh and material unresolved in the inspected source; do not label a replacement matched. |
| Ice | 14 / 9 / 13 | +100 ms shard delay matches one cue. The public soft head and twin spiral are deliberate substitutions; keep impact shards. Verify +130 ms distortion, +150 ms second flare, +200 ms lens and lingering mist/stars independently. |

For a source-faithful Ice comparison, check the **open-backed curved shell** (201 positions, 200 faces, 380 triangle equivalents) and **two crossed quads** (8 positions, 4 triangle equivalents) separately. A smooth custom head is not the same mesh. A single plane rotating toward the camera is not the crossed pair. Confirm the chosen pipeline: the graph variant also uses crossed planes for Water. Match signed mesh IDs, source orientations and the actual surfaces before comparing screenshots.

The source distortion in these four Shuriken hits begins around +130 ms and lasts about 0.88–0.90 s. Sample contact, +50, +100, +130, +150, +200, +300 and +350 ms, then +1.2 s and the last surviving particle. Use the same camera, distance, exposure, background and frame clock. Isolate the head, ribbon, sparks and hit in turn; record a side view and an orbit. Allow delayed bursts, sub-emitters and trails to finish before resetting the loop. Mark parity **unverified** until both engines have been compared.
