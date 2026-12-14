# Security Policy

## Reporting a vulnerability

Please **do not open a public issue** for security problems.
Use GitHub's private reporting: **Security → Report a vulnerability** on this repository.

Include the iPhone model, iOS version, transport (USB or Wi‑Fi) and steps to reproduce.
You should get a reply within 7 days.

## Scope / design notes

- Camera images never leave the phone; only blendshape numbers are sent.
- USB mode binds to `127.0.0.1:22222` on the phone, so facial data is not exposed on Wi‑Fi.
- Wi‑Fi mode sends unencrypted UDP on the local network. Use it only on a network you trust.
- Never commit signing files (`*.p12`, `*.mobileprovision`); they are in `.gitignore`.
