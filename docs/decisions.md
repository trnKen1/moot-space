# Decisions

Log of architectural/product choices, in the order made. One entry per decision — don't edit
past entries when a decision is later reversed, add a new entry that supersedes it and link back.

Format:
```
## YYYY-MM-DD — <short title>
**Decision:** what was chosen
**Why:** the reasoning / what alternative was rejected and why
**Supersedes:** (optional) link to an earlier entry this replaces
```

---

## 2026-07-27 — Monorepo layout: apps/services/packages
**Decision:** Turborepo + npm workspaces split into `apps/*` (deployables), `services/*`
(backend services, one workspace each), `packages/*` (shared code, only once 2+ consumers exist).
**Why:** Keeps each backend concern independently deployable/scalable and lets each service pick
its own stack, without forcing premature shared abstractions. (Documented pre-existing convention
in `services/README.md` / `packages/README.md`; recorded here so the reasoning isn't only
implicit in those files.)

## 2026-07-27 — Supabase as initial backend
**Decision:** `apps/web` calls Supabase directly (`@supabase/supabase-js`) rather than starting
with a custom `service-auth`/`service-chat`.
**Why:** Avoids building backend services before it's clear Supabase's client-side API + Realtime
+ RLS can't handle the need. Revisit per the open questions in `architecture.md` as real features
replace the mocked `store/chat.js` data.

## 2026-08-16 — Stay on Vue for `apps/web`; don't rebuild in React for future mobile
**Decision:** Keep `apps/web` on Vue 3 rather than rewriting it in React in anticipation of a
future mobile app. When mobile is actually scoped, evaluate Capacitor (wraps the existing Vue web
app for iOS/Android) against React Native as a separate decision at that time.
**Why:** React Native's code-sharing benefit is with a React Native app, not a React *web* app —
mobile UI would be written separately either way, so switching the web framework doesn't buy
mobile reuse. Meanwhile Phase 1 work (routes, auth guard, Supabase Auth session handling, chat UI
— see `plan.md`) is real, working code, not scaffolding; rewriting it for a Phase 3 need that
isn't even scoped yet is a large cost for a speculative benefit.

## 2026-09-02 — Trigger for standing up the first backend service
**Decision:** `apps/web` keeps calling Supabase directly. We create the first
`services/service-*` workspace only when one of these is *observed* — not on a schedule, and
not on general "will this scale" concern:
  1. A query the client API can't express efficiently (e.g. feed ranking needing a per-request
     join+score across tables that can't be a Postgres view or an RPC).
  2. Work that must run with no client present — scheduled jobs, notification fan-out, digests.
  3. A credential that cannot ship to the browser (a third-party key needing server-side use).
  4. An authorization rule RLS genuinely cannot express.
  5. A measured performance floor — p95 feed load past <N>ms at realistic row counts, traced to
     the client query pattern rather than to a missing index.

  <N> is deliberately unset: pick a number you would actually be unhappy with. A threshold
  quietly rigged never to fire is worse than no threshold, because it feels like rigor.

**Why:** Without a written condition, "should we move to a real backend?" gets relitigated
whenever something is annoying, and gets answered on mood rather than evidence. Supabase is
Postgres: if a trigger fires, a Django (or any) service points at the same database and the
schema survives — only client-side query code is rewritten. So the cost of waiting is bounded,
while the cost of moving early is the whole Phase 1 timeline.

Corollary: the `moot-club` Django repo is this decision made ahead of its trigger. It should not
remain a separate repository — when a trigger fires, that work lands here as
`services/service-api` per the `services/README.md` convention, so it inherits this repo's
history, docs and CI.
**Supersedes:** clarifies 2026-07-27 — Supabase as initial backend (does not reverse it).

## 2026-09-04 — Fold moot-club in as services/service-api, ahead of the trigger
**Decision:** Stood up `services/service-api` (Django) now, rather than waiting for one of the
five triggers above to fire. `apps/web` still talks to Supabase directly for everything real —
`service-api` currently has no endpoints wired to the product, just the scaffold (`config/`
settings, one placeholder app `service_api/core`, a `package.json` so Turborepo treats it like
any other workspace).

**Why:** None of the five product triggers had fired — this isn't a reversal of the 2026-09-02
decision on product-necessity grounds. The actual reason is a separate, legitimate one: wanting
to learn Django hands-on, against a real (if not-yet-product-critical) codebase, rather than a
disposable tutorial project. Treating "want to learn X" as its own explicit trigger, distinct
from the five product triggers, keeps that reasoning honest instead of dressing a learning
project up as a scaling necessity. The corollary in the 2026-09-02 entry already said this work
belongs here as `services/service-api` once it exists — this entry is that happening, on a
different trigger than the one originally anticipated.

**Consequence:** the standalone `moot-club` repo is superseded by `services/service-api` and is
not being maintained further — it was intentionally left as-is (not deleted or archived) rather
than folded via git history, since the actual code was re-scaffolded fresh here rather than
migrated file-for-file.

