# iE3 — Auth (device pairing): e2e contract

Mirrors Android's `docs/e2e/E3-auth.md` (`AuthJourneyTest`). The journey
(`QuireUITests/Journeys/AuthJourneyTests.swift`) finds UI by `accessibilityIdentifier` only, using Android's
kebab-case tags unchanged, and runs against the fixture server. The user journey and the mobile API calls are the
same as Android's.

## Identifiers

| Identifier | Meaning | Placed by |
|---|---|---|
| `screen-pair` | Root of the Pair screen, shown instead of the tab shell when signed out | iE3-S3 |
| `field-server-url` | Server URL field (`https://` prefilled, validated) | iE3-S3 |
| `field-pair-code` | Pairing code field (8 characters, auto-uppercase) | iE3-S3 |
| `field-device-name` | Device name field (prefilled, editable) | iE3-S3 |
| `action-pair` | Pair button | iE3-S3 |
| `pair-error` | Inline error on the Pair screen, including the signed-out-by-401 message | iE3-S3 |
| `action-scan-qr` | Opens the QR scanner | iE3-S4 |
| `settings-account` | Account section in Settings | iE3-S5 |
| `action-sign-out` | Sign out, in the Account section | iE3-S5 |
| `app-root`, `screen-courses`, `screen-settings`, `action-settings` | Inherited from iE2 | scaffold |

## What the stories must provide

- `app-root` marks the **signed-in** shell only: two cases assert it is absent on Pair. Today it wraps the whole
  window content (`QuireApp.swift`), so iE3-S3 has to move it. `SmokeJourneyTests` launches without a token and will
  then need one.
- The server URL field accepts the fixture server's `http://127.0.0.1:<port>` address in a UI-test build.
- Stored session data is kept per `QUIRE_TEST_NAMESPACE`, Keychain items included, so each case is a fresh install
  and a relaunch keeps the session (iE3-S2).
- The `quire://pair` scheme is registered (iE3-S4).

## Cases

| Android case | iOS test | Status | Un-skipped by |
|---|---|---|---|
| `freshInstall_showsPairScreen_notTabShell` | `testFreshInstall_showsPairScreen_notTabShell` | skipped | iE3-S3 |
| `enterServerUrlAndCode_pairs_landsOnCourses` | `testEnterServerUrlAndCode_pairs_landsOnCourses` | skipped | iE3-S3 |
| `relaunch_afterPairing_staysSignedIn` | `testRelaunch_afterPairing_staysSignedIn` | skipped | iE3-S3 |
| `invalidOrExpiredCode_showsError_staysOnPair` | `testInvalidOrExpiredCode_showsError_staysOnPair` | skipped | iE3-S3 |
| `quirePairDeepLink_prefillsServerAndCode` | `testQuirePairDeepLink_prefillsServerAndCode` | skipped | iE3-S4 |
| `signOut_fromSettings_returnsToPair_andClearsToken` | `testSignOut_fromSettings_returnsToPair_andClearsToken` | skipped | iE3-S5 |
| `expiredSession_onRelaunch_returnsToPairWithMessage` | `testExpiredSession_onRelaunch_returnsToPairWithMessage` | skipped | iE3-S5 |

No case is dropped. Skipped cases use the `QMOB-iE3` marker. Each starts with one skip line; the story that satisfies
the case deletes that line, and removes the `epicPending` flag with the last one.

iE3-S4 also adds an iOS-only case for an injected scan result (the Simulator has no scanner).
