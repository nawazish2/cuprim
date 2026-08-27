# Trust experience verification

Claim: Cuprim Trust and Experience plan — architecture, Sparkle packaging, website rewrite, CI.

## Scripted

- Host: arm64, macOS 27.0
- `swift test --arch arm64`: 37 tests, 0 failures (`swift-test.log`)
- `CONFIG=debug LAUNCH=0 ./script/package_app.sh`: exit 0
- Packaged `dist/Cuprim.app`:
  - version **0.1.6** / build **7**
  - `LSUIElement` true
  - Sparkle.framework present
  - rpath only `@executable_path/../Frameworks`
  - ad-hoc signature verifies
- Website: `pnpm run typecheck`, `lint`, `generate`, `smoke` all exit 0
- Core copy is in static `index.html` (headline, skip link, Antigravity, privacy, Sparkle). FAQ collapse waits for Vue mount.

## Manual (not claimed as pass)

Status-item UI, first-launch panel, VoiceOver, reduced motion/transparency, live Sparkle install, and recapturing `cuprim-dashboard.webp` / `cuprim-menu.webp` / poster / `og.png` from `CUPRIM_DEMO=1` after the app UI is accepted.

A `dist/Cuprim.app` process was already running (PID 30503). This run did not launch or quit it.

## Not done (by plan)

No version bump, GitHub Release, website deploy, or git push.
