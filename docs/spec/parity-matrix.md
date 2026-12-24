# Feature parity matrix: Android → iOS

Source: `quire-android` `dev-rc` at the A3 batch (EzraGubbay/quire-android#218), its `docs/` (BACKLOG, CI-SPEC, TESTING, RELEASING,
ADR 0001–0003, `docs/e2e/E2…E8`), its open issues (quire-android issues 8, 54, 55, 144, 195) and mobile contract 1.10.0.

**Parity levels**

- **Same**: same behaviour and acceptance journey; only the framework differs.
- **Adapted**: same user outcome, different mechanism because iOS works differently. The note says what changes.
- **Replaced**: the Android feature exists only because of Android distribution; iOS uses the platform's own.
- **Deferred**: planned for a later milestone (see [roadmap.md](roadmap.md)).
- **N/A**: does not apply on iOS.

The **Milestone** column refers to [roadmap.md](roadmap.md). "Tags" means the Android test-tag contract in
`docs/e2e/` that iOS reuses as `accessibilityIdentifier` values (see [testing-and-release.md](testing-and-release.md)).

## 1. Shell, navigation, design system (Android E2)

| Android feature | Android implementation | iOS equivalent | Parity | M | Notes |
|---|---|---|---|---|---|
| Bottom navigation: Courses · Downloads · Chats | `NavigationBar`, nested `NavHost` in `AppShell` | `TabView` with `Tab` (iOS 18 API), one `NavigationStack(path:)` per tab | Same | M1 | Per-tab stacks keep scroll and navigation state like Android's saved back stacks |
| Settings as a pushed screen from the top bar | `action-settings` → Settings route | Toolbar button → Settings pushed on the current stack (or a sheet) | Same | M1 | Recommend a push, to keep the `screen-settings` journey identical |
| Predictive back, system back exits from Courses | `enableOnBackInvokedCallback` | Swipe-back and the nav-bar back button. iOS has no "back exits the app" | Adapted | M1 | Journey cases `systemBack_fromCourses_exitsApp` and `systemBack_fromOtherTab_returnsToCourses` have no iOS equivalent and are dropped from the iOS journey |
| Type-safe routes (`CourseRoute`, `ViewerRoute(page?)`, `NoteReaderRoute`, `CourseThreadsRoute`, `ConversationRoute`, `SearchRoute`, `UploadsRoute`) | Navigation Compose + kotlinx.serialization | `enum Route: Hashable, Codable` per tab, `navigationDestination(for:)` | Same | M1 | `Codable` routes also give state restoration via `SceneStorage` |
| Theme mode: system / light / dark, persisted | DataStore + `QuireTheme` | `@AppStorage` + `.preferredColorScheme` | Same | M1 | |
| Device colours (Material You dynamic colour, opt-in) | `dynamicColor` on Android 12+ | None | N/A | — | iOS has no wallpaper-derived palette. Setting not shown |
| Quire palette, typography (Literata reading face), shapes, spacing tokens | `core/designsystem/theme` | `QuireDesignSystem` tokens: asset-catalog colours with light/dark variants, bundled Literata, `Font.custom(_:size:relativeTo:)` | Same | M1 | Colours from the web palette, never its layouts |
| Component kit: top bar, course card, file row + type chip, section header, state views (skeleton/empty/error) | Compose components | SwiftUI views; `ContentUnavailableView` for empty/error | Same | M1 | |
| Screenshot goldens (light, dark, RTL, large font) | Roborazzi | swift-snapshot-testing on a pinned simulator | Same | M1 | |
| Contrast unit tests | JVM tests on tokens | Swift Testing on tokens (WCAG ratio) | Same | M1 | |
| App icon, themed icon, splash | Adaptive + monochrome icon, SplashScreen API | App icon with dark and tinted variants (iOS 18), launch screen from Info.plist | Adapted | M1 | Same web mark: serif "Q", cream on oxblood |
| Edge-to-edge | `enableEdgeToEdge` | Default SwiftUI safe-area behaviour | Same | M1 | |

## 2. Auth and device pairing (Android E3)

