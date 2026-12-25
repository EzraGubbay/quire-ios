# Architecture

The constraints come from [AGENTS.md](../../AGENTS.md) (native Swift + SwiftUI, platform frameworks first, no
WebView-wrapped UI, iOS-native look) and from the Android app, whose behaviour, contract and journeys iOS reuses.
Where this document says "decide", the decision and its recommendation are in [open-decisions.md](open-decisions.md).

## 1. Platform baseline

| Item | Choice | Why |
|---|---|---|
| Minimum iOS | **18.0** | iOS 17 and 18 support exactly the same iPhones (XS/XR, 2018, and later), so 18 costs no devices. It gives `@Observable` with the iOS 18 fixes, the `TabView { Tab(…) }` API, `@Entry` for environment keys, `onScrollGeometryChange`, tinted/dark app icons, and VisionKit's mature scanner. iOS 26 would drop the XS/XR for little gain; raise the floor yearly with the "current minus one" rule |
| SDK / Xcode | The newest stable Xcode, pinned in `.xcode-version` and on CI | App Store Connect requires recent SDKs for uploads. Building with the newest SDK also gives the current system look (Liquid Glass on iOS 26+) for free on standard controls |
| Language | **Swift 6 language mode, complete strict concurrency**, warnings as errors | Data races are compile errors. Matches the request and keeps background transfer code honest |
| Default isolation | App target: `MainActor` default isolation (Swift 6.2 "approachable concurrency"). Packages: nonisolated default | UI code needs no annotations; library code stays explicit about what crosses actors |
| Devices | iPhone only, portrait and landscape | iPad layouts are out of scope (README). The app may run on iPad in compatibility mode |
| UI language | English, in a String Catalog (`Localizable.xcstrings`) | Matches Android (English UI, Hebrew content). The catalog makes a Hebrew UI a translation task later, not a refactor |
| Third-party dependencies | Only: **GRDB** (SQLite), **swift-openapi-generator/runtime/urlsession** (Apple), **swift-markdown** (Apple), **SwiftMath** (LaTeX), and test-only **swift-snapshot-testing** and **FlyingFox** | Each replaces something with no platform equivalent. All via SwiftPM, versions pinned in `Package.resolved` |

## 2. Repository and module layout

One Xcode project (`Quire.xcodeproj`) with a thin app target and its extensions, and one local Swift package
(`Packages/QuireKit`) holding almost all code as separate targets. Targets enforce the dependency direction, build
in parallel, and test without the app host where possible.

```
Quire.xcodeproj
├── Quire                   app target: @main App, composition root, Info.plist, entitlements, assets
├── QuireShareExtension     M4: share sheet → course picker → upload queue
├── QuireNotificationService M5 (if push): fills in titles for alert pushes
├── QuireTests              host-app tests (Keychain, background session wiring)
└── QuireUITests            XCUITest journeys + FlyingFox fixture server
Packages/QuireKit (SwiftPM)
├── QuireAPI                generated OpenAPI types + client, auth/base-URL middleware, error mapping,
│                           NDJSON chat stream; vendored contract (openapi.yaml, fixtures, CONTRACT_SHA)
├── QuireCore               pure domain: models, pair-URI parser, files filter/sort, citation parser,
│                           Markdown segmentation, resume planner, pinning policy, sync diff. No UIKit
├── QuireStore              GRDB database, migrations, record types, repositories, FTS search
├── QuireSession            Keychain token store, session state machine, account wipe
├── QuireTransfers          background URLSession download + upload engines, file paths, ETag sidecars
├── QuireSync               BGTaskScheduler registration, change-feed runner, pinned auto-download
├── QuirePush               M5: APNs registration, payload parsing, routing targets (shared with the NSE)
├── QuireDesignSystem       tokens, components, Markdown + math renderer
├── QuireFeatures           one folder per feature: Auth, Courses, Search, Viewer, Downloads, Notes, Chat,
│                           Uploads, Settings, Notifications — views + @Observable view models
└── QuireTestSupport        fixture loader, fakes, in-memory database, test clock
```