**Naming note:** Django's app-grouping folder here is `service_api/`, not `apps/` — this repo's
top-level `apps/` already means "deployable frontends," so nesting another `apps/` one level
down inside `service-api/` would read as a collision in docs/greps/chat out of context.

**Environment note:** `service-api`'s `package.json` scripts (`dev`/`build`/`lint`/`test:unit`)
call `.venv\Scripts\python.exe` directly rather than a bare `python`. On this Windows setup, a
bare `python` inside an npm-spawned subshell resolves to the App-execution-alias/`pymanager`
stub, not the workspace's own venv — pointing at the venv's interpreter directly sidesteps that
without needing the venv activated in every task invocation.
**Supersedes:** fulfills the corollary in 2026-09-02 — Trigger for standing up the first backend
service (does not reverse the five-trigger policy for any *other* future service).

## 2026-10-05 — service-api scripts go through a Node launcher; CI splits by toolchain
**Decision:** `service-api`'s `package.json` scripts no longer name an interpreter
(`.venv\Scripts\python.exe`). They call `node scripts/py.mjs <args>`, which prefers the workspace
venv for the current platform (`.venv/Scripts/python.exe` on Windows, `.venv/bin/python`
elsewhere) and falls back to `PATH` when no venv exists. `ruff` is pinned in a new
`requirements-dev.txt` (which includes `requirements.txt`) rather than in `requirements.txt`
itself. CI (`reusable-ci.yml`) now has two jobs: the existing Node matrix, filtered with
`--filter='!@moot-space/service-api'`, and a new `python` job that installs Python +
`requirements-dev.txt` and runs `lint`/`test:unit` for that one workspace.

**Why:** The 2026-09-04 environment note below was right about the cause (a bare `python` in an
npm-spawned shell on this Windows setup resolves to the App-execution-alias/`pymanager` stub) but
its fix only held on this machine. A literal `.venv\Scripts\python.exe` is unrunnable on Linux —
the shell strips the backslashes — and `.venv/` is gitignored, so adding the workspace to
Turborepo's task graph meant `npm run lint` could never pass on a runner. That, plus a
`package-lock.json` that was never regenerated when the workspace was added (`npm ci` refuses the
mismatch), is why CI on `main` was red from 2026-09-04 to today. A launcher keeps the venv-first
behavior the note wanted while making one script work on both platforms; CI drives it through
Turborepo rather than calling `ruff`/`manage.py` directly, so the `PATH` fallback is actually
exercised and a Windows-only regression can't pass unnoticed.

**Why two jobs rather than one:** installing a Python toolchain into each leg of a Node version
matrix tests nothing about Python (the matrix axis is irrelevant to it) and slows both legs. Split
jobs also mean a Django failure reads as a Django failure in the run summary.

**Consequence:** a fresh clone needs `python -m venv .venv` + `pip install -r requirements-dev.txt`
in `services/service-api` before `npm run lint` passes at the repo root. The four
`service_api/core` placeholder files (`admin.py`, `models.py`, `views.py`, `tests.py`) lost their
unused `startapp` imports, which ruff's default F401 rule flags; the imports come back when
something is actually registered.
**Supersedes:** the Environment note in 2026-09-04 — Fold moot-club in as services/service-api
(the diagnosis stands, the `.venv\Scripts\python.exe` remedy does not).