| Android feature | Android implementation | iOS equivalent | Parity | M | Notes |
|---|---|---|---|---|---|
| Pair screen: server URL (https prefilled), 8-char code (auto-uppercase), device name | `PairScreen`, `Pairer`, `POST /auth/pair` | SwiftUI form, same validation | Same | M1 | Shown instead of the tab shell when signed out |
| Device name prefilled from `Build.MODEL` | `Build.MODEL` | Prefill with the model name from `utsname` mapped to a marketing name, or plain "iPhone" | Adapted | M1 | Since iOS 16 `UIDevice.name` returns a generic name without a special entitlement. The field stays editable |
| QR scan | CameraX + ZXing | VisionKit `DataScannerViewController` (barcode, QR), fallback to `AVCaptureMetadataOutput` when unsupported | Same | M1 | `NSCameraUsageDescription` |
| `quire://pair?server=&code=` deep link | Intent filter, `PairUriParser` | `CFBundleURLTypes` scheme `quire`, `.onOpenURL`, the same pure parser | Same | M1 | The system Camera app can also scan the web QR and open the app directly |
| Token storage, never in logs or backups | Keystore-encrypted DataStore, `allowBackup=false` | Keychain generic password, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, shared access group for extensions | Same | M1 | `ThisDeviceOnly` keeps it out of backups and device migration |
| `GET /me` validation on relaunch | `SessionRepository` | `SessionStore` actor | Same | M1 | |
| 401 → back to Pair with "signed out, pair again" | `SessionEvents`, `AuthInterceptor` | Client middleware publishes `.signedOut`; root view switches to Pair | Same | M1 | |
| Sign out (optional "remove downloads"), Account section (server, login, device) | Settings → Account, `AccountDataCleaner` | Same in Settings; cleaner deletes GRDB rows, cache, downloads (if chosen), Keychain item, pending transfers | Same | M1 | Sign-out order: delete push registration (if any) → `DELETE /auth/token` → local wipe, as on Android |
| Error kinds on Pair: bad/expired code, rate limited, unreachable, not a Quire server | `pair-error` | Same strings, same tag | Same | M1 | |
| Multi-account, biometrics/app lock, OAuth | Out of scope | Out of scope | — | — | |

## 3. Browse (Android E4)

| Android feature | Android implementation | iOS equivalent | Parity | M | Notes |
|---|---|---|---|---|---|
| Offline-first cache of courses, counts, sessions, files, notes | Room (schema v7), repositories | GRDB tables with the same shape, `ValueObservation` streams | Same | M2 | See [architecture.md](architecture.md) §5 |
| Courses grouped by semester (server `semesterKey.sortKey`, fallback to own order), pull to refresh, offline banner, skeleton/empty/error | `CoursesScreen` | `List` with sections, `.refreshable`, banner from `NWPathMonitor` state | Same | M2 | |
| Course screen: Sessions · Files · Notes tabs | `CourseScreen` with tabs | Segmented `Picker` at the top of the course screen | Adapted | M2 | A nested `TabView` is not idiomatic inside a pushed screen |
| Sessions timeline with lecture/recitation filter, deck chips, note indicator | `session-row-*`, `session-deck-*` | Same rows, same tags | Same | M2 | |
| Files: type labels (7 types), multi-select filter chips, sort (course order / title / recently updated), server `order`, info sheet | `FilesTab`, `FilesTabLogic` | Horizontal chip row (`Toggle` with `.button` style) + `Menu` for sort + `.sheet` with detents for info | Same | M2 | Pure filter/sort logic ported 1:1 and tested against the same cases |
| Download-state indicator in the file row | `DownloadStateIndicator` | Trailing SF Symbol with progress ring | Same | M2 | |
| Notes list | `note-list` | Same | Same | M2 | |
| Search across courses and files, offline, recent searches | `SearchRepository`, DataStore recents | `.searchable` on a dedicated search screen; GRDB FTS5 index over cached titles; recents in `UserDefaults` | Same | M2 | FTS5 is a small upgrade over Android's query; results stay the same set |

## 4. Reader, downloads, notes (Android E5)

