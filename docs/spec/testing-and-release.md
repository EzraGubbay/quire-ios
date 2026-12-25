# Testing, CI and release

Same rules as Android ([AGENTS.md](../../AGENTS.md)): TDD per story, an e2e journey per epic written first, feature
branch → `dev-rc` (build, lint, unit tests) → release PR → `main` (plus e2e and contract drift) → tag. This file
replaces the "intended commands" in AGENTS.md once iE0 lands; iE0's first story writes it out as `docs/CI-SPEC.md`.

## 1. Test pyramid

| Layer | Framework | Runs on | What it covers |
|---|---|---|---|
| Pure unit | **Swift Testing** (`@Test`, `#expect`) | `swift test` on macOS for `QuireCore`, `QuireAPI` decoding; simulator for UIKit-linked targets | Parsers (pair URI, NDJSON, citations, Markdown segmentation), files filter/sort, resume planner, pinning and cap policy, change-feed reducer, error mapping |
| Contract | Swift Testing | macOS | Every vendored fixture decodes with the generated types; strict mode fails on keys the types do not model (re-encode and compare key sets) so a new server field is noticed, like Android's `ContractStrictDecodeTest` |
| Persistence | Swift Testing + in-memory / temp-file GRDB | macOS | Repositories, FTS search, every migration from each earlier schema (a frozen SQL dump per version, like Android's Room schema JSONs) |
| Network | Swift Testing + `URLProtocol` stub on an ephemeral session | macOS | Middlewares, 401 handling, error envelope, Range/304/416, chat stream against the `.ndjson` fixtures including split chunks |
| View model | Swift Testing, `@MainActor`, fake repositories, test clock | simulator | State transitions per screen |
| Snapshot | **swift-snapshot-testing** | simulator, pinned device + OS | Every design-system component and key screens: light, dark, RTL pseudolanguage, AX3 Dynamic Type. Goldens in `__Snapshots__/`, re-recorded only for an intended visual change |
| Host-app integration | XCTest in `QuireTests` (app host) | simulator | Keychain round trip with the access group, background session wiring, App Group paths |
| UI / e2e journeys | **XCUITest** | simulator | One journey class per epic against the fixture server (§2) |
| Device-only | Manual checklist per release | the test iPhone | QR with the real camera, background refresh and background transfers under real scheduling, share sheet from other apps, real push |

Rules carried over from Android's `docs/TESTING.md`:

- Never wait unbounded. Every async test has a time limit (`.timeLimit(.minutes(1))`); UI tests use
  `waitForExistence(timeout:)` with explicit timeouts.
- Tests find UI by `accessibilityIdentifier`, never by display text.
- Vendored fixtures are never hand-edited to make a test pass.

## 2. Shared fixtures and the UI-test server

- **Contract fixtures**: `Packages/QuireKit/Sources/QuireAPI/Contract/mobile-v1/` (byte-identical, verified by
  `CONTRACT_SHA`). Unit and contract tests read them directly.
- **Journey fixtures**: `QuireUITests/Fixtures/`. Copy Android's `app/src/androidTest/assets/fixtures/` set (same
  names and shapes) at iE0 time; they are derived from the contract fixtures. The same file names make cross-platform
  comparison trivial.
- **Fixture server**: **FlyingFox** (Swift-concurrency HTTP server) started by each UI test on `127.0.0.1` with a
  random port. It routes by method and path, exactly like Android's path-routed `MockWebServerRule`, and runs in
  **strict mode**: an unmatched request gets an immediate 500 and the test fails afterwards, listing each unmatched
  `METHOD /path`. Supports Range, ETag/304 and NDJSON streaming with configurable pacing (so the stop and mid-stream
  cases are real).
- Why a real server instead of `URLProtocol` stubs: background `URLSession`s (downloads, uploads) do not use custom
  `URLProtocol` classes, and the app runs in a separate process from XCUITest.
