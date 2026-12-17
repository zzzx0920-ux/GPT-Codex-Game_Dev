#!/usr/bin/env python3
"""Read Unity VFX references without installing packages. Python 3.10+."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import gzip
import io
import json
import math
from pathlib import Path, PurePosixPath
import re
import tarfile
import zipfile

# Bounds are per archive, not a guarantee against hostile input. Never extract paths.
MIB = 1 << 20
LIMIT = 128 * MIB
GUID = r"[0-9a-fA-F]{32}"
MEMBER = re.compile(rf"(?:\./)*({GUID})/(asset|asset\.meta|pathname)$")
REFERENCE = re.compile(rf'\bguid["\x27]?\s*:\s*["\x27]?({GUID})\b', re.I)
DOC = re.compile(r"^--- !u!\d+ &(-?\d+)(?: stripped)?\n(\w+):", re.M)
MODULE = re.compile(r"^  (\w+Module):[ \t]*\n", re.M)
ENABLED = re.compile(r"^    enabled: (\d+)", re.M)
FILES = {".prefab", ".mat", ".asset", ".shadergraph", ".shadersubgraph",
         ".vfx", ".vfxoperator", ".vfxblock", ".anim", ".controller", ".unity"}
MODES = ["billboard", "stretched", "horizontal", "vertical", "mesh", "none"]
MESH = re.compile(r"^  (m_Mesh\d*): (\{.+\})", re.M)
MATERIALS = re.compile(r"^  m_Materials:\n((?:  - \{.+\}\n)+)", re.M)
FILE_ID = re.compile(r"\bfileID:\s*(-?\d+)")
PROPERTIES = re.compile(r"^  (\w+): (.+)$", re.M)
CURVE = re.compile(r"(?m)^ +(startDelay|startLifetime|startSpeed):\n"
                   r"(?: +serializedVersion: \d+\n)? +minMaxState: (\d+)\n"
                   r" +scalar: (\S+)(?:\n +minScalar: (\S+))?")
TEXTURE_SLOT = re.compile(r"(?m)^ +-[ ]+(\w+):\n +m_Texture: (\{.+\})$")
AXIS = re.compile(r"\b([xyzw]): ([^,}]+)")


def vector(value, dimensions):
    axes = dict(AXIS.findall(value))
    if not all(k in axes for k in dimensions):
        return None
    v = [float(axes[k]) for k in dimensions]
    return v if all(math.isfinite(c) for c in v) else None


def link(value):
    # Keep fileIDs as strings: JSON readers often round 64-bit integers.
    fid, guid = FILE_ID.search(value), REFERENCE.search(value)
    return {"file_id": fid[1] if fid else None, "guid": guid[1].lower() if guid else None}


def mesh_summary(raw):
    """Source topology; no coordinates, indices or images are exported."""
    geometry_hash = sha256()
    lo, hi, faces, vertices, uv, normals = [math.inf]*3, [-math.inf]*3, Counter(), 0, 0, 0
    for line in io.BytesIO(raw):
        p = line.partition(b"#")[0].split()
        if not p:
            continue
        if p[0] in (b'v', b'vt', b'vn', b'f'):
            geometry_hash.update(b" ".join(p) + b"\n")
        if p[0] == b"v" and len(p) >= 4:
            xyz = list(map(float, p[1:4]))
            if not all(math.isfinite(v) for v in xyz):
                raise ValueError("non-finite OBJ vertex")
            lo, hi = list(map(min, lo, xyz)), list(map(max, hi, xyz))
            vertices += 1
        elif p[0] == b"f" and len(p) >= 4:
            faces[len(p)-1] += 1
        elif p[0] == b"vt":
            uv += 1
        elif p[0] == b"vn":
            normals += 1
    return {"geometry_sha256": geometry_hash.hexdigest(),
            "positions": vertices, "faces": sum(faces.values()),
            "triangle_equivalent": sum((n-2)*count for n, count in faces.items()),
            "uv": uv, "normals": normals, "aabb": [lo, hi] if vertices else None}


def renderer(body):
    p = dict(PROPERTIES.findall(body))
    mode = int(p.get("m_RenderMode", -1))
    slots = MATERIALS.search(body)
    return {
        "enabled": p.get("m_Enabled", "1") == "1",
        "mode": MODES[mode] if 0 <= mode < len(MODES) else "unknown",
        "alignment": p.get("m_RenderAlignment"),
        "mesh_distribution": p.get("m_MeshDistribution"),
        "weights": {k: v for k, v in p.items() if k.startswith("m_MeshWeighting")},
        "pivot": vector(p.get("m_Pivot", ""), "xyz"),
        "sorting_order": p.get("m_SortingOrder"),
        "vertex_streams": p.get("m_VertexStreams"),
        "trail_streams": p.get("m_TrailVertexStreams"),
        "materials": [link(line) for line in slots[1].splitlines()] if slots else [],
        "meshes": {k: link(v) for k, v in MESH.findall(body) if link(v)["file_id"] != "0"},
    }


def emitter(body, detail=False):
    spans = list(MODULE.finditer(body))
    main = body[:spans[0].start()] if spans else body
    layers = {}
    for i, item in enumerate(spans):
        end = spans[i+1].start() if i+1 < len(spans) else len(body)
        flag = ENABLED.search(body, item.end(), end)
        if flag and flag[1] == "0":
            continue
        block = body[item.end():end]
        layers[item[1]] = {
            "state": "enabled" if flag else "unknown",
            "sha256": sha256(block.encode()).hexdigest(),
        }
        if detail:
            # Ordered entries retain duplicate keys in curves/bursts and their indentation.
            layers[item[1]]["parameters"] = [line for line in block.splitlines()
                                            if line.strip()]
        if item[1] == "InitialModule":
            main += block
    fields = dict(PROPERTIES.findall(main))
    curves = {}
    for key, mode, high, low in CURVE.findall(main):
        if mode in ("0", "3") and (mode == "0" or low):
            values = [float(low if mode == "3" else high), float(high)]
            if all(math.isfinite(v) for v in values):
                curves[key] = values
    preamble = body[:spans[0].start()] if spans else body
    return {"modules": layers, "constant_ranges": curves,
            **({"main_parameters": preamble.splitlines()} if detail else {}),
            "settings": {k: fields[k] for k in ("lengthInSec", "simulationSpeed", "looping",
                         "playOnAwake", "prewarm", "moveWithTransform", "scalingMode")
                         if k in fields}}


def prefab(data, detail=False):
    objects, transforms, renderers, layers, other = {}, {}, {}, [], Counter()
    components = list(DOC.finditer(data))
    for i, mark in enumerate(components):
        cid, kind = mark.groups()
        end = components[i+1].start() if i+1 < len(components) else len(data)
        body = data[mark.end():end]
        fields = dict(PROPERTIES.findall(body[:1000]))
        go = link(fields.get("m_GameObject", ""))["file_id"]
        if kind == "GameObject":
            fields = dict(PROPERTIES.findall(body))
            objects[cid] = {"name": fields.get("m_Name", ""), "active": fields.get("m_IsActive") == "1"}
        elif kind in ("Transform", "RectTransform"):
            fields = dict(PROPERTIES.findall(body))
            transforms[cid] = {
                "go": go, "parent": link(fields.get("m_Father", ""))["file_id"],
                "position": vector(fields.get("m_LocalPosition", ""), "xyz"),
                "rotation": vector(fields.get("m_LocalRotation", ""), "xyzw"),
                "scale": vector(fields.get("m_LocalScale", ""), "xyz")}
        elif kind == "ParticleSystemRenderer":
            renderers[go] = renderer(body)
        elif kind == "ParticleSystem":
            layers.append({"component": cid, "go": go, **emitter(body, detail)})
        else:
            other[kind] += 1
    by_go = {v["go"]: k for k, v in transforms.items()}
    for tid, node in transforms.items():
        node.update(objects.get(node["go"], {"name": "", "active": None}))
    for fx in layers:
        fx["renderer"] = renderers.get(fx["go"])
        node_id = fx["transform"] = by_go.get(fx["go"])
        seen, state = set(), True
        while node_id != "0":
            if node_id not in transforms or node_id in seen:
                state = None
                break
            seen.add(node_id)
            node = transforms[node_id]
            if not node["active"]:
                state = node["active"]
                break
            node_id = node["parent"]
        fx["hierarchy_active"] = state
    return {"transforms": transforms, "emitters": layers, "other_components": dict(other)}


def entry(path, payload, meta, detail=False):
    ext = PurePosixPath(path).suffix.lower()
    info = {"path": path, "extension": ext, "sha256": sha256(payload).hexdigest()}
    refs = set()
    if ext in FILES:
        if b"\0" in payload[:1024]:
            info["manual"] = "binary serialization"
        else:
            data = payload.decode("utf-8-sig", "replace").replace("\r\n", "\n")
            refs.update(REFERENCE.findall(data.replace('\\"', '"')))
            if ext == ".prefab":
                if DOC.search(data):
                    info.update(prefab(data, detail))
                else:
                    info["manual"] = "unrecognized prefab"
            if ext in (".shadergraph", ".vfx", ".vfxoperator", ".vfxblock", ".shadersubgraph"):
                info["manual"] = "graph: inspect in matching editor"
            if ext == ".mat":
                info["textures"] = {name: link(ref) for name, ref in TEXTURE_SLOT.findall(data)}
                info["shader"] = link(dict(PROPERTIES.findall(data)).get("m_Shader", ""))
    if ext == ".obj":
        info["geometry"] = mesh_summary(payload)
    if ext == ".fbx":
        info["manual"] = "verify geometry and submeshes in DCC"
    info.update(import_settings(meta))
    info["refs"] = sorted({g.lower() for g in refs})
    return info


def import_settings(meta):
    info = {}
    if meta:
        raw = meta.decode("utf-8-sig", "replace")
        info["import"] = {k: v for k, v in re.findall(
            r"(?m)^ +(sRGBTexture|textureType|globalScale|useFileScale|generateSecondaryUV|"
            r"bakeAxisConversion|filterMode|wrapU|wrapV|enableMipMap): ([\d.eE+-]+)", raw)}
    return info


def scan_package(src, label, reports, depth=0, detail=()):
    report = {"package": label, "assets": {}, "warnings": []}
    reports.append(report)
    pending, total = {}, 0
    assets = report["assets"]
    with gzip.GzipFile(fileobj=src) as gz, tarfile.open(
            fileobj=gz, mode="r|", bufsize=128*1024) as archive:
        for number, member in enumerate(archive):
            pos = member.offset_data + member.size
            if member.size < 0 or pos > 4*1024*MIB or number >= 80000:
                raise ValueError(f"archive limit: {label}")
            if not member.isfile():
                continue
            match = MEMBER.fullmatch(member.name)
            if not match:
                continue
            guid, kind = match[1].lower(), match[2]
            item = pending.setdefault(guid, {})
            if kind in item or (guid in assets and kind != "asset.meta"):
                raise ValueError(f"duplicate {kind}: {guid}")
            if member.size > LIMIT or (kind != "asset" and member.size > MIB):
                raise ValueError(f"member too large: {guid}/{kind}")
            total += member.size
            if total > 512*MIB:
                raise ValueError("too many out-of-order package members")
            item[kind] = archive.extractfile(member).read()
            if kind == "asset.meta" and guid in assets:
                assets[guid].update(import_settings(item[kind]))
            if "pathname" not in item or "asset" not in item:
                continue
            path = item["pathname"].decode("utf8", "replace").split("\n")[0].rstrip("\r\0")
            payload = item["asset"]
            assets[guid] = entry(path, payload, item.get("asset.meta"), guid in detail)
            total -= sum(map(len, pending.pop(guid).values()))
            if path.lower().endswith(".unitypackage"):
                if depth == 0 and len(reports) < 32:
                    scan_package(io.BytesIO(payload), label + " > " + path, reports, depth + 1, detail)
                else:
                    report["warnings"].append(f"nested package not opened: {path}")
    if not assets:
        raise ValueError(f"no Unity assets found in {label}")
    for guid, row in pending.items():
        if "asset" in row:
            report["warnings"].append(f"asset without pathname: {guid}")


def resolve(reports):
    by_guid = defaultdict(list)
    for idx, package in enumerate(reports):
        for guid, item in package["assets"].items():
            by_guid[guid].append((idx, item))
    for idx, package in enumerate(reports):
        counts, refs = Counter(), {}
        for item in package["assets"].values():
            counts[item["extension"]] += 1
            for guid in item["refs"]:
                if guid in refs:
                    continue
                candidates = by_guid.get(guid, ())
                if guid in package["assets"]:
                    refs[guid] = idx
                elif guid.startswith("0000000000000000"):
                    refs[guid] = "builtin_or_null"
                elif not candidates:
                    refs[guid] = "unresolved"
                elif len({it["sha256"] for _, it in candidates}) == 1:
                    refs[guid] = candidates[0][0]
                else:
                    refs[guid] = "ambiguous"
        package["references"] = refs
        package["counts"] = dict(sorted(counts.items()))
    for idx, package in enumerate(reports):
        for guid, item in package["assets"].items():
            if item["extension"] != ".prefab":
                continue
            # Follow nested prefab/material/graph dependencies, including cycles.
            seen, unresolved = set(), set()
            todo = [(idx, guid)]
            while todo:
                parent, key = todo.pop()
                if (parent, key) in seen:
                    continue
                seen.add((parent, key))
                source = reports[parent]
                for target in source["assets"][key]["refs"]:
                    destination = source["references"][target]
                    if isinstance(destination, int):
                        todo.append((destination, target))
                    elif destination != "builtin_or_null":
                        unresolved.add(target)
            item["unresolved"] = sorted(unresolved)
            item["closure"] = sorted(f"{i}:{g}" for i, g in seen if (i, g) != (idx, guid))
    return {"schema": "vfx_refs_v1", "packages": reports}


def scan(files, detail=()):
    reports = []
    for path in files:
        if path.suffix.lower() == ".unitypackage":
            with path.open("rb") as stream:
                scan_package(stream, path.name, reports, detail=detail)
        elif path.suffix.lower() == ".zip":
            with zipfile.ZipFile(path) as z:
                packages = [m for m in z.infolist() if m.filename.lower().endswith(".unitypackage")]
                if not 1 <= len(packages) <= 20:
                    raise ValueError(f"expected 1–20 Unity packages in {path.name}")
                for m in packages:
                    if m.file_size > 1024*MIB:
                        raise ValueError("inner package too large")
                    with z.open(m) as stream:
                        scan_package(stream, m.filename, reports, detail=detail)
        else:
            raise ValueError(f"expected .unitypackage or .zip: {path.name}")
    return resolve(reports)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("sources", type=Path, nargs="+")
    cli.add_argument("--out", type=Path, required=True, help="New local JSON manifest")
    cli.add_argument("--list-prefabs", action="store_true", help="Show package number, GUID and path")
    cli.add_argument("--detail", action="append", default=[], metavar="GUID",
                     help="Keep ordered module data for this prefab in the private report (repeatable)")
    args = cli.parse_args()
    if any(not re.fullmatch(GUID, guid) for guid in args.detail):
        cli.error("--detail expects a 32-character hexadecimal prefab GUID")
    if args.out.suffix.lower() != ".json":
        cli.error("choose a new .json file outside the repository")
    try:
        result = scan(args.sources, {g.lower() for g in args.detail})
        with args.out.open("x", encoding="utf-8") as out:
            json.dump(result, out, ensure_ascii=False, allow_nan=False, separators=(",", ":"))
        for idx, pack in enumerate(result["packages"]):
            print(idx, pack["package"], pack["counts"].get(".prefab", 0), "prefabs;",
                  sum(len(x.get("emitters", [])) for x in pack["assets"].values()), "systems;",
                  sum(isinstance(v, str) and v != "builtin_or_null"
                      for v in pack["references"].values()), "unresolved/ambiguous GUIDs")
            if args.list_prefabs:
                for guid, info in pack["assets"].items():
                    if info["extension"] == ".prefab":
                        print(idx, guid, info["path"])
            for warning in pack["warnings"]:
                print("check:", warning)
    except (OSError, ValueError, tarfile.TarError, zipfile.BadZipFile, EOFError) as exc:
        cli.error(str(exc))


if __name__ == "__main__":
    main()
