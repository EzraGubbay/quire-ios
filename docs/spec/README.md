# Quire for iOS: spec and roadmap

Status: **proposal, for owner review.** Written 2026-12-24 against `quire-android` `dev-rc` (v1.2.1 plus the A3 batch)
and mobile contract **1.10.0** on quire `main`, with contract **1.11.0** (change feed) open in EzraGubbay/quire#281.

The freeze condition in [AGENTS.md](../../AGENTS.md) ("frozen until Android v1.1.0 ships") is met: Android is at
v1.2.1. Nothing here starts work. The owner reopens "iOS Sprint 1" after deciding the items in
[open-decisions.md](open-decisions.md).

## Documents

| File | What it answers |
|---|---|
| [parity-matrix.md](parity-matrix.md) | Every Android feature and integration, its iOS equivalent, parity level, and platform notes |
| [architecture.md](architecture.md) | Minimum iOS, Swift 6, modules, state, networking, persistence, transfers, PDF, push, extensions, a11y/RTL |
| [backend-changes.md](backend-changes.md) | What `EzraGubbay/quire` must add for iOS (all additive under the v1 contract rules) |
| [testing-and-release.md](testing-and-release.md) | Test pyramid, fixtures, CI on macOS runners, signing, TestFlight, versioning |
| [roadmap.md](roadmap.md) | Milestones M0 to M6, epics, stories with acceptance criteria and sizes, mapped onto issues #1 to #8 |
| [open-decisions.md](open-decisions.md) | Decisions only the owner can make, each with a recommendation; risks; the cost of two platforms |

## Executive summary

**What we build.** A native Swift 6 + SwiftUI iPhone client that talks only to `/api/mobile/v1`, the same contract,
fixtures and acceptance journeys as Android. The UI is iOS-native (NavigationStack, TabView, sheets, Dynamic Type,
VoiceOver), not a port of the Compose layouts. Behaviour parity, not pixel parity.

**Key technical choices** (justified in [architecture.md](architecture.md)):

- **iOS 18 minimum.** Same device floor as iOS 17 (iPhone XS/XR), so it costs no hardware, and it gains the
  Observation framework at full maturity, the new `TabView`/`Tab` API, `@Entry`, and scroll-geometry APIs.
- **GRDB (SQLite)** for the offline cache, not SwiftData: explicit, tested migrations like Room's; one database
  shared through an App Group with the Share Extension and the Notification Service Extension; `Sendable` and
  predictable under Swift 6 strict concurrency.
- **swift-openapi-generator** for types and the JSON client, generated from a vendored copy of
  `mobile-v1.openapi.yaml` whose hash is checked against `INDEX.json.generatedFrom`. Byte transfers stay hand-written
  on background `URLSession`s.
- **Contract drift CI** that mirrors Android's: vendored fixtures plus `CONTRACT_SHA`, a daily check against quire
  `main`, required on the release PR.
- **PDFKit** for the viewer, **Quick Look** for originals (PPTX/DOCX preview in-app, better than Android's "open
  with"), **Keychain** (`AfterFirstUnlockThisDeviceOnly`, shared access group) for the device token.
- **Background URLSession** for downloads and uploads (the server's raw-body upload and strong-ETag ranges fit it
  directly), **BGTaskScheduler** plus the 1.11 change feed for sync.
- **Push, if the owner wants it: direct APNs**, not Firebase on iOS. It needs new, additive server endpoints because
  the push `platform` enum is frozen at `android`. Ids-only payloads are kept through a Notification Service
  Extension that fills in titles on the device.

**MVP ("reader-first", M1 to M3, TestFlight v0.3.0):** pair by QR or code, browse courses, sessions, files and notes
offline, read PDFs with resume and downloads, read notes with math, and chat with streaming answers and citations.
That is what the existing iOS scope already promised, minus background sync and upload.

**Full parity (M4 and M5, v1.0.0 then v1.1.0):** background sync and offline pinning, uploads with a Share
Extension and release hardening (v1.0.0), then push notifications (v1.1.0). Items that are Android-only by nature (Obtainium updater, Material You
colours) are replaced by the platform equivalent or dropped. Optional iOS extras (widgets, Spotlight, App Intents)
are a separate, deferred epic (M6).

**Effort.** 44 stories to the MVP and 62 to full parity, across 9 epics (two of them server stories for push), plus
6 optional extras; sizes in [roadmap.md](roadmap.md). Android took 68 stories for the same ground including its
API layer. iOS reuses Android's specs, journeys and contract, so most stories are smaller.

**Top owner decisions** (detail and recommendations in [open-decisions.md](open-decisions.md)):

1. Test device and Apple Developer Program membership. Nothing ships to a phone without both, and the owner's
   daily phone is Android.
2. Push on iOS: still out of scope (the current README), or in scope as M5 via direct APNs.
3. Distribution: TestFlight internal testing (recommended) or the App Store.
4. Bundle id and App Group / Keychain group names (they cannot change after the first TestFlight build).
5. Generated client (swift-openapi-generator) or hand-written DTOs like Android.

**Backend changes** ([backend-changes.md](backend-changes.md)): none for the MVP. For full parity: merge the change
feed (EzraGubbay/quire#281, already planned for Android A7), and update the contract docs so iOS counts as a consumer. For push
only: an APNs registration endpoint set, an APNs transport in the push sender, and an APNs key secret.
