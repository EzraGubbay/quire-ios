# AGENTS.md

## Project

Quire for iOS: the native iPhone client for Quire, a self-hosted study workspace (courses, lecture/recitation decks,
documents, notes, AI chat). It talks to the Quire web app (`EzraGubbay/quire`, `apps/web`) only through the versioned
mobile API (`/api/mobile/v1`) — the same contract and fixtures the Android app uses.

Initiative: **QMOB — Quire Mobile** (GitHub Project 3).

The one thing that must never break: the user can open a course and read a file, including offline once downloaded.

## Scope: parity with Android, reader-first

In scope: pairing, browsing courses / sessions / files with type labels, PDF and deck viewing, downloads, reading
notes, AI chat with streaming, background sync and upload, and **push notifications over APNs (milestone M5, after
v1.0.0)**. Order and stories: [docs/spec/roadmap.md](docs/spec/roadmap.md). M6 extras (widgets, Spotlight, App
Intents, iPad) come after v1.1.0.

Not in scope: writing or editing notes, annotations, mind-map, homework/test modules.

UI must be **iOS-native and aesthetic** (NavigationStack, TabView, Dynamic Type, dark mode, VoiceOver, RTL-safe). It is
neither a shrunk web UI nor a port of the Android layouts — reuse the behaviour and acceptance journeys, not the UI.

## Stack

- **Native only: Swift + SwiftUI.** No React Native, Flutter, KMP, or web wrappers.
- Platform frameworks first: URLSession (incl. background sessions), PDFKit, Keychain, BGTaskScheduler.
- iOS 18 minimum, Swift 6 language mode with complete strict concurrency, warnings as errors. GRDB for persistence.
- Identifiers (constants in `QuireCore/AppIdentifiers.swift`): bundle id `com.ezragubbay.quire`, App Group
  `group.com.ezragubbay.quire`, Keychain group `$(AppIdentifierPrefix)com.ezragubbay.quire`, URL scheme `quire`,
  Xcode project and scheme `Quire`.
- No Apple Developer account is assumed: everything builds and tests on the Simulator and in CI without a signing
  team.

## Project layout

- `project.yml` (XcodeGen **2.49.1**, no other version) defines `Quire.xcodeproj`. The generated project **is
  committed**; CI fails if it differs from what `project.yml` generates. Never hand-edit `project.pbxproj`: edit
  `project.yml`, run `make project` and commit both.
- Targets use **synchronized folders**: adding, moving or deleting a file under `Quire/`, `QuireTests/` or
  `QuireUITests/` never touches `project.pbxproj`. Only new targets or build settings do (edit `project.yml`).
- `Quire/` is the thin app target: `QuireApp.swift` (entry point), `CompositionRoot.swift` (builds the live
  `AppEnvironment`), `Info.plist` (the **only** place for Info.plist keys; no `INFOPLIST_KEY_*` settings),
  `Quire.entitlements`, `Assets.xcassets`. Build settings: `project.yml`; versions: `Config/Version.xcconfig`.
- Almost all code lives in `Packages/QuireKit` (one target per module of `docs/spec/architecture.md` §2, one test
  target per module). New files go in a module's folder; no manifest edit needed.
- Third-party dependencies are declared once in `Packages/QuireKit/Package.swift`. Adding or bumping a dependency is
  an exclusive change: ask first.
- The vendored mobile contract is `Packages/QuireKit/Sources/QuireAPI/Contract/`. Never edit it by hand; refresh it
  with `scripts/sync-contract.sh <quire-ref>`. Tests read contract fixtures only through
  `QuireTestSupport.ContractFixtures` (a Simulator process may not be able to read the source checkout).
- The minimum contract version the app accepts is **1.0.0** (`ContractGate` in `QuireCore`). An unreadable
  `apiVersion` turns optional features off and does not block the app.
- Dependency injection: add one protocol-typed slot per dependency to `AppEnvironment`
  (`QuireFeatures/Environment/`), a fake in `AppEnvironment.preview`, and one line in `Quire/CompositionRoot.swift`.
- Screens are named `*Screen` (`CoursesScreen`, `SettingsScreen`), not `*View`. Settings sections are one file
  each: `Settings/Sections/<X>Section.swift`.
- Navigation: every destination is a case of `Route` (`QuireFeatures/Shell/Route.swift`). Feature screens are reached
  through `Router`, never by constructing another feature's view. Story iE2-S7 moves the destination switch to
  `Shell/RouteDestinations.swift` and gives each feature an entry file, `<Feature>/<Feature>Entry.swift`. **After
  iE2-S7 merges, `Route` and the switch are frozen: a feature story edits only its own `<Feature>Entry.swift`.** No
  story that adds a destination starts before it merges.
- Accessibility identifiers reuse Android's kebab-case test tags unchanged (`docs/e2e/`). Tests find UI by
  identifier, never by display text.

## Shared files

Parallel stories stay safe by owning folders. A story edits a file below only if the story lists it; otherwise stop
and report.

**Exclusive** (one open story at a time):

- `project.yml`, `Quire.xcodeproj/project.pbxproj`
- `Packages/QuireKit/Package.swift` and both `Package.resolved`
- `Quire/Info.plist`, `Quire/Quire.entitlements` (and extension entitlements), `Quire/QuireApp.swift`
- `QuireFeatures/Shell/`: `Route.swift`, `Router.swift`, `ShellView.swift`, `RouteDestinations.swift`
- `QuireAPI/Contract/`, `QuireAPI/Generated/`, `scripts/generate-api.sh`
- `QuireStore/Migrations/`, `QuireStore/Database/`
- `QuireUITests/Support/FixtureServer*` and the fixture server in `QuireTestSupport`
- Screens several stories extend: `CourseScreen.swift`, `ViewerScreen.swift`, `DownloadsScreen.swift`,
  `Chat/Conversation/`
