# Beuri Face

iPhone facial capture for Unreal Engine Live Link — over a **USB cable** or Wi‑Fi.

Beuri Face reads ARKit face blendshapes on an iPhone with a TrueDepth camera and streams them to Unreal Engine using the Live Link ARKit UDP protocol (v6). It is built for indie animators and game developers who want to drive a character's face without a mocap rig.

> 아이폰 ARKit 얼굴 추적 값을 언리얼 엔진 Live Link로 보내는 앱입니다. USB 케이블(인터넷·Wi‑Fi 불필요) 또는 Wi‑Fi로 전송합니다. 카메라 영상은 저장하거나 전송하지 않고 표정 수치만 보냅니다.

## Features

- **USB mode (default)** — the app listens on `127.0.0.1:22222` on the phone; the PC pulls one current frame at a time through Apple's USB port forwarding. Nothing is exposed on the Wi‑Fi network.
- **Wi‑Fi mode** — sends UDP packets straight to a PC IP and port (default `11111`), compatible with Unreal's Live Link ARKit source.
- **Latest-frame only** — there is never a growing queue of poses. Frames older than 150 ms are dropped instead of replayed, so latency stays bounded when the network stalls.
- **31 ARKit channels** for eyes, jaw, mouth and brows (unused channels are sent as 0). See `Core/LiveLinkPacket.swift`.
- **30 or 60 fps** send rate, on‑screen send fps and frame age.
- **Privacy** — camera images never leave the phone.

## Repository layout

| Path | What it is |
|---|---|
| `App/` | SwiftUI iPhone app: capture (`FaceCapture.swift`), Wi‑Fi sender, USB sender |
| `Core/` | Platform‑independent Live Link packet encoder + latest‑frame slot (Swift package) |
| `Tests/` | XCTest for the packet layout |
| `Tools/protocol_probe.py` | Python reference encoder, layout check, and optional localhost probe |
| `Tools/generate_project.py` | Regenerates `BeuriFace.xcodeproj` |
| `docs/` | Guides — [3D effects & texture management](docs/3d-effects-texture-guide.md) (Korean) |
| `.github/workflows/build-ios.yml` | CI: runs tests and builds an **unsigned** `.ipa` |

## Build

Requirements: macOS with Xcode, an iPhone with Face ID (TrueDepth camera).

```bash
swift test                       # core packet tests
open BeuriFace.xcodeproj         # set your signing team, then run on device
```

Or run the **Build Beuri Face (unsigned)** workflow from the Actions tab; it produces an unsigned `.ipa` that you must sign yourself before installing.

Check the protocol layout without a phone:

```bash
python3 Tools/protocol_probe.py                 # layout check
python3 Tools/protocol_probe.py --send-local    # synthetic frames to 127.0.0.1:11112 for 20 s
```

## Use with Unreal Engine

**Wi‑Fi**
1. Put the iPhone and PC on the same router.
2. In Unreal: *Window → Virtual Production → Live Link*, add an **Apple ARKit** source listening on the port you set (default 11111).
3. In the app: settings → **Wi‑Fi**, enter the PC IP, port and Subject (default `iPhone`), then start.
4. Turn off any other Live Link Face app sending to the same Subject.

**USB**
1. Connect the iPhone by cable and choose **USB 케이블** in settings (default).
2. Start sending, then run the PC‑side Beuri USB bridge that forwards port 22222 and requests frames (one byte `0x01` per request; the reply is a 4‑byte big‑endian length followed by a Live Link packet, or length 0 when no fresh frame is ready).

## Roadmap

- Publish the PC‑side USB bridge
- Head rotation and eye gaze channels
- Signed TestFlight build
- Example Unreal project with a Live Link‑driven face and wrinkle maps

## Contributing

Issues and pull requests are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
