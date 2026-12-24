# Backend changes required for iOS

All in `EzraGubbay/quire` (`apps/web`, `docs/api`). Every change follows `docs/api/CONTRACT.md`: additive only, no
new values on existing closed enums, one contract PR open at a time, fixtures regenerated, `API_VERSION` bumped.

**The MVP (M1 to M3) needs no backend change.** Contract 1.10.0 already serves everything the reader, downloads,
notes and chat need, and iOS is just another device token.

## B1. Contract docs: count iOS as a consumer (M0, docs only, no version bump)

| Change | Where | Why |
|---|---|---|
| Say that the v1 contract has two clients, and that "v1 keeps running until no supported Android **or iOS** release calls it" | `CONTRACT.md` §2 | Today the policy names Android only |
| §4 exception ("a value may be added after an Android release that tolerates unknown values … ships"): require that **both** the minimum supported Android and iOS releases tolerate it | `CONTRACT.md` §4 | Otherwise an enum widening that Android tolerates could break iOS |
| §9 "How Android consumes it" → "How the apps consume it", and list the iOS drift check | `CONTRACT.md` §9 | |
| A `contract` PR opens re-vendor follow-ups in **both** app repos | `CONTRACT.md` §9, §10 | Parity process (see [open-decisions.md](open-decisions.md) §3) |
| `docs/architecture.md` client list and contract line mention iOS | `docs/architecture.md` | |

## B2. Change feed, contract 1.11.0 (M4; already planned for Android)

Merge EzraGubbay/quire#281 (`GET /changes`, `change_log` triggers, 30-day prune). iOS needs nothing beyond what Android A7
(quire-android#195) needs. It matters more on iOS: background refresh windows are short (about 30 s), so a cursor
diff beats refetching every course. If that PR slips, iOS M4 ships with snapshot refresh and switches to the feed later
(the client already branches on `apiVersion`).

## B3. Push over APNs (M5; only if open decision D2 is yes)

Why new endpoints: `PUT /push/registration` takes a required `fcmToken` and `platform`, a closed enum whose only
value is `android` (`CONTRACT.md` §5). iOS cannot send a valid body without a new enum value, which v1 forbids.
New endpoints are allowed.

### B3.1 API (contract 1.12.0, or the next free minor)

| Method | Path | Body / response |
|---|---|---|
| PUT | `/push/apns-registration` | Request: `{ "apnsToken": "<hex, 64–200 chars>", "environment": "sandbox" \| "production", "appVersion": "1.1.0", "categories": ["files","deadlines","notes"], "types": ["files.added","homework.due","note.synthesized","push.test"] }`. 200: `{ "registration": { "deviceId", "environment", "appVersion", "categories", "types", "createdAt", "updatedAt" }, "pushEnabled": bool }` |
| GET | `/push/apns-registration` | `200 { "registration": … \| null, "pushEnabled": bool }` |
| DELETE | `/push/apns-registration` | `204`, also when nothing was registered |
| POST | `/push/test` | **Unchanged.** Sends to the calling device's registration whichever transport it uses. `outcome` keeps its four values; APNs `BadDeviceToken`/`Unregistered` map to `unregistered` |

Rules, mirroring the FCM registration:

- One push registration per device token row. Registering APNs for a device that has an FCM registration replaces it
  (and the reverse), so a device never has two.
- `categories` and `types`: unknown values ignored and left out of the response; duplicates collapse.
- `environment` is a **new** closed enum on a new schema, so it breaks no existing client. TestFlight and App Store
  builds use `production`; only builds installed from Xcode use `sandbox`. The app sends what its
  `aps-environment` entitlement says, and the server picks the APNs host from it.
- `pushEnabled` reflects the **APNs** credential for an APNs registration.
- The token is never echoed or logged. Revocation deletes the registration, as today.
- `GET /me` `apiVersion` bumps minor. New fixtures: `putApnsRegistration.request.json`,
  `putApnsRegistration.200.json`, `getApnsRegistration.200.json`, plus `push.apns.<type>.json`: the exact APNs JSON
  payload per event type, generated from the same `events.ts` builders, so the iOS Notification Service Extension
  tests decode what the server sends.

### B3.2 Server internals (no wire impact)

| Change | Where |
|---|---|
| `mobile_push_registrations` gains `transport text not null default 'fcm'`, `apns_token text unique`, `apns_environment text`, `types text[]`; `fcm_token` becomes nullable with a check that exactly one token is set | One expand-only Drizzle migration |
| `apnsTransport(config)`: ES256 JWT from the `.p8` key (`node:crypto`), cached 50 min; HTTP/2 to `api.push.apple.com` or `api.sandbox.push.apple.com` (`node:http2`); headers `apns-topic` (bundle id), `apns-push-type: alert`, `apns-priority` (10 or 5), `apns-expiration` (the TTL), `apns-collapse-id` (Android's tag). No new dependency | `lib/mobile/push/transport.ts` |
| Outcome mapping: `200` sent; `410 Unregistered` and `400 BadDeviceToken` prune; `403 InvalidProviderToken`/`ExpiredProviderToken` refresh the JWT once, then config-fatal; `400 TopicDisallowed`/`BadTopic`/`DeviceTokenNotForTopic` config-fatal; `429`, `500`, `503` retryable with the existing back-off | `dispatcher.ts` |
| Payload builder: `aps.alert` with `title-loc-key`/`loc-key` (+ `loc-args` only for non-content values like counts), `mutable-content: 1`, `thread-id`, `interruption-level` (`time-sensitive` for `homework.due`, `passive` for `push.test`), and the same id-only keys as the FCM data map at the top level | `events.ts` |
| Dispatcher skips an event whose `type` is not in the registration's `types` (an iOS extension cannot hide an alert push it does not understand) | `outbox.ts` |
| Config: `APNS_KEY_P8_BASE64`, `APNS_KEY_ID`, `APNS_TEAM_ID`, `APNS_TOPIC`; same fixed-enum "disabled: reason" logging as FCM, never logging key material; `PUSH_TRANSPORT=fake` covers APNs too | `config.ts` |
| Deploy workflow writes the four values into the server environment from Actions secrets of the same names, like `FCM_SERVICE_ACCOUNT_JSON_BASE64` | `.github/workflows/deploy.yml` (human-only) |

### B3.3 Human-only setup

- Create an APNs auth key (`.p8`) in the Apple Developer account, enable Push Notifications and Time Sensitive
  Notifications on the app id, and add the four Actions secrets to `EzraGubbay/quire`.

## B4. Small optional improvements (not blocking)

| Change | Benefit | Milestone |
|---|---|---|
| `GET /me` adds optional `minAppVersions: { "android": "…", "ios": "…" }` | Lets either app tell the user to update before a v2 cut-over | Any |
| `Content-Length` on `GET …/content` responses (if not always present) | Background download progress on iOS needs it to show a determinate bar | M2 (check during iE5) |
| A `?limit=` cap and `ETag` on `GET /courses/{course}/files` | Cheaper refresh when the change feed is unavailable | Any |

## Summary table

| Id | Change | Contract impact | Needed for | Blocking? |
|---|---|---|---|---|
| B1 | Contract docs name iOS as a consumer | none (docs) | M0 | Yes, cheap |
| B2 | Change feed (EzraGubbay/quire#281) | 1.11.0, additive | M4 | No (fallback exists) |
| B3 | APNs registration endpoints, APNs transport, secrets | next minor, additive | M5 | Only for push |
| B4 | Optional niceties | additive | — | No |