## 2026-10-24 — moot.space design system: tokens + global `ms-*` classes
**Decision:** `apps/web` adopts the moot.space design system (nature-green identity, prism light
model). Its source of truth is the Design System artifact
(https://claude.ai/artifact/ANJ5xn1qUzkpfmwHYJtsr9): `project/tokens.json` is compiled into
`apps/web/src/styles/tokens.css`, and its component stylesheet is copied to
`apps/web/src/styles/moot.css`. Components use those global `ms-*` classes; per-component scoped
CSS is kept only for layout glue (grids, breakpoints, sticky positioning). Theme is
`<html data-theme="daylight|canopy">`, set from `prefers-color-scheme` by `src/lib/theme.js`.
Surface finishes are `data-finish` attributes with one default per region (satin app, frosted
sidebar, prism auth card and profile header, matte chat, dappled empty states), overridable only
by a dev-only switcher (`components/dev/FinishSwitcher.vue`, loaded under `import.meta.env.DEV`).

**Why:** The previous UI kept ~1,500 lines of near-duplicate scoped CSS across four views on a
handful of hard-coded variables, so re-theming meant editing every view. Global classes + tokens
mean a colour, radius or finish change is one edit, and the same markup is documented and
previewed in the design system. Copying files rather than creating `packages/design-system`
follows the 2026-07-27 rule: there is one consumer. Tokens are copied, not fetched at build time,
so builds don't depend on the artifact being reachable.

**Consequence:** a token or `ms-*` change is made in the design system first, then copied into
`src/styles/` (both files say so in their header). The views were migrated behind a temporary
alias block that mapped the old variable names onto the new tokens, removed once no view used it.

## 2026-11-09 — Plan by weekly vertical slices to a 2026-12-31 MVP, learning-first
**Decision:** The phase-based plan (scaffold → frontend demo → backend decisions → unscoped) is
replaced by a dated roadmap in the vault's `plan.md`: Week 1 makes the open product decisions
and gets a live deploy, Weeks 2–6 each ship one vertical slice (profiles → posting an image →
home on real data → real-time conversation → polish), Week 7 is buffer and launch. Every task is
tagged with an AI-assistance level (`Review` / `Hint` / `Pair` / `Generate`), defined in
`CLAUDE.md`.
**Why:** The old plan had no dates, and its order was by layer (all design, then auth, then
messaging, then database, then hosting), so nothing would work end to end until the end, and
the product direction kept changing because no step forced a choice. Slices keep a shippable
app at every point before the deadline: if time runs out, the last slice is dropped rather than
half of every layer. The assistance tags exist because the project is also how Ken learns this
stack: he writes the parts he needs to own, and generated code is limited to boilerplate.
**Consequence:** a cut-line review at the end of Week 3. Native mobile, a draggable canvas
gallery and Django endpoints are parked unless a later decision pulls them in. The Week 5
spike decides between Supabase Realtime and Django Channels, which also answers the chat-delivery
question in `architecture.md`.
**Supersedes:** the phase structure in the pre-2026-11-09 `plan.md` (no earlier entry here).

## 2026-12-17 — Prototype in Flutter now (`apps/mobile`), tested on iPhone through the web build
**Decision:** MootSpace is a mobile-first app with extra features on desktop, so the prototype
moves to Flutter now, in `apps/mobile` (`@moot-space/mobile`), instead of first proving it as an
installable Vue web app and choosing the stack in January. `apps/web` is
frozen, not deleted. Login/auth is skipped while prototyping, and data stays on the device. The
test phone is an iPhone and the dev machine is Windows, which can't build iOS apps (that needs a
Mac with Xcode). So the loop is: develop in Chrome or as a Windows desktop app, and test on the
iPhone through the Flutter web build served over HTTPS from Vercel (the camera needs HTTPS).
**Why:** Flutter was already the plan for mobile from earlier design discussions, and building the
prototype in it means the proof of concept is already in the stack the app is meant to ship in, so
January isn't spent rebuilding it. One Dart codebase covers the phone layout (portrait), the
desktop layout (landscape) and later the native iOS app. The web build avoids needing a Mac or the
$99/year Apple Developer Program before there's something worth showing.
**Consequence:** Dart and Flutter are new to learn on top of the Dec 31 deadline, and the
2026-12-31 demo will most likely run in Safari, not as an installed app. Safari can behave
differently from native (first load is slower, and text input and scrolling can differ), so check
whether a bug is the web build before blaming the code. Native-only features (saving to Photos, a
real installed app for testers) wait for a native iOS build: a cloud Mac build service (e.g.
Codemagic) to TestFlight, planned for January once the prototype is worth testing with others.
CI gets a third toolchain job (Flutter, pinned by the exact `environment.flutter` version in
`pubspec.yaml`), and `turbo.json` passes `LOCALAPPDATA`/`APPDATA`/`PUB_CACHE` through to tasks
because turbo's strict env mode hid them from Flutter on Windows. The workspace's build script is
`build:web`, not `build`, so the root build and Vercel don't need the Flutter SDK. Supabase comes
back through `supabase_flutter` when login does. The Dec 31 "real people can sign up" goal and
Option A's real-profiles slice move to January.
**Supersedes:** the 2026-11-09 entry's "native mobile is parked" (this pulls it in), and its
Week 2–6 slice order. The weekly plan in the vault is to be redrawn around the prototype screens.

## 2026-12-23 — You move around the earth; it doesn't spin
**Decision:** Dragging the home globe moves the viewer around a still earth, with the sun fixed in
one place (Ken's choice, over the earth spinning in place with the eclipse always behind it). The
eclipse shows only when the sun lines up behind the earth. The globe is drawn by a small fragment
shader (`apps/mobile/shaders/globe.frag`) that wraps a flat 2:1 map around a ball, not by a 3D
package. It lives on a test screen (`lib/main_globe.dart`) until the painted map exists.
**Why:** With the sun and earth both still, the bright side always faces the sun, so light and
shadow can be painted into the map by hand instead of computed. One shader is enough for one ball
and avoids a heavy dependency in the iPhone web build.
**Consequence:** The earth can't also spin by itself, or its painted light would point the wrong
way. Space has to slide as you move, or it looks like the earth is spinning. Two pieces of art are
needed: an earth map with the bright side in the middle, and a space picture whose left and right
edges join. Card #7 ("one-finger drag rotates the globe") now means this.
**Update, same day:** After trying it on his iPhone, Ken asked for dragging in every direction, not
just sideways. You can now move up and down too, stopping above each pole so you never end up upside
down (Claude's default, not yet Ken's decision). The sun still only follows sideways movement.