Dependency rule: `Features → (DesignSystem, Sync, Transfers, Session, Store, API) → Core`. `Core` imports only
Foundation. Extensions link only what they need (`Store`, `Session`, `Transfers`, `Push`, `DesignSystem`), never
`Features`.

Folder names mirror Android's `core/*` and `feature/*` so a story spec can name both trees side by side.

## 3. State management and navigation

- **MVVM with `@Observable`**, the closest match to Android's ViewModel + `StateFlow`, so stories translate one to one
  and agents work in a familiar shape. View models are `@MainActor final class`, own a `State` value type, expose
  intent methods, and subscribe to repository `AsyncSequence`s in a `.task` modifier, which cancels with the view.
  TCA was considered and rejected: a large dependency and a second paradigm for a small team of agents.
- **Dependency injection** without a framework: a composition root builds an `AppEnvironment` (protocol-typed
  repositories, clients, clock) and passes it through SwiftUI's `@Environment` with `@Entry` keys. Tests and
  previews inject fakes. This replaces Hilt.
- **Navigation**: `TabView` with three `Tab`s (Courses, Downloads, Chats), each with its own
  `NavigationStack(path: $router.paths[tab])` over a `Route` enum (`.course(slug)`, `.viewer(course, fileId, page?)`,
  `.note(course, noteId)`, `.courseThreads(course, documentId?)`, `.conversation(…)`, `.search`, `.uploads`,
  `.settings`). Routes are `Codable`, so the stack survives process death through `@SceneStorage`.
- **Router** (`@Observable`, main actor) is the single entry for deep links (`quire://pair`), notification taps and
  share-extension hand-offs. It builds a real back stack (Courses → course → target), like Android's
  `PushTargetResolver`.
- **Session gate**: the root view shows Pair or the tab shell from `SessionStore.state`; a 401 anywhere flips it.

## 4. Networking

### 4.1 Contract and generated client

- `QuireAPI/Contract/` vendors **byte-identical** copies of `docs/api/fixtures/mobile-v1/*` (with `INDEX.json`) and
  `docs/api/mobile-v1.openapi.yaml` from quire, plus `CONTRACT_SHA` (sha256 of `INDEX.json`) and `CONTRACT_SOURCE`
  (`repo@commit`). `scripts/sync-contract.sh <ref>` is a port of Android's script with one addition: it fetches the
  OpenAPI file at the same commit and fails unless its sha256 equals `INDEX.json.generatedFrom`. So the spec the
  client is generated from is provably the one the fixtures came from.
- **swift-openapi-generator** (Apple) generates `Types` and `Client` from the vendored YAML. Recommendation: run the
  generator through a script and **commit** the output (`Generated/`), rather than the build plugin, so builds need
  no plugin trust prompt, diffs show contract changes in review, and CI checks that the committed output is current.
- Transport: `URLSessionTransport` on a default (foreground) session. Middlewares: base URL (the paired server),
  bearer token from `SessionStore`, `Idempotency-Key` where the operation takes one, and 401 detection.
- Error mapping: every non-2xx body decodes to the error envelope → `APIError(code: ErrorCode, message, retryable)`.
  `ErrorCode` is an open Swift enum with `.unknown(String)`, because new error codes are allowed in v1. Retry UI
  reads `retryable` only, as `CONTRACT.md` §6 requires.
- Closed enums (`CONTRACT.md` §5) decode strictly; the open string sets (`error.kind`, `Citation.kind`,
  `SemesterKey.term`, `NoteLink.kind`, push `type`) are plain strings in the spec and are wrapped in
  `RawRepresentable` structs with known constants. Unknown response keys are ignored.
- **Fallback**: if the spike (story iE3-SP) finds the generator cannot represent part of the spec cleanly, those
  operations get hand-written `Codable` DTOs in the same target. The contract tests do not change.

### 4.2 What stays hand-written