- The app under test is launched with `-UITest` and environment `QUIRE_TEST_BASE_URL`, `QUIRE_TEST_TOKEN` (to skip
  pairing where the journey does not test it) and a fresh App Group namespace, so every test starts with empty state
  (the analog of Android's `clearPackageData`). Animations are disabled through a launch argument
  (`UIView.setAnimationsEnabled(false)`, transaction `disablesAnimations`).

## 3. Test-tag contract shared with Android

iOS uses Android's kebab-case tags from `quire-android/docs/e2e/E2…E8` **as `accessibilityIdentifier` values,
unchanged**, and journey test method names mirror Android's case names. Each iOS epic gets
`docs/e2e/iE<n>-<name>.md` listing the tags, fixtures and cases, with a column showing the Android case it mirrors or
why it is dropped (for example `systemBack_fromCourses_exitsApp` has no iOS meaning). This is the main parity lever:
the same journey, case for case.

| iOS journey | Mirrors | Epic |
|---|---|---|
| `SmokeJourneyTests` (`app-root`) | `MainActivitySmokeTest` | iE0 |
| `ShellJourneyTests` | `ShellJourneyTest` | iE2 |
| `AuthJourneyTests` | `AuthJourneyTest` | iE3 |
| `CoursesJourneyTests` | `CoursesJourneyTest` | iE4 |
| `ReaderJourneyTests` | `ReaderJourneyTest` | iE5 |
| `ChatJourneyTests` | `ChatJourneyTest` | iE6 |
| `SyncJourneyTests`, `UploadJourneyTests` | `SyncJourneyTest`, `UploadJourneyTest` | iE7 |
| `PushJourneyTests` (simulated pushes via `xcrun simctl push` payload files) | `PushJourneyTest` | iE8 |
| `SmokeJourneyTests` on the Release configuration | minified `SmokeJourneyTest` | iE9 |

**Journey-first marker**: a not-yet-implemented case starts with `throw XCTSkip("QMOB-iE<n>")`. A story removes
the skips it satisfies. The release gate fails a PR into `main` while any `XCTSkip("QMOB` remains under
`QuireUITests/`. Keep that literal out of comments and doc strings, or the grep false-fails (the same gotcha exists on
Android).

## 4. CI on GitHub Actions (macOS runners)

`quire-ios` is public, so standard GitHub-hosted macOS runners are free. Workflows: `ci.yml`, `contract-drift.yml`,
`release.yml`. Job names are the required status checks.

| Job | Trigger | Command (intended) | Required on |
|---|---|---|---|
| `detect` | all | Decide which jobs are live (project exists, UI tests exist); **secret guard**: fail if `*.p12`, `*.mobileprovision`, `*.cer`, `AuthKey_*.p8` or an `.env*` file is tracked | `dev-rc`, `main` |
| `build` | PR into `dev-rc`/`main`, push to `dev-rc` | `xcodebuild build-for-testing -scheme Quire -destination 'platform=iOS Simulator,name=<pinned device>,OS=<pinned>'` with `-skipPackagePluginValidation`; checks the committed OpenAPI output is current | `dev-rc`, `main` |
| `lint` | same | `swiftlint --strict` and `swift format lint --strict --recursive .` | `dev-rc`, `main` |
| `unit-tests` | same | `swift test --package-path Packages/QuireKit` (macOS-only targets) + `xcodebuild test-without-building -only-testing:QuireKitTests -only-testing:QuireTests` (simulator), snapshots verified | `dev-rc`, `main` |
| `e2e` | PR into `main` (required), push to `dev-rc` (signal), dispatch | `xcodebuild test-without-building -only-testing:QuireUITests` + the `XCTSkip("QMOB` release gate | `main` |
| `contract-drift` | PRs, push to `dev-rc`, daily, dispatch | Port of Android's job: vendored `INDEX.json` matches `CONTRACT_SHA`; vendored OpenAPI sha equals `generatedFrom`; quire `main` `INDEX.json` sha equals `CONTRACT_SHA`; prints added/removed/changed files on drift; network failure is reported as such, never as a pass | `main` |
| `release` | tag `v*` on `main` | §6 | — |

Runner setup: `runs-on: macos-<pinned>`, `sudo xcode-select -s /Applications/Xcode_<pinned>.app`, cache SwiftPM
(`~/Library/Caches/org.swift.swiftpm`, `.build`) and DerivedData keyed by `Package.resolved` and the Xcode version.
Pin the simulator device and OS so snapshots stay stable; boot it once per job (`xcrun simctl boot`). Result bundles
(`.xcresult`) and snapshot diffs are uploaded as artifacts.

**Without a device**, CI covers everything except: real camera QR scanning, real background scheduling (BGTask timing
and discretionary transfers; simulated with `_simulateLaunchForTaskWithIdentifier` in debug), share-sheet invocation
from third-party apps, and real APNs delivery. Those are the per-release device checklist.

## 5. Signing

- One Apple Developer Program team (human-only, decision D1). App id `<reverse-domain>.quire` with capabilities:
  App Groups, Keychain Sharing, Push Notifications (M5), Time Sensitive Notifications (M5), Background Modes (fetch,
  processing; remote-notification only if silent pushes are adopted).
- Extension app ids: `.share`, `.notification-service`, each in the same App Group and Keychain access group.
- Local development: automatic signing with the owner's team. Agents never touch signing (AGENTS.md).
- CI release signing: **manual signing** with a Distribution certificate (`.p12`) and App Store provisioning
  profiles stored as Actions secrets (base64), imported into a temporary keychain that the job deletes at the end.
  Alternative: Xcode cloud-managed signing via the App Store Connect API key (`-allowProvisioningUpdates` with
  `-authenticationKeyPath`). Recommend the API-key route: one secret set, no certificate expiry chores.
- Secrets (names only): `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64`, and with manual signing
  `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD`, `IOS_PROFILES_TAR_BASE64`.

## 6. Release pipeline

**Recommendation: `xcodebuild` + App Store Connect API, no fastlane.** Fewer moving parts (no Ruby toolchain on the
runner) and the steps are few:

1. Tag `vX.Y.Z` on `main`; the job checks the tag is an ancestor of `main` and equals `MARKETING_VERSION` in
   `Config/Version.xcconfig`.
2. Run unit tests.
3. `CURRENT_PROJECT_VERSION` = the GitHub run number (strictly increasing, which App Store Connect requires).
4. `xcodebuild archive -configuration Release`, then `xcodebuild -exportArchive` with an `ExportOptions.plist`
   (`method = app-store-connect`, `destination = upload`) authenticated by the API key. That uploads to App Store
   Connect.
5. Optionally wait for processing and set "What to Test" through the App Store Connect API (`curl` + a JWT).
6. Create a GitHub Release with the notes and the `.xcarchive`'s dSYMs as an asset (no installable binary on GitHub;
   iOS installs only through TestFlight or the App Store).

