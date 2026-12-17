# MootSpace

A capture-first art space that gets college hobby artists making again: it sends you outside
for inspiration, keeps every version of your human-made work, and puts an end to the scroll.

**Status:** mobile-first prototype in Flutter, due 2026-12-31. It's also a learning project:
the goal is an app its author can explain and change without help. Login is skipped while
prototyping; sign-ups and the Supabase backend come back in January.

---

## Run it locally

### Prerequisites
- **Node.js** 22 or 24, with npm (the repo pins `npm@11.12.1`). Turborepo comes from `npm ci`.
- **Flutter 3.50.3** (stable) for `apps/mobile`. Match the exact `environment.flutter` pin in
  `apps/mobile/pubspec.yaml`, which is what CI installs. Check with `flutter doctor`.
- **Python 3.14**, only if you work on `services/service-api`.

### First-time setup
```sh
git clone https://github.com/trnKen1/moot-space.git
cd moot-space
npm ci
```

### The Flutter app (`apps/mobile`), where new work goes
```sh
npx turbo run dev --filter=@moot-space/mobile   # runs it in Chrome, with hot reload
```
Or from `apps/mobile`: `flutter run -d chrome`, or `flutter run -d windows` for the desktop
build (on Windows, needs Visual Studio's "Desktop development with C++" workload).

**On an iPhone:** iOS apps can't be built on Windows, so the phone runs the Flutter **web**
build over HTTPS (`flutter build web`, output in `apps/mobile/build/web`). Deploying it to Vercel
is tracked in [#10](https://github.com/trnKen1/moot-space/issues/10). A native iOS build via a
cloud Mac and TestFlight is planned for January.

### The Vue web app (`apps/web`), frozen
The earlier Vue 3 + Supabase frontend. It still builds and its tests still run, but new
features go in `apps/mobile`. It needs `apps/web/.env` with your Supabase project's values:
```sh
VITE_SUPABASE_URL=...
VITE_SUPABASE_PUBLISHABLE_KEY=...
```
Then `npm run dev` (http://localhost:5173).

### The Django service (`services/service-api`), optional
A scaffold with no real endpoints yet. Set up a virtual environment once:
```sh
cd services/service-api
python -m venv .venv
.venv/Scripts/python -m pip install -r requirements-dev.txt   # Windows
# .venv/bin/python -m pip install -r requirements-dev.txt     # macOS / Linux
```
Then `npx turbo run dev --filter=@moot-space/service-api` from the repo root. The npm scripts
find the venv on their own, so you don't need to activate it.

---

## Test and lint

Every workspace exposes `lint` and `test:unit`, and Turborepo runs them. Run them per
workspace, the way CI does:

```sh
# Flutter: flutter analyze + flutter test
npx turbo run lint test:unit --filter=@moot-space/mobile

# Vue: eslint, then vitest (--run makes vitest exit instead of watching)
npx turbo run lint --filter=@moot-space/web
npx turbo run test:unit --filter=@moot-space/web -- --run

# Django: ruff + manage.py test
npx turbo run lint test:unit --filter=@moot-space/service-api
```

`npm run lint` at the root runs all three, so it needs every toolchain installed.

**CI** (`.github/workflows/reusable-ci.yml`) runs on every push and PR to `main`, with one job
per toolchain: Node (Vue, on Node 22 and 24), Python (Django) and Flutter.

---

## Architecture

```
apps/
  mobile/        @moot-space/mobile       Flutter: the mobile-first prototype (web, Windows, iOS)
  web/           @moot-space/web          Vue 3 + Vite + Pinia + Supabase (frozen)
services/
  service-api/   @moot-space/service-api  Django scaffold, no endpoints yet
packages/                                 shared code, empty until a second consumer needs it
```

- **One monorepo, several toolchains.** Turborepo + npm workspaces. Non-JavaScript workspaces
  (Flutter, Django) have a small `package.json` so Turborepo can run their own tools; their
  real dependencies live in `pubspec.yaml` and `requirements*.txt`.
- **The prototype is device-only.** While login is deferred, the Flutter app keeps its data on
  the device. Supabase returns through `supabase_flutter` when login does.
- **Backend-as-a-service first.** Supabase covers auth, data and storage. A custom service only
  gets stood up when something needs logic Supabase can't express; `service-api` is a deliberate
  Django-learning exception, not the default.
- **Design system.** The web app's tokens and `ms-*` classes come from the moot.space Design
  System. Hand-drawn assets (scanned oil pastel, charcoal, paint) are planned for the prototype.

What the prototype is for: a globe home screen with a radial HUD and orbits (one finger rotates,
pinch zooms), a profile reached from the HUD slider, and the core loop: photograph something
outside, sketch from it for a time you choose, and save the pair as the first version of a piece.

More detail:
- [`docs/decisions.md`](docs/decisions.md): why each choice was made, newest at the bottom.
- [`docs/architecture.md`](docs/architecture.md): system notes. These predate the Flutter
  prototype, so read them alongside the 2026-12-17 decision.

---

## How work is tracked

- **Board:** [GitHub Project #2](https://github.com/users/trnKen1/projects/2). One issue per
  task, with sub-issues for pieces. Each card has an *Assistance* level (Review / Hint / Pair /
  Generate) for how much AI help it gets.
- **Flow:** a branch per card → a PR with `Closes #N` and an *AI assistance* note → CI green →
  merge. The card moves to Done on merge.