| Path | Why not generated |
|---|---|
| `POST …/threads/{id}/messages` (NDJSON) | Needs incremental line decoding: `URLSession.bytes(for:)` → `AsyncLineSequence` → `JSONDecoder` per line → `AsyncThrowingStream<ChatEvent, Error>`. Event types `user`, `delta`, `done`, `error`; unknown types ignored. Handles the `Idempotent-Replayed` header and the pre-stream error envelope |
| `GET …/files/{id}/content` (bytes) | Range, `If-Range`, `If-None-Match`, `HEAD`, 206/304/416 handling, and background sessions, which only work with delegate callbacks, not async/await |
| `POST …/uploads` (raw body) | Background `uploadTask(with:fromFile:)` with `Idempotency-Key`; the generated client cannot run on a background session |

### 4.3 Reachability and retry

`NWPathMonitor` drives the offline banner and an exponential back-off (Android A10). The API's `retryable` decides
whether Retry is offered. Requests honour `allowsExpensiveNetworkAccess` and `allowsConstrainedNetworkAccess` from
the "Wi-Fi only" setting and Low Data Mode.

## 5. Persistence and offline

**Decision: GRDB over SwiftData.**

| Need | GRDB | SwiftData |
|---|---|---|
| Explicit, versioned, tested migrations (Android has 7 Room schemas with migration tests) | `DatabaseMigrator` with named migrations; tests open each older schema and migrate | Lightweight migrations are implicit; custom `SchemaMigrationPlan` is coarse and hard to test |
| Shared by app, Share Extension, Notification Service Extension | `DatabasePool` in the App Group container, WAL, documented multi-process setup | Works with an App Group container, but its multi-process behaviour is less predictable |
| Swift 6 strict concurrency | `DatabasePool`/`DatabaseQueue` are `Sendable`; async read/write APIs | `ModelContext` and models are not `Sendable`; needs `@ModelActor` everywhere |
| Reactive UI | `ValueObservation` → `AsyncSequence` | `@Query` (view-only) |
| Search | SQLite FTS5 | No full-text search |
| Inspectability, debugging | Plain SQL, any SQLite tool | Opaque store |

Cost: one well-maintained dependency (GRDB, maintained since 2015, MIT).

**Schema** (v1 mirrors Room schema 7): `courses`, `course_counts`, `sessions`, `files` (with `order`),
`notes`, `note_bodies` (Markdown, `bodyNormalized`, `links`, ETag), `downloads`, `reading_positions`, `threads`,
`uploads`, plus iOS-only `sync_state` (change-feed cursor, last success), `search_fts` (FTS5 over course, file and
note titles), and `pins`. Every table is keyed per account (server URL + login), so nothing assumes one user.

**Files on disk** (all in the App Group container so extensions can read them):

| Directory | Content | Data protection | Backup |
|---|---|---|---|
| `Library/Application Support/Quire/db/` | GRDB database | `completeUntilFirstUserAuthentication` (background sync must open it) | Excluded |
| `…/Downloads/<account>/<course>/<fileId>.<ext>` + `.etag` sidecar | User downloads and pinned files | Same | Excluded (`isExcludedFromBackup`); re-downloadable, mirrors Android `allowBackup=false` |
| `Library/Caches/Quire/viewer/` | Stream-to-cache copies | Same | Caches (system may purge) |
| `…/Uploads/staging/` | Files copied in for upload | Same | Excluded; deleted after `done`/`failed` |

Settings live in `UserDefaults(suiteName: appGroup)`; the token lives in the Keychain (§9).

## 6. Background work