| Android feature | Android implementation | iOS equivalent | Parity | M | Notes |
|---|---|---|---|---|---|
| PDF viewer: paging, zoom, page indicator, jump to page | `PdfRenderer`, render window, bitmap cache | PDFKit `PDFView` wrapped in `UIViewRepresentable`, page indicator overlay, jump-to-page | Same | M2 | PDFKit tiles and caches itself; the 300-page stress test is kept |
| Resume reading position | `ReadingPositionStore` (Room) | `reading_positions` table (page, zoom) | Same | M2 | |
| Stream-to-cache with progress before the first page | `ViewerStreamer`, `ViewerCache` | Foreground `URLSession` download into a cache dir with progress; ETag sidecar | Same | M2 | |
| Viewer cache revalidation (`If-None-Match`, 304) | quire-android issues 129, 172 | Same with the stored ETag | Same | M2 | |
| Text selection and in-PDF search | Out of scope on Android | PDFKit gives both for free | Adapted | M2 | Recommend leaving selection on and adding no search UI in the MVP (parity), search later |
| Download toggle in the viewer; downloads resumable | WorkManager `DownloadWorker`, `ResumePlanner`, Range + If-Range | Background `URLSessionDownloadTask`; resume data; server strong ETag makes `If-Range` work | Same | M2 | |
| Downloads tab: grouped by course, storage use, remove, retry, remove all | `DownloadsScreen` | Same; storage use from file sizes on disk | Same | M2 | |
| Ongoing download progress notification | `DownloadProgressNotifier` (foreground notification) | In-app progress only; no persistent notifications on iOS | Adapted | M2 | A Live Activity is possible later (deferred, iOS extras) |
| Originals (`hasOriginal && !hasPdf`): "Open with…" | `OpenWithLauncher` | Quick Look (`QLPreviewController`) previews PPTX/DOCX/Keynote in-app, plus the share sheet | Adapted | M2 | Better than Android: no external app needed |
| Share / save a copy | `ACTION_SEND` via FileProvider, MediaStore save | `ShareLink` / `UIActivityViewController`; "Save to Files" is in the share sheet | Same | M2 | |
| Notes reader: read-only Markdown, tables, inline and block LaTeX, Hebrew/Latin mixing, wiki-links, `bodyNormalized`, offline with ETag | Markwon + JLatexMath, segmentation seam (ADR 0002), `note_bodies` table | swift-markdown (Apple, cmark-gfm) parse → own SwiftUI block renderer; SwiftMath for LaTeX; the same segmentation seam; `note_bodies` table | Same | M2 | Spike first (RTL inside paragraphs with inline math). No WebView, same rule as Android |
| Wiki-links resolved via `links[].resolvedId` | `WikiLinks.kt` | Same, as `OpenURLAction` on a custom link scheme | Same | M2 | |

## 5. AI chat (Android E6)

| Android feature | Android implementation | iOS equivalent | Parity | M | Notes |
|---|---|---|---|---|---|
| Global Chats tab (recent threads), per-course threads, document badge | `ThreadListScreen` | `List`, same tags | Same | M3 | |
| New thread; ask about this document (server get-or-create `POST …/files/{id}/thread`) | `AskAboutDocumentViewModel` | Same; viewer toolbar action | Same | M3 | |
| Streaming answer over NDJSON, bubble appears on first `delta` and grows | `NdjsonChatParser`, OkHttp streaming → `Flow<ChatEvent>` | `URLSession.bytes(for:)` → `.lines` → JSON decode per line → `AsyncThrowingStream<ChatEvent>` | Same | M3 | `AsyncBytes.lines` already handles chunks split mid-line and mid-UTF-8 |
| Stop (keeps the partial) | Cancel the call | Cancel the `Task` | Same | M3 | |
| Markdown + math in answers | Shared Markwon renderer (`core/markdown`) | Shared SwiftUI renderer from the notes reader | Same | M3 | Re-render settled blocks only while streaming, for performance |
| Inline `[n]` citation chips, Sources row, open the source at the page | Markwon spans, `CitationParser` | `AttributedString` runs with a `quire-citation://n` link + `OpenURLAction`; Sources list below | Same | M3 | Chips are text runs, not views. The XCUITest locates them as links by identifier, the analog of `CitationChipEspresso` |
| Error kinds, Retry only when `retryable`, persisted failed messages, offline banner | `chat-error`, `message-error-{i}` | Same | Same | M3 | |
| `Idempotency-Key` per question, reused by a live Retry; `{"retry": true}` from history; 429 busy back-off | A3 (quire-android issue 191, PR 208) | Same | Same | M3 | |
| Swipe to delete a thread with undo | quire-android issue 117 | `.swipeActions` + undo toast | Same | M3 | |
| Reachability back-off instead of polling | A10 (quire-android issue 198) | `NWPathMonitor` + exponential back-off | Same | M3 | |

