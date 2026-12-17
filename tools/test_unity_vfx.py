"""Synthetic dependency + placement checks. No publisher assets or editor required."""
import io
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import unittest
import zipfile

sys.dont_write_bytecode = True
import scan_unity_vfx as scan

PREFAB, MESH, MATERIAL, SHADER, NESTED, MISSING, GRAPH = [s * 32 for s in "abcde90"]
OBJ = b"v -1 0 0\nv 1 0 0\nv 0 2 3\nf 1 2 3\n"
YAML = """%YAML 1.1
--- !u!1 &1
GameObject:
  m_Name: Test
  m_IsActive: 1
--- !u!4 &4
Transform:
  m_GameObject: {fileID: 1}
  m_LocalPosition: {x: 1, y: 2, z: 3}
  m_LocalRotation: {x: 0, y: 0, z: 0, w: 1}
  m_LocalScale: {x: 1, y: 2, z: 1}
  m_Father: {fileID: 0}
--- !u!198 &5
ParticleSystem:
  m_GameObject: {fileID: 1}
  startDelay:
    serializedVersion: 2
    minMaxState: 0
    scalar: 0.125
    minScalar: 0
  InitialModule:
    enabled: 1
    startLifetime:
      minMaxState: 3
      scalar: 1.5
      minScalar: 0.75
  ShapeModule:
    enabled: 0
  TrailModule:
    enabled: 1
  FutureModule:
    enabled: 1
--- !u!199 &6
ParticleSystemRenderer:
  m_GameObject: {fileID: 1}
  m_Enabled: 1
  m_RenderMode: 5
  m_Materials:
  - {fileID: 0}
  - {fileID: 2100000, guid: MAT, type: 2}
  m_Mesh: {fileID: -999999999999999999, guid: MESH, type: 3}
""".replace("MAT,", MATERIAL + ",").replace("MESH,", MESH + ",")


def package(files):
    out = io.BytesIO()
    with tarfile.open(mode="w:gz", fileobj=out) as tar:
        for guid, path, data in files:
            for name, blob in (("asset", data), ("pathname", path.encode()+b"\n00"),
                               ("asset.meta", b"ModelImporter:\n  globalScale: 0.01\n")):
                member = tarfile.TarInfo(f"./{guid}/{name}")
                member.size = len(blob)
                tar.addfile(member, io.BytesIO(blob))
    return out.getvalue()


def fixture():
    graph = json.dumps({"property": json.dumps({"guid": MESH})}).encode()
    inner = package([(GRAPH, "Assets/FX.vfx", graph), (SHADER, "Assets/A.shadergraph", b"{}")])
    material = ("Material:\n  m_Shader: {fileID: 42, guid: " + SHADER + "}\n"
                "  m_TexEnvs:\n  - _Mask:\n      m_Texture: {fileID: 1, guid: " + MISSING + "}\n")
    return package([(PREFAB, "Assets/FX.prefab", YAML.replace("\n", "\r\n").encode()),
                    (MESH, "Assets/test.obj", OBJ),
                    (MATERIAL, "Assets/test.mat", material.encode()),
                    (NESTED, "Assets/urp.unitypackage", inner)])


