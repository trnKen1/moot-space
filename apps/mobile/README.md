# moot_space

MootSpace mobile-first prototype

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Web deploy (Vercel)

The Vercel project `moot-space-mobile` has `apps/mobile` as its root directory and reads
`vercel.json`:

- **Skip:** `ignoreCommand` cancels the build when nothing in `apps/mobile` changed since the
  branch's last successful deploy. Exit code 0 means skip, 1 means build. A branch's first deploy
  has nothing to compare with, so it always builds.
- **Install:** `scripts/vercel-install.sh` downloads the Flutter version pinned in `pubspec.yaml`.
- **Build:** `flutter build web --release` writes static files to `build/web`, which Vercel serves.
