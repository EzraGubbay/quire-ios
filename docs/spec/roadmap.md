# Roadmap: milestones, epics, stories

Planning rules from [AGENTS.md](../../AGENTS.md) still hold: epic → story (1 story = 1 PR = 1 implementer) → tasks;
one milestone = one sprint = one release; each epic starts with its `S0` journey story. **Sizes are XS, S, M**:
the iOS story template forbids L, so anything larger is already split here. Rough guide: XS < half a day, S about a
day, M two to three days of agent work including tests.

Stories are **proposals**. Nothing in this PR creates or edits issues. At kickoff each story becomes a sub-issue of
its epic using `.github/ISSUE_TEMPLATE/user-story.yml` (goal, criteria, verification, where to work, out of scope,
size). Every story's tests are written first; the "Mirrors" column points at the Android issue whose spec, edge
cases and review follow-ups the implementer should read.

## Milestones at a glance

| Milestone | Release | Epics | Outcome | Gate to start |
|---|---|---|---|---|
| **M0** Kickoff | none | human setup, B1 | Accounts, device, names, rulesets decided and in place | Owner answers D1, D3, D4, D5 |
| **M1** Scaffold, Shell & Sign-in | v0.1.0 (TestFlight) | iE0 #1, iE2 #2, iE3 #3, iE9-S1..S3 #8 | App builds in CI, pairs with a real server, reaches the phone through TestFlight | M0 done |
| **M2** Browse & Read | v0.2.0 | iE4 #4, iE5 #5 | Browse offline, read PDFs and notes, downloads | v0.1.0 shipped |
| **M3** AI Chat | v0.3.0 = **MVP** | iE6 #6 | Streaming chat with citations, ask about a document | v0.2.0 shipped |
| **M4** Sync, Upload & Release | v1.0.0 = **parity minus push** | iE7 #7, iE9-S4..S5 #8 | Background sync, pinning, uploads, Share Extension, release hardening | v0.3.0; EzraGubbay/quire#281 merged (else snapshot fallback) |
| **M5** Push | v1.1.0 = **full parity** | iE8 (new) + quire B3 | Notifications for new files, deadlines, synthesized notes | D2 = yes; server B3 deployed |
| **M6** iOS extras (optional) | v1.2.0+ | iE10 (new) | Widgets, Spotlight, App Intents, iPad | Owner opts in |

### MVP definition ("reader-first", v0.3.0)

1. Pair once (QR, `quire://pair` or code) and stay signed in; revoke or 401 returns to Pair.
2. Browse courses, sessions, files (7 type labels, filter, sort, search) and notes, fully offline after one sync; open
   any PDF with resume position, Quick Look originals, download for offline, read notes with math and Hebrew.
3. Ask the course AI, about a course or the open document, with a streaming answer, inline citations that open the
   page, and honest error/retry.

Not in the MVP: background sync, pinning, uploads, Share Extension, push. The app still refreshes on launch and pull.

### Path to full parity

v1.0.0 adds everything Android E7 and E9 have (sync, pinning, uploads, share, signed release), then v1.1.0 adds push
(Android E8). Each step is a TestFlight release the owner accepts on the device.

## Mapping onto existing issues

