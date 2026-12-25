# Open decisions, risks, and the cost of two platforms

## 1. Decisions for the owner

Each has a recommendation. Rows marked **Resolved** (2026-12-25) are settled; the others stand as written.

| # | Decision | Options | Recommendation | Why | Needed by |
|---|---|---|---|---|---|
| **D1** | Test device and Apple account | (a) Join the Apple Developer Program (yearly fee) and use an iPhone on iOS 18+; (b) free personal team (apps expire after 7 days, no TestFlight, no push); (c) simulator only | **(a)** | The owner's daily phone is Android. Without a paid account there is no TestFlight, no push, no background-transfer testing on real hardware, and the app expires weekly. A second-hand iPhone XS/XR or newer is enough | M0 |
| **D2** | Push notifications on iOS | (a) Keep out of scope (current README/AGENTS); (b) in scope as M5 via direct APNs; (c) in scope via Firebase on iOS | **Resolved: (b)**, in scope as M5 (v1.1.0) via direct APNs | Android shipped push and the request is parity. Direct APNs keeps third-party SDKs out of the app and needs no new server dependency. Doing it last keeps the MVP small. If (a), iOS sync relies on background refresh and foreground refresh only | M4 end |
| **D3** | Distribution | (a) TestFlight internal testing; (b) App Store (public or unlisted); (c) ad hoc | **(a)** | No Beta App Review, minutes from tag to phone, auto-updates, free crash reports. The 90-day build expiry is covered by one release per sprint. The App Store needs a public demo server for review and adds review risk ([testing-and-release.md](testing-and-release.md) §8) | M0 |
| **D4** | Identifiers | Bundle id, App Group id, Keychain access group, URL scheme | **Resolved:** bundle id `com.ezragubbay.quire`, App Group `group.com.ezragubbay.quire`, Keychain group `$(AppIdentifierPrefix)com.ezragubbay.quire`, scheme `quire` | These cannot change after the first TestFlight build without losing installs' data and Keychain items | M0 |
| **D5** | API client | (a) swift-openapi-generator, output committed; (b) generator as a build plugin; (c) hand-written `Codable` DTOs like Android | **Resolved: (a)**, spike iE3-SP first; hand-written DTOs as fallback | Types come straight from the contract, so a contract change shows up as a compile error and a reviewable diff. Byte, NDJSON and background transfer paths stay hand-written either way. Fall back to (c) per operation if the spike finds gaps | M1 (spike) |
| D6 | Persistence | GRDB vs SwiftData | **Resolved: GRDB** | Explicit tested migrations, App Group sharing with two extensions, `Sendable` under Swift 6, FTS5 ([architecture.md](architecture.md) §5) | M2 |
| D7 | Minimum iOS | 17, 18, 26 | **Resolved: 18** | Same devices as 17, better APIs; 26 drops 2018 iPhones ([architecture.md](architecture.md) §1) | M1 |
| D8 | Release tooling | fastlane vs `xcodebuild` + App Store Connect API | **Resolved: xcodebuild + API key** | No Ruby on the runner; few steps; fastlane as fallback | M1 |
| D9 | Signing in CI | Manual certificate + profiles vs cloud-managed signing with the API key | **Resolved: cloud-managed with the API key** | One secret set, no certificate renewals to remember | M1 |
| D10 | Background sync interval setting | Keep Android's interval picker vs on/off | **On/off + "Sync now"** | iOS decides when refresh runs; an interval picker would promise what iOS does not deliver | M4 |
| D11 | Share Extension options | Pick course only (Android MVP) vs course + type + session | **Course only** | Matches what Android shipped (quire-android issue 54 deferred type/session); uploads land in the course root anyway | M4 |
| D12 | Text selection and search in the PDF viewer | Off (Android parity) vs on | **Selection on, search UI in extras (iE10-S4)** | PDFKit gives selection free and it helps copying formulas into chat; search is extra UI work | M2 |
| D13 | Hebrew UI | English only (Android parity) vs Hebrew translation | **Resolved: English, String Catalog from day one** | Parity, and translation stays cheap later | M1 |
| D14 | Timing | Start now vs after Android's in-flight A7 (change feed) lands | **Start M0 now** | M1 to M3 need nothing from A7; M4 is months away | now |

### Pending with the owner

- **May skipped journey tests (`XCTSkip("QMOB…")`) land on `main`?** The journey-first stories commit them, and with
  no `dev-rc` yet they would land on `main`. [CI-SPEC.md](../CI-SPEC.md) says not without the owner's agreement.
  `release.yml` already refuses any tag that contains one.