| Work | Mechanism | Details |
|---|---|---|
| User downloads | Background `URLSession` (`isDiscretionary = false`) | One session id per app; tasks tagged with `taskDescription = fileId`. Resume data kept on failure; the server's strong ETag makes `If-Range` resume valid. Completion moves the file into Downloads and updates GRDB. `.backgroundTask(.urlSession(id))` in the `App` handles relaunches |
| Pinned auto-downloads | Same session, `isDiscretionary = true` for large batches | Scheduled by the sync runner. Storage cap and "keep the old copy until the replacement fits" are pure `QuireCore` policies ported from Android (quire-android issue 144) |
| Metadata sync | `BGAppRefreshTask` (`app.quire.sync`) + on foreground + "Sync now" | Runs the change feed (§7). The system chooses the time; the setting is on/off with an earliest-begin hint (6 h default), not a promise |
| Large catch-up | `BGProcessingTask` (`app.quire.catchup`, requires network) | After a `reset: true`, or many pinned changes |
| Uploads | Background `URLSession` upload from file | `Idempotency-Key` stored per upload row; on completion parse the 202 job, then poll `GET /uploads/{id}` while foreground and on each refresh task until `done`/`failed`; local result notification |
| Share Extension uploads | Background session with `sharedContainerIdentifier` = App Group | The extension stages files, writes `uploads` rows and starts the tasks; the app receives the session events later |
| Long user-started work (optional, iOS 26+) | `BGContinuedProcessingTask` | System progress UI for "download whole course" or a big upload; behind `#available` |

Background tasks are registered at launch, rescheduled after each run, and never assumed to run. Everything also
runs on foreground, so a user who never grants Background App Refresh still gets fresh data when they open the app.

## 7. Sync with the change feed (contract 1.11.0)

Implements the algorithm documented in EzraGubbay/quire#281, the same as Android A7:

1. First run: `GET /changes` with no `since` → `reset: true` + `next`. Store `next` **before** the full refresh.
2. Then page with `since` while `hasMore`; apply each change: `file` → refetch the file (re-download if pinned, with
   `If-None-Match`); `note` → refetch; `session` → refetch the course's sessions; `course upsert` → refetch the
   course list and drop local courses it no longer contains; `course delete` → drop the course, pins and downloads;
   unknown entity → ignore; a 404 on refetch → drop.
3. `reset: true` later → full reconcile, then continue from `next`.
4. Against a server older than 1.11.0 (`apiVersion` from `GET /me`), fall back to snapshot refresh of each course.

## 8. Viewer, notes rendering, chat rendering

- **PDF**: `PDFView` in a `UIViewRepresentable`, `displayMode = .singlePageContinuous`, `autoScales`, page
  indicator and jump-to-page as SwiftUI overlays, reading position (page index, scale) saved on page change with a
  debounce. Page views get `accessibilityIdentifier("pdf-page-{n}")` for the journey.
- **Originals**: `QLPreviewController` (Quick Look) for `format=original` files without a PDF, after a download to
  the cache.
- **Markdown + math** (port of Android ADR 0002, decision recorded as iOS ADR 0001 by spike iE5-SP):
  - Parse with Apple's **swift-markdown**. Segment into blocks: prose blocks and block-math (`$$…$$` at a line
    start), the same seam as Android's `NoteBlock`.
  - Prose renders as SwiftUI `Text` from an `AttributedString` built from the Markdown AST (headings, emphasis,
    lists, tables as `Grid`, code, links, wiki-links, citations). Inline math is rendered by **SwiftMath** to an
    image and interpolated into `Text` with baseline offset.
  - Block math renders as its own view (`MTMathUILabel` in a representable), tagged `note-math` / `answer-math`, with
    the LaTeX source as its VoiceOver label.
  - RTL: each paragraph gets its base direction from its first strong character, so a Hebrew paragraph with inline
    math lays out right-to-left while formulas stay left-to-right.
  - No WebView (same rule as Android). Streaming answers re-render only the last, unsettled block.

## 9. Security

- **Token**: Keychain `kSecClassGenericPassword`, service `app.quire.session`, account = server URL,
  `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, access group shared with the extensions. Never logged (all
  `Logger` interpolations of request data use `privacy: .private`), never in backups.
- **Transport**: HTTPS only (ATS default). Debug and UI-test builds add `NSAllowsLocalNetworking` for the loopback
  fixture server, mirroring Android's debug-only cleartext rule for `localhost`. No `NSAllowsArbitraryLoads`.
- **Pairing input**: `quire://pair` parameters validated by the same rules as Android's `PairUriParser` before use.
- **Secrets in the repo**: the existing `.gitignore` and a CI guard (see [testing-and-release.md](testing-and-release.md)).