## 6. Background sync, pinning, uploads (Android E7)

| Android feature | Android implementation | iOS equivalent | Parity | M | Notes |
|---|---|---|---|---|---|
| Periodic metadata sync: on/off, interval (Off…, default 6 h), Wi-Fi only, last success, Sync now | WorkManager periodic `SyncWorker` | `BGAppRefreshTask` + sync on foreground; "Sync now"; Wi-Fi only via `allowsExpensiveNetworkAccess = false` | Adapted | M4 | iOS decides when refresh runs; an interval cannot be promised. The interval control becomes on/off plus an "earliest begin" hint. Honours Low Data Mode |
| Change-feed sync (A7, quire-android#195) | In flight | `GET /changes` cursor sync from day one (contract 1.11.0) | Same | M4 | Cheaper refreshes matter more on iOS, where background time is short |
| Offline pinning: auto-download new/changed files for pinned courses, storage cap, cap warning, keep the old copy until the replacement fits, drop pins of deleted courses | `OfflinePinner`, `AutoDownloadPolicy`, `PinnedCourseDiff` | Same policy code; downloads as discretionary background tasks; `BGProcessingTask` (network + power) for large catch-ups | Same | M4 | |
| Pinned-download summary notification; permission asked on first pin | `PinnedDownloadNotifier`, quire-android issue 144 | Local notification via `UNUserNotificationCenter`; permission asked on first pin | Same | M4 | |
| Upload PDF/Markdown from Files and Notes tabs; limits from `/me`; `autoKind` on API ≥ 1.10 | `UploadWorker`, `UploadStager`, `ProgressRequestBody` | `.fileImporter` → copy into the App Group → background `uploadTask(fromFile:)` with `Idempotency-Key` → poll `GET /uploads/{id}` | Same | M4 | The raw-body upload (no multipart) is exactly what background upload tasks need |
| Share to Quire (PDF, Markdown; single and multiple files) → course picker | `ShareSheet`, `SEND`/`SEND_MULTIPLE` intent filters | Share Extension (`NSExtensionActivationRule`: PDF and Markdown, up to N files) with a SwiftUI course picker over the shared GRDB cache; it starts the background upload itself through a shared-container session | Same | M4 | Extension memory limit: copy by file URL, never load a 100 MB PDF into memory. Not signed in → "Open Quire to pair first" |
| Uploads screen (from the Downloads top bar), progress and result notifications, upload notification permission asked once | `UploadsScreen`, `UploadProgressNotifier`, `UploadResultNotifier` | Uploads screen; in-app progress; local result notification on completion (also delivered from background session events) | Adapted | M4 | No ongoing progress notification (see downloads) |
| Foreground service for long uploads (deferred on Android) | — | `BGContinuedProcessingTask` on iOS 26+ gives a system progress UI for user-started work | Deferred | — | Optional, behind an availability check |

## 7. Push notifications (Android E8)

Android uses FCM data messages (ADR 0003). The existing iOS README puts push **out of scope**. The owner decides
(open decision D2). If yes, M5 builds it this way (epic iE8):

| Android feature | Android implementation | iOS equivalent | Parity | M | Notes |
|---|---|---|---|---|---|
| Registration: `PUT /push/registration` with `fcmToken`, `platform: "android"`, categories; on pairing, app start, token change, category change | `PushRegistrar` | APNs device token → **new** `PUT /push/apns-registration` (see [backend-changes.md](backend-changes.md)) | Adapted | M5 | `platform` is a closed enum frozen at `android`, so iOS cannot reuse the endpoint |
| Data-only payloads with ids only; the app builds the notification and fetches titles | `PushMessageHandler`, `PushNotificationFactory` | Alert push with generic localised text (`loc-key`) and `mutable-content: 1`; a Notification Service Extension reads the ids, looks names up in the shared GRDB cache (then the API, 5 s budget) and rewrites title and body | Adapted | M5 | Keeps "no titles or content cross the push provider". Silent (data-only) pushes are throttled on iOS and never show a notification by themselves |
| Event types `files.added`, `homework.due`, `note.synthesized`, `push.test`; unknown `type`/`v` dropped | Same | Same types. A Notification Service Extension cannot suppress an alert push, so an unknown type would still show its generic text. The APNs registration therefore lists the `types` the app understands, and the server sends only those (see backend) | Adapted | M5 | |
| Channels with importance (files default, deadlines high, notes default, system low) | Notification channels | Categories in-app (server-filtered) + `interruption-level`: `time-sensitive` for `homework.due` (entitlement), `active` otherwise, `passive` for test | Adapted | M5 | iOS has no per-channel system settings; per-category toggles live in-app |
| Tags replace duplicates (`files:{courseId}`, `homework:{id}`, `note:{id}`, `test`) | Notification tag | `apns-collapse-id` with the same values; `thread-id` per course for grouping | Same | M5 | |
| Tap opens target with a real back stack (Courses → course → target); stale target → course + "no longer available" | `PushTargetResolver`, deep links | `UNUserNotificationCenterDelegate` → router builds the tab's path; same 404 fallbacks | Same | M5 | |
| Permission card, preferences, test notification with outcome text | `NotificationPermissionCard`, `NotificationsSection` | Same card and Settings section; `POST /push/test` | Same | M5 | Permission asked in context, never at launch |
| Dropped messages → one-time sync | `onDeletedMessages` | No iOS equivalent; refresh on foreground covers it | N/A | — | |

## 8. Release, distribution, updates (Android E9 and A0)

| Android feature | Android implementation | iOS equivalent | Parity | M | Notes |
|---|---|---|---|---|---|
| Signed APK on GitHub Releases, installed via Obtainium | `release.yml`, keystore secrets | Archive signed with an Apple Distribution certificate, uploaded to TestFlight with an App Store Connect API key | Replaced | M0/M4 | See [testing-and-release.md](testing-and-release.md) |
| `check-release.sh` (one APK, stable id and cert, versionCode increases) | Script + unit tests | `check-release` step: `CFBundleShortVersionString` = tag, `CFBundleVersion` strictly increasing (App Store Connect enforces it too) | Adapted | M4 | |
| In-app "new version" prompt opening Obtainium (A0) | GitHub Releases API | None. TestFlight notifies testers and can auto-update | Replaced | — | |
| R8 minification + minified smoke test | `minified` build type | Release configuration (whole-module optimisation, dead stripping); XCUITest smoke on a Release build | Adapted | M4 | |
| Secret guard (no keystore, `google-services.json` tracked) | `detect` job, `verifyNoTrackedSecrets` | Same guard for `*.p12`, `*.mobileprovision`, `*.cer`, `AuthKey_*.p8` (already in `.gitignore`) | Same | M0 | |
| Version from `version.properties` | `VERSION_NAME`, `VERSION_CODE` | `Config/Version.xcconfig`: `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION` | Same | M0 | |

## 9. Cross-cutting

| Area | Android | iOS | Parity | M | Notes |
|---|---|---|---|---|---|
| Hebrew/RTL | `supportsRtl`, UI strings English only, Hebrew content (course names, notes, answers) | English UI in a String Catalog (localisable later); natural text alignment; per-paragraph base direction for Markdown; RTL pseudolanguage in snapshot and UI tests | Same | M1+ | |
| Accessibility | TalkBack semantics, test tags | VoiceOver labels and traits, Dynamic Type up to AX5, Reduce Motion, Increase Contrast, Bold Text; math announced by its LaTeX source | Same | M1+ | |
| Contract drift check | `contract-drift.yml`, `sync-contract.sh`, strict decode test | Same workflow and script, plus the vendored OpenAPI file verified against `INDEX.json.generatedFrom` | Same | M0 | |
| Release gate: no ignored journey left | `@Ignore("QMOB` grep on PRs into `main` | `XCTSkip("QMOB-iE` grep on PRs into `main` | Same | M0 | Keep that literal out of doc comments, or the gate fails |
| Strict, path-routed mock server; unmatched request → 500 and test failure | `MockWebServerRule` | FlyingFox server in the UI-test process, same routing and strict mode | Same | M0 | Background `URLSession`s ignore `URLProtocol` stubs, so a real loopback server is needed |
| Crash reporting | None (out of scope) | TestFlight crash reports + MetricKit, no third-party SDK | Adapted | M4 | Comes free with TestFlight |
| Widgets, Wear, tablets | Out of scope | Widgets, Spotlight, App Intents, iPad: deferred to an optional "iOS extras" epic | Deferred | — | Not parity work |
| Research projects, note editing, annotations, mind-map, homework/test modules, session recording companion | Out of scope | Out of scope | — | — | Not in the mobile API |
