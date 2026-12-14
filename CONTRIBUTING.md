# Contributing

Thanks for helping! / 기여해 주셔서 감사합니다.

1. Open an issue first for anything bigger than a small fix.
2. Keep the protocol in sync: if you change `Core/LiveLinkPacket.swift`, update `Tools/protocol_probe.py` and `Tests/` too.
3. Run before sending a PR:
   ```bash
   swift test
   python3 Tools/protocol_probe.py
   ```
4. Never commit signing files (`*.p12`, `*.mobileprovision`) or camera recordings.
5. Bug reports: include iPhone model, iOS version, Unreal version, USB or Wi‑Fi, and the fps / frame‑age numbers shown in the app.
