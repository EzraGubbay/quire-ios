# CI spec

The contract CI enforces (iE0-S0). It implements [spec/testing-and-release.md](spec/testing-and-release.md) §4–§6.
If CI and this document disagree, fix one of them in the same PR.

## Workflows and jobs

Job names are the required status-check contexts. Do not rename them.

| Workflow | Job | Runs on | Trigger | What it does | Required on |
|---|---|---|---|---|---|
| `ci.yml` | `detect` | ubuntu | PR into `dev-rc`/`main`, push to `dev-rc`/`main`, dispatch | Decides which jobs are live (project exists, UI tests exist). **Secret guard**: fails if a `.p12`, `.mobileprovision`, `.cer`, `AuthKey_*.p8`, `.env*`, `Signing.local.xcconfig` or `xcuserdata/` is tracked, or any file contains a PEM private key. **Pins guard** (PRs): fails if a `Package.resolved` changed without a change to `Packages/QuireKit/Package.swift` or `.xcode-version` | `dev-rc`, `main` |
| `ci.yml` | `lint` | macOS | same | `swiftlint --strict` and `swift-format lint --strict` | `dev-rc`, `main` |
| `ci.yml` | `build` | macOS | same | Committed `Quire.xcodeproj` equals what `project.yml` generates; the packages Xcode resolves equal the committed workspace pins (`scripts/ci/check-pins.py`); `xcodebuild build-for-testing` for the Simulator, producing `Quire.xctestproducts` (uploaded for the test jobs) | `dev-rc`, `main` |
| `ci.yml` | `unit-tests` | macOS | same, after `build` | `xcodebuild test-without-building -skip-testing:QuireUITests` on the pinned Simulator (every QuireKit test target and the host-app `QuireTests`), then `swift test --package-path Packages/QuireKit` on macOS | `dev-rc`, `main` |
| `ci.yml` | `e2e` | macOS | PR into `main`, push, dispatch; after `build` | `xcodebuild test-without-building -only-testing:QuireUITests`; on a release PR (`dev-rc` → `main`) first the **release gate** | `main` |
| `contract-drift.yml` | `contract-drift` | ubuntu | PR, push, daily, dispatch | `sync-contract.sh` self-test; vendored files match `INDEX.json`; `CONTRACT_SHA` matches; vendored OpenAPI hashes to `generatedFrom`; quire `main`'s `INDEX.json` equals `CONTRACT_SHA`, else prints added/removed/changed files. A network failure is reported as such, never as a pass | `main` |
| `release.yml` | `release` | macOS | tag `v*`, dispatch | Tag = `MARKETING_VERSION` and on `main`; the release gate; if the signing secrets exist: unit tests, archive, upload to TestFlight, GitHub Release with dSYMs. Without the secrets it **skips the signed steps with a notice and stays green** | — |

A job skipped by `detect` satisfies a required check.

## Pins

| What | Where | Notes |
|---|---|---|
| Xcode | `.xcode-version` | `scripts/ci/select-xcode.sh` fails, listing what is installed, if the runner lacks it. Bump image and pin together |
| Runner image | `runs-on: macos-26` in the workflows | |
| XcodeGen | `XCODEGEN_VERSION` + `XCODEGEN_SHA256` in `ci.yml` | Checksum-verified release zip. `scripts/generate-project.sh` refuses any other local version |
| Simulator | `SIM_DEVICE_TYPE` + `SIM_RUNTIME` in `ci.yml` and `release.yml`, `scripts/simulator.sh` | `scripts/simulator.sh` fails if the image lacks the runtime: bump image, Xcode and runtime together. Locally it uses the newest installed runtime unless `SIM_RUNTIME` is set. The CI image has no iOS 18 runtime; the iOS 18.0 floor is enforced at compile time (availability checks), at run time only by local runs on an iOS 18 Simulator |
| SwiftPM dependencies (Xcode builds) | `Quire.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`, written by the CI Xcode | CI fails if Xcode resolves anything else. To re-pin, commit the `package-resolved` artifact of a CI run. Xcode versions resolve differently and disagree on `originHash`, so a file written by a newer local Xcode is not a valid pin. **Never commit either `Package.resolved`** unless the PR changes `Package.swift` or `.xcode-version` (the pins guard enforces this); if a local build rewrote one, `git checkout origin/main -- <file>` before committing |
| SwiftPM dependencies (`swift test`) | `Packages/QuireKit/Package.resolved` | Same direct versions; informational for transitive ones |

## Release gate

A release PR into `main` (head `dev-rc`) fails while any `XCTSkip("QMOB` remains under `QuireUITests/`. Journey-first
cases are skipped with exactly that literal plus the epic id; keep the literal out of comments and doc strings in
`QuireUITests/`, or the grep false-fails.

Bootstrap note: until the owner creates `dev-rc` and its rulesets (M0-H3), feature PRs target `main` directly and the
PR gate does not apply to them; `release.yml` runs the same grep on every release tag, so no tag ships a skipped case. The owner has agreed that skipped journey cases may land on `main` in that period (2026-12-25).

## Signing and secrets

CI never signs for a device. Simulator builds are ad-hoc signed (`CODE_SIGN_IDENTITY = -`, no team; see
`Config/Base.xcconfig`), which still embeds the entitlements, so App Group and Keychain tests run.

The release lane uses the App Store Connect API key (cloud-managed signing). Secrets, set by the owner only:
`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64`, `APPLE_TEAM_ID`. `CURRENT_PROJECT_VERSION` is the workflow run
number (strictly increasing, as App Store Connect requires).

## Accepted gaps (no device in CI)

Real camera QR scanning, real background scheduling (BGTask timing, discretionary transfers), share-sheet invocation
from third-party apps and real APNs delivery. They are on the per-release device checklist.