## 10. Push (only if decision D2 is yes; milestone M5, epic iE8)

- **Direct APNs**, not Firebase on iOS. Reasons: no third-party SDK or Google services plist in the app; APNs
  token-based auth (a `.p8` key, ES256 JWT) needs no new server dependency (`node:http2` + `node:crypto`), mirroring
  how the FCM transport was built; and Firebase's iOS path still needs an APNs key anyway.
- The app registers for remote notifications only after the user enables notifications in context, then calls the
  new `PUT /push/apns-registration` (token hex, environment `sandbox`/`production`, categories, the event `types`
  it understands, app version). Re-register on every launch and token change; delete before sign-out.
- **Alert pushes** (`apns-push-type: alert`) with `mutable-content: 1`, `aps.alert` as localisation keys
  (`title-loc-key`/`loc-key`, generic text bundled in the app), and the same id-only data keys as the FCM payload.
  The **Notification Service Extension** (`QuirePush` + `QuireStore`) parses the data, reads names from the shared
  database (or the API with the shared Keychain token, 5 s budget), and rewrites the title and body exactly as
  Android's `PushNotificationFactory` does. If it times out, the generic text stays.
- `apns-collapse-id` = Android's tag; `thread-id` = `course:{courseId}`; `apns-priority` 10 for `homework.due` and
  `push.test`, 5 otherwise; `apns-expiration` = the event's TTL; `interruption-level: time-sensitive` for
  `homework.due` (Time Sensitive Notifications entitlement).
- Notification categories are toggled in-app and filtered on the server, like Android. iOS has no per-channel system
  settings, so the Android "channel blocked in system settings" rows become one "Notifications are off in iOS
  Settings" row.

## 11. Extensions and system integration

| Integration | Milestone | Notes |
|---|---|---|
| URL scheme `quire://pair` | M1 | Universal links are not used: they bind the app to fixed domains, and every Quire server is self-hosted on its own origin |
| Share Extension | M4 | Activation rule: `public.pdf`, `net.daringfireball.markdown`, plain text files named `.md`; max 10 files. Copies by file URL into the App Group (extension memory limit is about 120 MB). The course picker reads the shared database; no network needed to pick |
| Notification Service Extension | M5 | Only with push |
| Widgets (WidgetKit), Spotlight (Core Spotlight), App Intents / Shortcuts, Live Activities | Deferred ("iOS extras" epic) | Not Android features. Candidates: "Recent files" widget, Spotlight for course and file titles opening the viewer, an "Ask Quire about…" App Intent |

## 12. Accessibility, Dynamic Type, RTL

- Every interactive element has an accessibility label; identifiers reuse Android's kebab-case test tags.
- Dynamic Type up to the largest accessibility size; layouts switch to vertical stacks with `ViewThatFits` and
  `@Environment(\.dynamicTypeSize)`. Literata scales with `relativeTo:`.
- Snapshot matrix per component: light, dark, RTL (Right-to-Left pseudolanguage), AX3 text size.
- Reduce Motion respected for any custom transition; Increase Contrast and Bold Text honoured through system styles.
- Course names, note bodies and answers are natural-aligned; the UI chrome stays left-to-right in English and mirrors
  automatically if a Hebrew UI is added later.

## 13. Errors, logging, telemetry

- `os.Logger` with subsystems per module; no tokens, server URLs or content in logs (`privacy: .private`).
- **MetricKit** subscriber collects crash and hang diagnostics on the device; TestFlight crash reports arrive in App
  Store Connect. No third-party analytics or crash SDK (Android has none either).
- User-facing errors use the same plain-words messages as Android, keyed by error code and stream `kind`.
- A hidden "Diagnostics" row in Settings (version, contract version from `GET /me`, last sync, pending transfers)
  helps support without logs leaving the phone.