- `.github/workflows/` (per file)
- `AGENTS.md`, `README.md`, `docs/spec/open-decisions.md`
- `CHANGELOG.md`, `Config/Version.xcconfig` (release work only)

**Append-only** (parallel stories may add lines; PRs merge one at a time and the later one rebases):

- `AppEnvironment` slots and `Quire/CompositionRoot.swift` wiring lines
- The section list in `SettingsScreen.swift`
- `QuireTransfers/Paths/AppGroupPaths.swift`
- `QuireUITests/Journeys/<Epic>JourneyTests.swift`: a story un-skips only its own methods

## UI tests

- Test classes are `@MainActor`.
- Launch with `XCUIApplication.launchQuire(for: self)`.
- Select tabs with `app.tab("nav-…")`, never by label text.

## Commands

CI runs the same commands; the full contract is [docs/CI-SPEC.md](docs/CI-SPEC.md). Needs Xcode (version in
`.xcode-version`), XcodeGen 2.49.1 and SwiftLint.

- Regenerate the project: `make project`
- Build (Simulator, no signing team): `make build`
- All tests (package + host-app + UI) on the Simulator: `make test`
- Unit tests only (package + host-app): `make unit-test`
- UI / e2e journeys only: `make ui-test`
- QuireKit tests on macOS, fast: `make package-test` (`swift test --package-path Packages/QuireKit`)
- Lint: `make lint` (`swiftlint --strict` + `swift-format lint --strict`); auto-format: `make format`
- `make` creates a Simulator named "Quire Test iPhone" on first use (`scripts/simulator.sh`); `make sim-delete`
  removes it. Build output goes to `.build/DerivedData` (git-ignored); delete it when done.
- CI (the Xcode in `.xcode-version`, iOS 26 Simulator) is the source of truth. A newer local Xcode may accept code CI
  rejects: no APIs newer than iOS 18 without `#available`, and only language features of the CI toolchain.

## Package pins

Never commit either `Package.resolved` unless the PR changes `Packages/QuireKit/Package.swift` or `.xcode-version`
(CI enforces this). A local build may rewrite both, so after any local build restore them:

```sh
git checkout origin/main -- Packages/QuireKit/Package.resolved Quire.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved
```

Stage files explicitly; never `git add -A` or `git add .`. Re-pin only in a dependency PR, by committing the
`package-resolved` artifact of a CI run (docs/CI-SPEC.md "Pins").

## Branches and merging — hard rules

```
agent/<story-id>-<slug>  ──PR──▶  main  ──tag v<version>──▶  release
```

- Every change is a feature branch from `origin/main` plus a pull request **into `main`**. There is no `dev-rc`
  branch yet; it may come later, when releases matter. Never commit or push to `main` directly.
- **The orchestrator merges**, only after review and with CI green (build, lint, unit tests and UI tests).
  Implementers never merge.
- Only the human tags and releases.
- Do not weaken, skip or delete a test or a check to get green.

## Test-driven development

- **Per user story:** unit tests are defined first and committed failing, then the implementation.
- **Per epic:** the epic's UI-test journey is written before its stories (skipped with a `QMOB-iE<n>` marker), each
  story un-skips what it satisfies, and the epic is done when none remain. Never write the skip literal in comments
  or doc strings: the release gate greps for it.
- **Open question:** whether skipped journey tests (`XCTSkip("QMOB…")`) may land on `main` is pending with the owner
  ([docs/spec/open-decisions.md](docs/spec/open-decisions.md)). Until answered, do not land one without the owner's
  agreement. `release.yml` refuses any tag that contains one.
- Network code is tested against the shared contract fixtures (`docs/api/fixtures/mobile-v1/` in `EzraGubbay/quire`).

## Working rules

- Work only on the story you were given: **one story, one branch, one PR, one implementer.**
- Branch name: `agent/<story-id>-<short-slug>`. The PR targets `main`; the body names the story, references its epic
  issue (`Refs #<n>`), ticks each acceptance criterion and lists tests and deviations.
- If acceptance criteria are ambiguous, ask the orchestrator (or comment on the issue) and stop.
- Stay inside the paths the story owns. No drive-by refactors, reformatting or renames.
- Never edit `.github/` unless the story lists that workflow. Never touch secrets or signing configuration.
- This repo is public: no local paths, hostnames, addresses, emails, personal names, course names or real course
  content in code, fixtures, commits or PRs.
- Write `@attributes` and other `@words` in backticks in issues, PRs and comments so GitHub does not notify people.

## Secrets

Never create, read, print or commit secrets: signing certificates, provisioning profiles, App Store Connect keys,
device tokens, GitHub tokens. Their setup is human-only.

## Definition of done

- Every acceptance criterion is ticked in the PR body; tests were written first and are in the PR.
- The story's verification commands pass; CI is green.
- No changes outside the story's scope.

## Planning structure

- Epic (parent issue, type Feature, label `epic`) → User story (sub-issue, label `story`, size XS–M) → Tasks.
- Sprints are milestones; one sprint = one release. Plan: `docs/BACKLOG.md` and `docs/spec/roadmap.md`.
- Labels: `agent-ready`, `needs-spec`, `human-only`, `spike`, `agent:claude`, `agent:gemini`, `epic`, `story`, `task`,
  `ios`.