## 2. Risks

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| No iPhone in daily use: device-only behaviour (background scheduling, camera, share from other apps, push) is under-tested | High | High | D1; a device checklist per release; simulate BG tasks and pushes in CI (`_simulateLaunchForTaskWithIdentifier`, `simctl push`) |
| Inline LaTeX inside right-to-left Hebrew paragraphs renders badly in SwiftUI `Text` (baseline, direction) | Medium | Medium | Spike iE5-SP before the notes reader; fallback: render inline math as separate runs in a flow layout |
| swift-openapi-generator cannot express part of the 3.1 spec (nullable unions, NDJSON content type) | Medium | Low | Spike iE3-SP; hand-written DTOs per operation; contract tests unchanged |
| Background refresh rarely runs (user turns it off, Low Power Mode) so "always fresh" is weaker than Android | High | Low | Refresh on foreground; change feed makes each refresh cheap; push (D2) adds a nudge |
| Background `URLSession` edge cases: relaunch after termination, resume data invalidated by an ETag change, App Group container paths | Medium | Medium | Host-app tests for relaunch wiring; resume only with an unchanged strong ETag (server guarantees `If-Range` semantics); one owner module (`QuireTransfers`) |
| Share Extension memory limit with 100 MB PDFs | Medium | Medium | Copy by file URL, never `Data`; test with a 100 MB fixture |
| TestFlight build expiry (90 days) leaves the app unusable if releases pause | Low | Medium | One release per sprint; a calendar reminder at 75 days |
| Contract rule "no new enum values" blocks iOS-specific needs | Medium | Low | New endpoints instead (APNs registration); B1 makes both apps count in the §4 exception rule |
| The agent workflow (`claude.yml`) runs on Linux runners, which cannot build an iOS app | High | Medium | CI on macOS is the build machine for agents (public repo: free macOS runners). Keep `QuireCore` Foundation-only so its tests also run with `swift test` on Linux, and agents get fast feedback on most logic. Expect slower agent iterations than on Android |
| macOS runner image updates change the simulator and break snapshots | Medium | Low | Pin the runner image, Xcode and simulator; snapshot tolerance; re-record in a dedicated PR |
| Dual maintenance doubles the cost of every mobile feature | Certain | Medium | §3 below |

## 3. Keeping parity: the cost of two platforms

**What changes for every mobile feature from now on**

- Each server contract change produces **two** re-vendor PRs (Android, iOS) and two client stories. Expect each
  mobile feature to cost about 1.6× what it costs on Android alone: spec, contract, fixtures, journeys and edge cases
  are shared, the code and UI are not.
- Two CI fleets: Android on Linux with an emulator, iOS on macOS runners. Both free while the repos are public.
- Two release trains. They need not be in lockstep: a feature may ship on Android first, but the parity checklist
  says when iOS catches up.

**Mechanisms that keep the cost down**

1. **One contract, one set of fixtures.** Both apps vendor `docs/api/fixtures/mobile-v1/` byte for byte, both run
   `contract-drift` daily and on release PRs, both run strict decode tests. A server change that breaks either app
   fails before release.
2. **One journey, two implementations.** iOS reuses Android's kebab-case test tags as accessibility identifiers and
   mirrors journey case names. A new mobile feature is specified once (in `quire-android/docs/e2e/`) with a column
   for iOS; dropped or adapted cases are written down with the reason.
3. **Paired issues.** A mobile story is filed in both app repos at the same time (the iOS one may be parked in a later
   milestone), cross-linked, sharing acceptance criteria. Android remains first; iOS follows within an agreed lag
   (proposal: within two releases).
4. **Pure logic stays portable.** Decision logic (files filter/sort, pinning policy, citation parsing, Markdown
   segmentation, change-feed reducer) is kept free of UI and platform calls on both sides, with the same test cases
   ported, so a behaviour fix is copied as a unit-test table, not rediscovered.
5. **The server stays the brain.** Prefer server-side decisions exposed through the contract (`autoKind`, `retryable`,
   `order`, `semesterKey`, `links`, the change feed) over client-side heuristics. Every heuristic moved to the server
   is one implementation instead of two.

**Parity checklist per release** (copied into each iOS release PR, and into Android release PRs that add a mobile
feature):

- [ ] Vendored contract version on iOS = Android = quire `main` (or the lag is listed with the reason).
- [ ] For each Android feature shipped since the last iOS release: iOS story exists (shipped, scheduled, or marked
      N/A with the reason) in [parity-matrix.md](parity-matrix.md).
- [ ] Journey cases: every Android case for shipped epics has an iOS twin or a documented drop.
- [ ] Same user-facing error texts for the same error codes and stream `kind`s.
- [ ] Device checklist run on both phones for anything touching background work or notifications.
- [ ] `parity-matrix.md` updated in the same PR.

## 4. Changes to existing docs

`README.md`, `AGENTS.md` and `docs/BACKLOG.md` record the decisions above. Still open:

- `quire-android/docs/BACKLOG.md` and `docs/SPRINTS.md`: the "iOS (after Android)" sections, and E8's "iOS push out of
  scope entirely" note.
- quire `docs/api/CONTRACT.md` and `docs/architecture.md`: backend change B1.
