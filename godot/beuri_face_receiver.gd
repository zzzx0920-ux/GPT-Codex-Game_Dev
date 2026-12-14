## Receives Beuri Face (iPhone) Live Link ARKit UDP packets in Godot 4
## and drives the blend shapes of this MeshInstance3D.
##
## Usage: attach to the face MeshInstance3D, run the scene, then in the
## Beuri Face app choose Wi-Fi and enter this PC's IP and `listen_port`.
## Packet layout matches Core/LiveLinkPacket.swift (protocol v6, big-endian).
extends MeshInstance3D

@export var listen_port: int = 11111
## Only accept packets for this Subject (empty = accept any).
@export var subject_filter: String = "iPhone"
## Optional face ShaderMaterial; receives `wrinkle_weights` (eye, brow, mouth).
@export var wrinkle_material: ShaderMaterial
## 0 = snap to newest value, closer to 1 = smoother but laggier.
@export_range(0.0, 0.95) var smoothing: float = 0.3

const COEFFICIENT_COUNT := 61
## Same indices as LiveLinkPacket.activeIndices.
const CHANNELS := {
	"EyeBlinkLeft": 0, "EyeSquintLeft": 5, "EyeBlinkRight": 7, "EyeSquintRight": 12,
	"JawLeft": 15, "JawRight": 16, "JawOpen": 17,
	"MouthClose": 18, "MouthFunnel": 19, "MouthPucker": 20,
	"MouthLeft": 21, "MouthRight": 22, "MouthSmileLeft": 23, "MouthSmileRight": 24,
	"MouthDimpleLeft": 27, "MouthDimpleRight": 28,
	"MouthStretchLeft": 29, "MouthStretchRight": 30,
	"MouthRollLower": 31, "MouthRollUpper": 32,
	"MouthShrugLower": 33, "MouthShrugUpper": 34,
	"MouthLowerDownLeft": 37, "MouthLowerDownRight": 38,
	"MouthUpperUpLeft": 39, "MouthUpperUpRight": 40,
	"BrowDownLeft": 41, "BrowDownRight": 42, "BrowInnerUp": 43,
	"BrowOuterUpLeft": 44, "BrowOuterUpRight": 45,
}

var curves: Dictionary = {}          # channel name -> current value 0..1
var _udp := PacketPeerUDP.new()
var _shape_index: Dictionary = {}    # channel name -> blend shape index on this mesh


func _ready() -> void:
	var err := _udp.bind(listen_port)
	if err != OK:
		push_error("Beuri Face: cannot listen on UDP port %d (error %d)" % [listen_port, err])
		return
	for channel in CHANNELS:
		curves[channel] = 0.0
		# Accept "EyeBlinkLeft" and ARKit-style "eyeBlinkLeft" shape key names.
		var idx := find_blend_shape_by_name(channel)
		if idx < 0:
			idx = find_blend_shape_by_name(channel[0].to_lower() + channel.substr(1))
		if idx >= 0:
			_shape_index[channel] = idx
	print("Beuri Face: listening on %d, %d/%d blend shapes matched" % [listen_port, _shape_index.size(), CHANNELS.size()])


func _process(_delta: float) -> void:
	# Keep only the newest packet: old poses are never replayed.
	var newest := PackedByteArray()
	while _udp.get_available_packet_count() > 0:
		newest = _udp.get_packet()
	if newest.is_empty():
		return
	var values := _parse(newest)
	if values.is_empty():
		return
	for channel in CHANNELS:
		var target: float = values[CHANNELS[channel]]
		curves[channel] = lerpf(target, curves[channel], smoothing)
		if _shape_index.has(channel):
			set_blend_shape_value(_shape_index[channel], curves[channel])
	if wrinkle_material:
		wrinkle_material.set_shader_parameter("wrinkle_weights", Vector3(
			maxf(curves["EyeSquintLeft"], curves["EyeSquintRight"]),
			maxf(curves["BrowDownLeft"], curves["BrowDownRight"]),
			maxf(curves["MouthSmileLeft"], curves["MouthSmileRight"])))


## Returns 61 coefficients, or an empty array if the packet is not valid.
func _parse(p: PackedByteArray) -> PackedFloat32Array:
	if p.size() < 1 or p[0] != 6:
		return PackedFloat32Array()
	var o := 1
	var subject := ""
	for field in 2:  # device name, then subject name
		if o + 4 > p.size():
			return PackedFloat32Array()
		var length := _u32(p, o)
		o += 4
		if length == 0 or length > 128 or o + length > p.size():
			return PackedFloat32Array()
		if field == 1:
			subject = p.slice(o, o + length).get_string_from_utf8()
		o += length
	if subject_filter != "" and subject != subject_filter:
		return PackedFloat32Array()
	o += 16  # frame, sub-frame, fps numerator, fps denominator
	if o + 1 > p.size() or p[o] != COEFFICIENT_COUNT:
		return PackedFloat32Array()
	o += 1
	if o + COEFFICIENT_COUNT * 4 > p.size():
		return PackedFloat32Array()
	var out := PackedFloat32Array()
	out.resize(COEFFICIENT_COUNT)
	for i in COEFFICIENT_COUNT:
		out[i] = clampf(_f32(p, o + i * 4), 0.0, 1.0)
	return out


func _u32(p: PackedByteArray, o: int) -> int:
	return (p[o] << 24) | (p[o + 1] << 16) | (p[o + 2] << 8) | p[o + 3]


func _f32(p: PackedByteArray, o: int) -> float:
	var b := p.slice(o, o + 4)
	b.reverse()  # big-endian -> little-endian
	var v := b.decode_float(0)
	return v if is_finite(v) else 0.0


func _exit_tree() -> void:
	_udp.close()