fastlane (`pilot`, `match`) is the fallback if the raw API steps prove brittle.

**Distribution (decision D3): TestFlight internal testing.** Internal testers (up to 100 App Store Connect users)
need no Beta App Review, builds appear within minutes of processing, testers get update notifications and optional
automatic updates, and crash reports come free. A build expires after 90 days, so a release at least every 90 days
keeps the app installable (one per sprint already does). The App Store is possible later; see the review risks below.

**Pre-releases**: tags with `-rcN` upload to a separate internal group ("RC"); final tags go to the main group.

## 7. Versioning and the contract

- `MARKETING_VERSION` = `MAJOR.MINOR.PATCH` (no `-rc` suffix: Apple rejects it; the `-rcN` lives only in the git tag
  and maps to the build number).
- iOS versions are **independent** of Android's (iOS starts at 0.1.0) but follow the same meaning: one sprint = one
  minor; 1.0.0 = parity with Android's reader-first scope.
- The app records the **minimum contract version** it needs (`ContractGate.minimumContractVersion` in QuireCore;
  `QuireAPI.minimumContractVersion` forwards to it) and checks `GET /me` `apiVersion` after pairing and on launch.
  Below the minimum: a clear "update the Quire server" screen;
  optional features (change feed 1.11, `autoKind` 1.10, APNs) are switched by version, as Android does.
- Release notes list the vendored `contractVersion`.

## 8. App Store review risks (if the App Store is ever chosen)

| Risk | Guideline | Mitigation |
|---|---|---|
| Reviewer cannot log in: every Quire server is self-hosted, pairing needs a web session | 2.1 (app completeness), demo account requirement | Run a public demo server with sample (non-personal) data and give a pairing code that does not expire; or stay on TestFlight internal, which needs no review |
| App looks like a thin client for a private service | 4.2 (minimum functionality), 3.1.x if anything is paid | Offline reading, downloads, native viewer and chat are real native functionality; no payments |
| AI chat output | 1.1 / 5.x (user-generated or AI content) | Answers come from the user's own server and documents; add a "report" or "copy" affordance only if asked |
| Background modes used without clear need | 2.5.4 | Declare only `fetch` and `processing` (plus `remote-notification` only if used) |
| Local network or camera prompts without a reason string | 5.1.1 | Precise `NSCameraUsageDescription`; no local-network access in Release |
| Privacy manifest and required-reason APIs | 5.1.2 | `PrivacyInfo.xcprivacy` declaring `UserDefaults` (CA92.1) and file timestamp (C617.1) reasons; no tracking; Privacy Nutrition Label "Data Not Collected" (data goes only to the user's own server) |
| Export compliance | — | HTTPS only: `ITSAppUsesNonExemptEncryption = false` |