class TestConversion(unittest.TestCase):
    def test_scan(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "test.zip"
            with zipfile.ZipFile(path, "w") as z:
                z.writestr("sample.unitypackage", fixture())
                z.writestr("../never-extract.exe", b"fixture")
            parent, nested = scan.scan([path], [PREFAB])["packages"]
            self.assertEqual(list(Path(tmp).iterdir()), [path])
        assets = parent["assets"]
        fx = assets[PREFAB]["emitters"][0]
        self.assertEqual(set(fx["modules"]), {"InitialModule", "FutureModule", "TrailModule"})
        self.assertIn("parameters", fx["modules"]["FutureModule"])
        self.assertEqual(fx["constant_ranges"], {"startDelay": [.125, .125], "startLifetime": [.75, 1.5]})
        self.assertEqual(fx["renderer"]["mode"], "none")
        self.assertEqual(fx["renderer"]["materials"][1]["guid"], MATERIAL)
        self.assertEqual(fx["renderer"]["meshes"]["m_Mesh"]["file_id"], "-999999999999999999")
        self.assertEqual(assets[PREFAB]["unresolved"], [MISSING])
        self.assertEqual(assets[MATERIAL]["textures"]["_Mask"]["guid"], MISSING)
        self.assertIn(f"1:{SHADER}", assets[PREFAB]["closure"])
        self.assertEqual(nested["references"][MESH], 0)
        self.assertEqual(assets[MESH]["import"]["globalScale"], "0.01")
        geometry = assets[MESH]["geometry"]
        self.assertEqual(geometry["aabb"], [[-1, 0, 0], [1, 2, 3]])
        self.assertEqual(geometry["triangle_equivalent"], 1)
        self.assertEqual(geometry["geometry_sha256"], scan.mesh_summary(OBJ+b"usemtl demo\n")["geometry_sha256"])

    def test_never_infer_constants_from_curves(self):
        src = YAML.replace("minMaxState: 0", "minMaxState: 1").replace("m_IsActive: 1", "m_IsActive: 0")
        layer = scan.prefab(src)["emitters"][0]
        self.assertFalse(layer["hierarchy_active"])
        self.assertNotIn("startDelay", layer["constant_ranges"])

    def test_conflicts_and_cycles(self):
        def record(payload, refs):
            return {"extension": ".prefab", "sha256": payload, "refs": refs}
        p = [{"assets": {PREFAB: record("p", [MESH, MATERIAL]), MATERIAL: record("m", [PREFAB])}},
             {"assets": {MESH: record("x", [])}}, {"assets": {MESH: record("y", [])}}]
        scan.resolve(p)
        self.assertEqual(p[0]["references"][MESH], "ambiguous")
        self.assertEqual(p[0]["assets"][PREFAB]["closure"], ["0:" + MATERIAL])

    @unittest.skipUnless(shutil.which("godot"), "Godot not on PATH")
    def test_godot_cues(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)
            (path / "project.godot").write_text("config_version=5\n")
            (path / "sample.unitypackage").write_bytes(fixture())
            data = scan.scan([path / "sample.unitypackage"])
            (path / "manifest.json").write_text(json.dumps(data))
            shutil.copyfile(Path(__file__).with_name("build_vfx_cues.gd"), path / "cues.gd")
            cmd = ["godot", "--headless", "--path", tmp, "--script", "res://cues.gd",
                   "--", str(path / "manifest.json"), "0", PREFAB]
            result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            dest = path / "build" / ("vfx_0_" + PREFAB + ".tscn")
            scene = dest.read_text()
            self.assertIn("Marker3D", scene)
            self.assertIn("0.125", scene)
            self.assertIn("1, 2, -3", scene)
            (path / "play.gd").write_text("""extends SceneTree
func _initialize() -> void:
    call_deferred("probe")

func probe() -> void:
    var top = load("res://build/vfx_0_%s.tscn").instantiate()
    root.add_child(top)
    var cue = top.get_node("T1/Cue0")
    var player = top.get_node("CueSheet")
    player.play("source_start")
    player.advance(0.124)
    if cue.visible or cue.global_position != Vector3(1, 2, -3):
        quit(1)
        return
    player.advance(0.002)
    if not cue.visible:
        quit(2)
        return
    player.seek(0.124, true)
    if cue.visible:
        quit(3)
        return
    player.seek(0.126, true)
    if not cue.visible:
        quit(4)
        return
    print("VFX_TEST_PASS")
    quit(0)
""" % PREFAB)
            check = subprocess.run([*cmd[:5], "res://play.gd"], capture_output=True,
                                   text=True, timeout=30)
            self.assertIn("VFX_TEST_PASS", check.stdout, check.stderr)
            self.assertEqual(check.returncode, 0)
            self.assertNotEqual(subprocess.run(cmd, capture_output=True, timeout=30).returncode, 0)
            self.assertEqual(dest.read_text(), scene)


if __name__ == "__main__":
    unittest.main()
