"""Tiny writer for Godot 4 .tscn files used by the preset generators."""
import math


def col(c):
    c = tuple(c) + (1.0,) * (4 - len(c))
    return "Color(%s)" % ", ".join(f"{v:g}" for v in c)


def vec3(v):
    return "Vector3(%s)" % ", ".join(f"{x:g}" for x in v)


def xform(basis=None, origin=(0, 0, 0)):
    b = basis or ((1, 0, 0), (0, 1, 0), (0, 0, 1))
    vals = [f"{x:.4f}" for row in b for x in row] + [f"{x:g}" for x in origin]
    return "Transform3D(%s)" % ", ".join(vals)


def rot_x(deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return ((1, 0, 0), (0, c, -s), (0, s, c))


def rot_z(deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return ((c, -s, 0), (s, c, 0), (0, 0, 1))


def mul(a, b):
    return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))


class Scene:
    def __init__(self):
        self.ext = {}
        self.subs = []
        self.nodes = []
        self.tracks = []
        self.counter = 0

    def ext_res(self, typ, path):
        if path not in self.ext:
            self.ext[path] = (typ, f"{len(self.ext) + 1}_r")
        return f'ExtResource("{self.ext[path][1]}")'

    def sub(self, typ, props, hint="r"):
        self.counter += 1
        sid = f"{typ}_{hint}{self.counter}"
        self.subs.append((typ, sid, props))
        return f'SubResource("{sid}")'

    def node(self, name, typ=None, parent=".", props=None, instance=None):
        self.nodes.append((name, typ, parent, props or {}, instance))

    def restart_at(self, path, t):
        self.tracks.append(("method", path, [t], None))

    def value_keys(self, path, times, values, transitions=None):
        self.tracks.append(("value", path, times, (values, transitions)))

    def write(self, file, root_name, root_type="Node3D", root_props=None, anim_length=None):
        out = ["[gd_scene format=3]", ""]
        for path, (typ, rid) in self.ext.items():
            out.append(f'[ext_resource type="{typ}" path="{path}" id="{rid}"]')
        out.append("")
        for typ, sid, props in self.subs:
            out.append(f'[sub_resource type="{typ}" id="{sid}"]')
            out += [f"{k} = {v}" for k, v in props.items()]
            out.append("")
        if anim_length is not None:
            out += [f'[sub_resource type="Animation" id="Animation_play"]', 'resource_name = "play"', f"length = {anim_length:g}"]
            for i, (kind, path, times, extra) in enumerate(self.tracks):
                out += [f'tracks/{i}/type = "{kind}"', f"tracks/{i}/imported = false", f"tracks/{i}/enabled = true",
                        f'tracks/{i}/path = NodePath("{path}")', f"tracks/{i}/interp = 1", f"tracks/{i}/loop_wrap = true"]
                if kind == "method":
                    out += [f"tracks/{i}/keys = {{", f'"times": PackedFloat32Array({times[0]:g}),',
                            '"transitions": PackedFloat32Array(1),', '"values": [{', '"args": [],', '"method": &"restart"', "}]", "}"]
                else:
                    values, tr = extra
                    tr = tr or [1] * len(times)
                    out += [f"tracks/{i}/keys = {{", '"times": PackedFloat32Array(%s),' % ", ".join(f"{t:g}" for t in times),
                            '"transitions": PackedFloat32Array(%s),' % ", ".join(f"{t:g}" for t in tr), '"update": 0',
                            ',"values": [%s]' % ", ".join(f"{v:g}" if isinstance(v, (int, float)) else str(v) for v in values), "}"]
            out += ["", '[sub_resource type="AnimationLibrary" id="AnimationLibrary_main"]', "_data = {", '&"play": SubResource("Animation_play")', "}", ""]
        out.append(f'[node name="{root_name}" type="{root_type}"]')
        out += [f"{k} = {v}" for k, v in (root_props or {}).items()]
        out.append("")
        for name, typ, parent, props, instance in self.nodes:
            head = f'[node name="{name}"' + (f' type="{typ}"' if typ else "") + f' parent="{parent}"' + (f" instance={instance}" if instance else "") + "]"
            out.append(head)
            out += [f"{k} = {v}" for k, v in props.items()]
            out.append("")
        if anim_length is not None:
            out += ['[node name="AnimationPlayer" type="AnimationPlayer" parent="."]', "libraries = {", '&"": SubResource("AnimationLibrary_main")', "}", ""]
        text = "\n".join(out)
        text = text.replace('"update": 0\n,"values"', '"update": 0,\n"values"')
        with open(file, "w") as f:
            f.write(text)
