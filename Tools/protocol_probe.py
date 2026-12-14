"""Reference encoder and optional localhost probe. Never sends camera images."""
import argparse
import math
import re
import socket
import struct
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def mapping():
    source = (ROOT / 'Core/LiveLinkPacket.swift').read_text(encoding='utf-8')
    body = source.split('activeIndices: [String: Int] = [', 1)[1].split(']', 1)[0]
    return {name: int(index) for name, index in re.findall(r'"([A-Za-z]+)": (\d+)', body)}

def encode(device, subject, seconds, curves):
    if not math.isfinite(seconds) or seconds < 0:
        raise ValueError('Invalid capture timestamp')
    data = b'\x06'
    for name in (device, subject):
        raw = name.encode('utf-8')
        if not raw or len(raw) > 128 or b'\0' in raw:
            raise ValueError('Invalid source/subject name')
        data += struct.pack('>I', len(raw)) + raw
    frame = seconds * 60
    data += struct.pack('>IfIIB', int(frame) % (2**31-1), frame % 1, 60, 1, 61)
    coefficients = [0.0] * 61
    for name, index in mapping().items():
        value = curves.get(name, 0.0)
        coefficients[index] = min(1, max(0, value)) if math.isfinite(value) else 0
    return data + struct.pack('>61f', *coefficients)

def check(engine=None, controller=None):
    active = mapping()
    assert len(active) == 31 and len(set(active.values())) == 31
    data = encode('device', 'iPhone', 2.25,
                  {'EyeBlinkLeft': .25, 'EyeBlinkRight': .75, 'JawOpen': .5, 'MouthSmileLeft': .6, 'BrowInnerUp': .4, 'HeadYaw': 1, 'TongueOut': 1})
    assert len(data) == 282 and data[0] == 6 and data[37] == 61
    values = struct.unpack('>61f', data[38:])
    assert values[0] == .25 and values[7] == .75 and values[17] == .5
    assert all(value == 0 for i, value in enumerate(values) if i not in active.values())
    if engine:
        enum = Path(engine).read_text(encoding='utf-8').split('enum class EARFaceBlendShape : uint8', 1)[1].split('};', 1)[0]
        names = re.findall(r'^\s*([A-Za-z]+),', enum, re.M)
        assert len(names) == 61
        assert all(names[index] == name for name, index in active.items())
    if controller:
        source = Path(controller).read_text(encoding='utf-8')
        supported = set(re.findall(r'\{TEXT\("([A-Za-z]+)"\),TEXT', source))
        assert set(active) == supported, (set(active) - supported, supported - set(active))
    print('PASS: protocol layout, 31 active channels, unsupported channels zero, and supplied UE/model schemas.')

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--engine-enum')
    parser.add_argument('--beuri-mapping')
    parser.add_argument('--send-local', action='store_true')
    parser.add_argument('--port', type=int, default=11112)
    parser.add_argument('--seconds', type=float, default=20)
    args = parser.parse_args()
    check(args.engine_enum, args.beuri_mapping)
    if args.send_local:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            start = time.monotonic()
            while time.monotonic() - start < args.seconds:
                age = time.monotonic() - start
                sock.sendto(encode('BeuriFaceProtocolProbe', 'BeuriFaceProtocolCheck', age,
                    {'EyeBlinkLeft': .25, 'EyeBlinkRight': .75, 'JawOpen': .5,
                     'MouthSmileLeft': .6, 'BrowInnerUp': .4}), ('127.0.0.1', args.port))
                time.sleep(1/30)
        print('Local probe finished. This is synthetic protocol data, not an iPhone camera test.')