| Epic | Issue | Status after owner review | Milestone |
|---|---|---|---|
| iE0 Repo scaffold + CI/CD | #1 | Fill with stories below; drop `needs-spec` | M1 |
| iE2 App shell + design system | #2 | Same | M1 |
| iE3 Auth: device pairing | #3 | Same; add spike iE3-SP | M1 |
| iE4 Course & file browser | #4 | Same | M2 |
| iE5 Document viewer + downloads | #5 | Same; add spike iE5-SP | M2 |
| iE6 AI chat (streaming) | #6 | Same | M3 |
| iE7 Background upload / sync | #7 | Same; now includes the change feed | M4 |
| iE9 Release: signing + distribution | #8 | Split across M1 (S1–S3) and M4 (S4–S5) | M1, M4 |
| **iE8 Push notifications (APNs)** | new (proposed) | Create only if D2 = yes; mirrors Android E8 (quire-android#9) | M5 |
| **iE10 iOS extras** | new (proposed) | Create as a parked epic, label `needs-spec` | M6 |

Proposed milestone changes: rename "iOS Sprint 4 — Sync & Release (v1.0.0)" to keep iE7 and iE9-S4..S5, add
"iOS Sprint 5 — Push (v1.1.0)" if D2 = yes, and move iE9-S1..S3 into Sprint 1.

---

## M0 — Kickoff (human)

| Id | Story | Size | Owner | Acceptance criteria |
|---|---|---|---|---|
| M0-H1 | Apple Developer Program membership, test iPhone available, Xcode on the owner's Mac | XS | human | Team id exists; one iPhone on iOS 18+ is registered; App Store Connect access works |
| M0-H2 | Identifiers: bundle id, App Group, Keychain access group, URL scheme confirmed (D4) | XS | human | Recorded in `docs/spec/open-decisions.md` (resolved) and AGENTS.md |
| M0-H3 | `dev-rc` branch + rulesets mirroring Android's `dev-rc-hard-rules` and `main-hard-rules` | XS | human | Rulesets active; required checks named as in [testing-and-release.md](testing-and-release.md) §4 |
| M0-B1 | quire: contract docs name iOS as a consumer (backend B1) | XS | agent (quire repo) | `CONTRACT.md` §2, §4, §9, §10 updated; no contract version change |

## M1 — Scaffold, Shell & Sign-in (v0.1.0)

### iE0 — Repo scaffold + CI/CD (#1) · mirrors Android E0 (quire-android issues 11–15)

| Id | Story | Size | Deps |
|---|---|---|---|
| iE0-S0 | CI spec first: `docs/CI-SPEC.md` | XS | M0-H3 |
| iE0-S1 | Xcode project + `QuireKit` package scaffold | S | M0-H2 |
| iE0-S2 | SwiftLint + swift-format | S | S1 |
| iE0-S3 | Test harness: Swift Testing, XCUITest, FlyingFox strict fixture server, smoke journey | M | S1 |
| iE0-S4 | Contract vendoring + `contract-drift` workflow | S | S1 |
| iE0-S5 | `ci.yml`: detect + secret guard, build, lint, unit-tests, e2e, release gate | S (human-only: workflow) | S2, S3 |

- **iE0-S0.** Goal: the CI contract exists before CI. AC: `docs/CI-SPEC.md` lists jobs, triggers, commands,
  required contexts, release gate and accepted gaps (from [testing-and-release.md](testing-and-release.md) §4);
  AGENTS.md "Commands" points to it.
- **iE0-S1.** Goal: an empty app that builds. AC: `Quire.xcodeproj` with app target (iOS 18, Swift 6, strict
  concurrency complete, warnings as errors), `Packages/QuireKit` with the empty targets of
  [architecture.md](architecture.md) §2; root view has identifier `app-root`; `Config/Version.xcconfig` holds
  `MARKETING_VERSION 0.1.0` and build number; `xcodebuild build` passes on the pinned simulator.
- **iE0-S2.** Goal: one style, enforced. AC: `.swiftlint.yml` (strict, no baseline) and `.swift-format`
  committed; both pass on the scaffold; a deliberate violation fails `swiftlint --strict`.
- **iE0-S3.** Goal: hermetic UI tests. AC: FlyingFox server routes by method + path, serves fixtures from
  `QuireUITests/Fixtures/`, supports Range/ETag/NDJSON pacing; unmatched request → 500 and test failure listing
  it; app reads `QUIRE_TEST_BASE_URL`; `SmokeJourneyTests` finds `app-root`; the server's own tests pass.
- **iE0-S4.** Goal: the vendored contract can never silently drift. AC: `scripts/sync-contract.sh` (port of
  Android's, plus OpenAPI hash check against `generatedFrom`) with a self-test; vendored files + `CONTRACT_SHA` +
  `CONTRACT_SOURCE` for contract 1.10.0; `contract-drift.yml` drafted in the PR description for the human to commit.
- **iE0-S5.** Goal: the hard rules are enforced. AC: jobs and triggers exactly as in the CI spec; secret guard fails
  on a tracked `.p12`; the `XCTSkip("QMOB` gate fails a PR into `main`; first green run on `dev-rc`.

### iE2 — App shell + design system (#2) · mirrors Android E2 (quire-android issues 16–22)

| Id | Story | Size | Deps |
|---|---|---|---|
| iE2-S0 | Shell journey first (`ShellJourneyTests` skipped + `docs/e2e/iE2-shell.md`) | XS | iE0-S3 |
| iE2-S1 | Design tokens + theme (colours, Literata, spacing, shapes) + contrast tests | S | iE0-S1 |
| iE2-S2 | Tabs + navigation scaffold: `TabView`, per-tab `NavigationStack`, `Router`, `Route` enum, Settings push | S | S0, S1 |
| iE2-S3 | Component kit: course card, file row + type chip, section header, state views | M | S1 |
| iE2-S4 | Snapshot tests: light, dark, RTL, AX3 for every component | S | S3 |
| iE2-S5 | Settings: appearance (system/light/dark, persisted), about, version, licenses | S | S2 |
| iE2-S6 | App icon (default, dark, tinted) + launch screen from the web mark | XS | S1 |

Key criteria: Courses is the start tab; switching tabs keeps each stack and scroll position; Settings opens from the
toolbar and back returns; theme applies immediately and survives relaunch; every Android E2 tag that has an iOS
meaning exists as an identifier; dropped cases are listed with the reason in `iE2-shell.md`.

### iE3 — Auth: device pairing (#3) · mirrors Android E3 (quire-android issues 23–28)

| Id | Story | Size | Deps |
|---|---|---|---|
| iE3-S0 | Auth journey first | XS | iE0-S3 |
| iE3-SP | Spike: swift-openapi-generator on the real spec → iOS ADR 0002 | S | iE0-S4 |
| iE3-S1 | API core: generated client, middlewares, error envelope → `APIError`, strict contract decode tests | M | SP |
| iE3-S2 | Keychain session store (shared access group, `AfterFirstUnlockThisDeviceOnly`) + `SessionStore` | S | S1 |
| iE3-S3 | Pair screen: server URL, code, device name, inline errors | S | S0, S1, S2, iE2-S2 |
| iE3-S4 | QR scan (VisionKit, AVFoundation fallback) + `quire://pair` URL scheme | S | S3 |
| iE3-S5 | Session lifecycle: `GET /me` on launch, 401 → Pair with message, sign-out (remove downloads option), Account section | S | S3, iE2-S5 |

- **iE3-SP.** Goal: settle generated vs hand-written. AC: generator runs on the vendored spec; generated code
  compiles under Swift 6 strict; every JSON fixture decodes; list of operations needing hand-written code; ADR
  recommends one path (open decision D5).
- **iE3-S1.** AC: every vendored fixture decodes; strict mode flags unmodelled keys; unknown error code →
  `.unknown`; `retryable` passed through; token never appears in logs (test with a log sink).
- **iE3-S2.** AC: round trip in a host-app test with the access group; item is `ThisDeviceOnly`; sign-out deletes
  it; state survives relaunch.
- **iE3-S4.** AC: same accept/reject table as Android's `PairUriParser` tests; a `quire://pair` link prefills both
  fields; camera permission string present; unsupported scanner falls back.
- **iE3-S5.** AC: all `AuthJourneyTests` un-skipped and green; sign-out order: (push delete if any) →
  `DELETE /auth/token` → local wipe; a failed revoke still signs out locally.

### iE9 part 1 — Signing and TestFlight lane (#8) · mirrors Android E9 (quire-android issues 56–58)

Pulled into M1 because iOS has no sideloading: TestFlight is the only way builds reach the phone.

| Id | Story | Size | Deps |
|---|---|---|---|
| iE9-S1 | Signing + provisioning: app ids, App Group, Keychain group, ASC API key secrets | XS (human-only) | M0-H1, M0-H2 |
| iE9-S2 | Release configuration: build settings, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption`, tag/version check script | S | iE0-S1 |
| iE9-S3 | `release.yml`: tag → tests → archive → upload to TestFlight → GitHub Release with dSYMs | S (human-only: workflow) | S1, S2 |

AC for the milestone: tag `v0.1.0` produces a TestFlight build that installs on the test iPhone, pairs with the
production server by QR, and stays signed in after relaunch.

## M2 — Browse & Read (v0.2.0)

### iE4 — Course & file browser (#4) · mirrors Android E4 (quire-android issues 29–34, 193)

| Id | Story | Size | Deps |
|---|---|---|---|
| iE4-S0 | Browse journey first | S | iE0-S3 |
| iE4-S1 | GRDB store: schema v1 (mirrors Room v7), migrator + migration test harness, repositories for courses, counts, sessions, files, notes; per-account scoping | M | iE3-S1 |
| iE4-S2 | Courses screen: semester sections (`semesterKey.sortKey`, fallback), pull to refresh, offline banner, skeleton/empty/error | S | S0, S1, iE2-S3, iE3-S5 |
| iE4-S3 | Course screen: Sessions · Files · Notes (segmented), sessions filter, deck chips, note indicator | S | S2 |
| iE4-S4 | Files: type chips, multi-select filter, sort (server `order` / title / updated), info sheet | S | S3 |
| iE4-S5 | Search: FTS5 index over cached titles, results by section, recent searches | S | S4 |

Key criteria: relaunch in airplane mode shows the cached tree with the offline banner; filter/sort logic passes the
same cases as Android's `FilesTabLogic` tests; every `CoursesJourneyTests` case green.

### iE5 — Document viewer + downloads (#5) · mirrors Android E5 (quire-android issues 35–42, 105, 129, 172)

| Id | Story | Size | Deps |
|---|---|---|---|
| iE5-S0 | Reader journey first | S | iE0-S3 |
| iE5-SP | Spike: Markdown + LaTeX (swift-markdown + SwiftMath, segmentation, RTL with inline math) → iOS ADR 0001 | S | — |
| iE5-S1 | Download engine: background `URLSession`, resume data, `If-Range`, ETag sidecar, GRDB state, relaunch handling | M | iE4-S1 |
| iE5-S2 | PDF viewer: PDFKit, page indicator, jump to page, resume position (page + zoom), 300-page stress test | M | S0, iE2-S3 |
| iE5-S3 | Open-file flow: stream-to-cache with progress, `If-None-Match` revalidation, download toggle, Quick Look for originals | S | S1, S2, iE4-S4 |
| iE5-S4 | Downloads tab: grouped by course, storage use, remove, retry, remove all | S | S3 |
| iE5-S5 | Share / save a copy (share sheet incl. Save to Files) | XS | S4 |
| iE5-S6 | Notes reader: rendered Markdown + math, `bodyNormalized`, wiki-links via `links`, offline with ETag 304 | M | SP, iE4-S3 |

Key criteria: a downloaded deck opens with the fixture server stopped; an interrupted download resumes with a 206;
a changed server file replaces a stale cache after a 200 and keeps it on 304; the 300-page PDF scrolls without
memory warnings; `note-math` is its own element with the LaTeX source as its label; a Hebrew paragraph with inline
math is right-to-left in the RTL snapshot.

## M3 — AI Chat (v0.3.0, MVP)

### iE6 — AI chat (#6) · mirrors Android E6 (quire-android issues 43–49, 117, 123, 190–192, 198)

| Id | Story | Size | Deps |
|---|---|---|---|
| iE6-S0 | Chat journey first | S | iE0-S3 |
| iE6-S1 | Chat data layer: threads/messages API, NDJSON → `AsyncThrowingStream<ChatEvent>`, `Idempotency-Key`, `Idempotent-Replayed` | M | iE3-S1 |
| iE6-S2 | Thread lists: Chats tab (recent), per-course threads, document badge, swipe delete + undo | S | S0, S1, iE4-S3 |
| iE6-S3 | Conversation: streaming bubble from the first `delta`, Stop keeps the partial, Markdown/math, auto-scroll | M | S2, iE5-S6 |
| iE6-S4 | Citations: inline `[n]` link runs + Sources row → viewer at the cited page | S | S3, iE5-S3 |
| iE6-S5 | Failures: error kinds, Retry only when `retryable`, persisted failed messages, `{"retry": true}`, 429 busy back-off, offline banner with `NWPathMonitor` back-off | S | S3 |
| iE6-S6 | Ask about this document from the viewer (`POST …/files/{id}/thread`) | S | S4, S5 |

Key criteria: parser tests cover lines split across chunks and split UTF-8, unknown event types, the four NDJSON
fixtures and the replay fixture; Stop is visible only while streaming; a live Retry reuses the key; every
`ChatJourneyTests` case green. **Milestone AC (MVP):** on the phone, ask about a course and about an open document;
the answer streams; a citation opens the page.

## M4 — Sync, Upload & Release (v1.0.0)

### iE7 — Background sync and upload (#7) · mirrors Android E7 (quire-android issues 50–55, 144, 168, 177, 195)

| Id | Story | Size | Deps |
|---|---|---|---|
| iE7-S0 | Sync + upload journeys first | S | iE0-S3 |
| iE7-S1 | Background sync: `BGAppRefreshTask` + foreground + Sync now; settings (on/off, Wi-Fi only, last success); snapshot refresh | S | S0, iE4-S1, iE3-S5 |
| iE7-S2 | Change-feed runner (contract ≥ 1.11.0): cursor, paging, per-entity apply, reset reconcile, fallback by `apiVersion` | M | S1, EzraGubbay/quire#281 |
| iE7-S3 | Offline pinning: pin/unpin, auto-download (discretionary), storage cap + warning, keep old copy until the replacement fits, drop pins of deleted courses, summary notification, permission on first pin | M | S2, iE5-S4 |
| iE7-S4 | Upload engine: `.fileImporter` on Files and Notes, staging in the App Group, background upload from file with `Idempotency-Key`, poll `GET /uploads/{id}`, limits from `/me`, `autoKind` on ≥ 1.10 | M | S1 |
| iE7-S5 | Share Extension: activation rule (PDF, Markdown, ≤ 10 files), course picker from the shared DB, shared-container upload session, "pair first" state | M | S4 |
| iE7-S6 | Uploads screen (from Downloads), progress, result notification, permission asked once | S | S4 |

Key criteria: `_simulateLaunchForTaskWithIdentifier` drives a sync that surfaces a new fixture file; a pinned course
downloads it; a `reset: true` page triggers a full reconcile; a 100 MB fixture upload never loads into memory in the
extension; the same `Idempotency-Key` is sent on retry; every `SyncJourneyTests` and `UploadJourneyTests` case green.

### iE9 part 2 — Release hardening (#8)

| Id | Story | Size | Deps |
|---|---|---|---|
| iE9-S4 | Release checks: build number strictly increasing, version = tag, Release-configuration `SmokeJourneyTests`, device checklist in `docs/RELEASING.md` | S | iE9-S3 |
| iE9-S5 | v1.0.0 acceptance on the device + `CHANGELOG.md` | XS (human-only) | S4, iE7 |

**Milestone AC (parity minus push):** the parity checklist ([open-decisions.md](open-decisions.md) §3) is ticked
for every row up to Android E7 and E9; v1.0.0 is on TestFlight; device checklist passed.

## M5 — Push (v1.1.0), only if D2 = yes

### iE8 — Push notifications over APNs (new epic) · mirrors Android E8 (quire-android issues 61–65, 155), ADR 0003

| Id | Story | Size | Repo | Deps |
|---|---|---|---|---|
| iE8-SP | iOS ADR 0003: APNs direct, NSE, payload mapping, localisation keys (from [architecture.md](architecture.md) §10) | XS | ios | D2 |
| iE8-B1 | Server: APNs registration endpoints + contract minor bump + fixtures (backend B3.1) | M | quire | SP |
| iE8-B2 | Server: APNs transport, dispatcher outcomes, payload builder, `types` filter (B3.2) | M | quire | B1 |
| iE8-B3 | APNs key, entitlements (Push, Time Sensitive), Actions secrets, deploy wiring (B3.3) | XS (human-only) | both | M0-H1 |
| iE8-S0 | Push journey first (`PushJourneyTests` with `xcrun simctl push` payloads from the `push.apns.*` fixtures) | S | ios | B1 |
| iE8-S1 | Registration: permission card in context, `registerForRemoteNotifications`, `PUT /push/apns-registration` on pair/launch/token/category change, delete before sign-out | S | ios | S0, B1 |
| iE8-S2 | Notification Service Extension: parse ids, names from the shared DB then API (5 s), rewrite title/body, generic fallback | M | ios | S1 |
| iE8-S3 | Tap routing: real back stack per target, stale target → course + `push-target-missing` | S | ios | S1 |
| iE8-S4 | Preferences + test notification (`POST /push/test` outcomes), "off in iOS Settings" row | S | ios | S1 |

**Milestone AC (full parity):** a real push for each type arrives on the test iPhone with the right title and opens
the right screen; disabling a category stops it server-side; every `PushJourneyTests` case green.

## M6 — iOS extras (optional, parked)

### iE10 — iOS extras (new epic, `needs-spec`)

| Id | Story | Size |
|---|---|---|
| iE10-S1 | Widget: recent files / pinned courses (WidgetKit, reads the shared DB) | S |
| iE10-S2 | Spotlight: index course and file titles, open the viewer from a result | S |
| iE10-S3 | App Intents: "Open course", "Ask Quire about…" for Shortcuts and Siri | S |
| iE10-S4 | In-PDF search UI (PDFKit `findString`) | S |
| iE10-S5 | Live Activity / `BGContinuedProcessingTask` for long downloads and uploads | S |
| iE10-S6 | iPad layout with `NavigationSplitView` | M |

## Totals

| Scope | Stories | XS / S / M |
|---|---|---|
| M0 kickoff | 4 | 4 / 0 / 0 |
| M1 (iE0, iE2, iE3, iE9 part 1) | 23 | 5 / 15 / 3 |
| M2 (iE4, iE5) | 14 | 1 / 9 / 4 |
| M3 (iE6) | 7 | 0 / 5 / 2 |
| M4 (iE7, iE9 part 2) | 9 | 1 / 4 / 4 |
| M5 (iE8 incl. 2 server stories) | 9 | 2 / 4 / 3 |
| M6 extras | 6 | 0 / 5 / 1 |

The MVP is 44 stories (M1 to M3); full parity is 62 (M1 to M5, including two server stories); extras add 6.
Android needed 68 for the same ground including its 10 API stories, so iOS is roughly the same size minus the API,
but each story is cheaper because the spec, journeys, fixtures and edge cases already exist.
