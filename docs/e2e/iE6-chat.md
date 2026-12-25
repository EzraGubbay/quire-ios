# iE6 — AI chat (streaming): e2e contract

Mirrors Android's `docs/e2e/E6-chat.md` (`ChatJourneyTest`). The journey
(`QuireUITests/Journeys/ChatJourneyTests.swift`) finds UI by `accessibilityIdentifier` only, using Android's
kebab-case tags unchanged, and runs against the fixture server, already paired. The thread and message calls of the
mobile API, the NDJSON stream, `Idempotency-Key` and `retryable` behave as in Android's contract.

## Identifiers

| Identifier | Meaning | Placed by |
|---|---|---|
| `screen-chats` | Root of the Chats tab | scaffold |
| `thread-list`, `thread-row-{id}`, `thread-doc-badge` | Thread lists (Chats tab and a course's threads) | iE6-S2 |
| `action-ask` | Course screen button to that course's threads | iE4-S3 (hook), iE6-S2 |
| `action-new-thread` | New chat | iE6-S2 |
| `chat-offline-banner` | Offline banner on the list and the conversation | iE6-S2, iE6-S5 |
| `screen-conversation`, `chat-input`, `action-send`, `action-stop` | Conversation and composer | iE6-S3 |
| `message-user-{i}`, `message-assistant-{i}` | Bubbles by index; the assistant one exists from the first `delta` | iE6-S3 |
| `answer-markdown`, `answer-math` | Settled answer body and a block-math node in it | iE6-S3 |
| `citation-chip-{n}`, `sources-row`, `source-row-{n}` | Citations | iE6-S4 |
| `chat-error`, `message-error-{i}`, `action-retry` | Failures; Retry only when the server says `retryable` | iE6-S5 |
| `conversation-doc-header`, `action-ask-about-doc` | Document-scoped chat and the viewer's Ask button | iE5-S2 (hook), iE6-S6 |

Inherited: `nav-chats`, `course-card-{slug}`, `screen-course`, `tab-files`, `file-row-{fileId}`,
`screen-pdf-viewer`, `pdf-page-{n}`.

## What the stories must provide

- `citation-chip-{n}` must be a queryable, tappable element. A link run inside a SwiftUI `Text` has no identifier of
  its own, so iE6-S4 has to expose each chip (for example as an accessibility child), on the first `[n]` in a message.
- `answer-markdown` marks the settled answer only, not a streaming one.
- Container identifiers must not replace the identifiers of their children.

## Cases

| Android case | iOS test | Status | Un-skipped by |
|---|---|---|---|
| `chatsTab_listsRecentThreads` | `testChatsTab_listsRecentThreads` | skipped | iE6-S2 |
| `courseScreen_askEntryPoint_opensThatCoursesThreads` | `testCourseScreen_askEntryPoint_opensThatCoursesThreads` | skipped | iE6-S2 |
| `chatsTab_newThread_opensEmptyConversation` | `testChatsTab_newThread_opensEmptyConversation` | skipped | iE6-S3 (needs the conversation screen) |
| `chatsTab_offline_showsCachedListWithBanner` | `testChatsTab_offline_showsCachedListWithBanner` | skipped | iE6-S2 |
| `conversation_send_showsUserBubble_thenStreamsAnswerIncrementally` | `testConversation_send_showsUserBubble_thenStreamsAnswerIncrementally` | skipped | iE6-S3 |
| `conversation_stopGeneration_keepsPartialAnswer` | `testConversation_stopGeneration_keepsPartialAnswer` | skipped | iE6-S3 |
| `conversation_rendersMarkdownAndMath` | `testConversation_rendersMarkdownAndMath` | skipped | iE6-S3 |
| `answer_citationChip_opensViewerAtCitedPage` | `testAnswer_citationChip_opensViewerAtCitedPage` | skipped | iE6-S4 |
| `answer_sourcesRow_listsCitedSource` | `testAnswer_sourcesRow_listsCitedSource` | skipped | iE6-S4 |
| `stream_errorMidStream_keepsPartial_showsRetry_retrySucceeds` | `testStream_errorMidStream_keepsPartial_showsRetry_retrySucceeds` | skipped | iE6-S5 |
| `stream_inFlight429_backsOffWithSameKey_thenStreams` | `testStream_inFlight429_backsOffWithSameKey_thenStreams` | skipped | iE6-S5 |
| `stream_retryAfterDrop_replayedAnswer_settles_noDuplicateUserBubble` | `testStream_retryAfterDrop_replayedAnswer_settles_noDuplicateUserBubble` | skipped | iE6-S5 |
| `stream_budgetReached_showsError_withoutRetry` | `testStream_budgetReached_showsError_withoutRetry` | skipped | iE6-S5 |
| `preStream_aiUnavailable_showsError` | `testPreStream_aiUnavailable_showsError` | skipped | iE6-S5 |
| `history_failedAnswer_showsError_retrySucceeds` | `testHistory_failedAnswer_showsError_retrySucceeds` | skipped | iE6-S5 |
| `conversation_offline_disablesComposer_showsBanner` | `testConversation_offline_disablesComposer_showsBanner` | skipped | iE6-S5 |
| `viewer_askAboutDocument_opensDocumentScopedChat` | `testViewer_askAboutDocument_opensDocumentScopedChat` | skipped | iE6-S6 |
| `threadList_documentThread_carriesDocumentBadge` | `testThreadList_documentThread_carriesDocumentBadge` | skipped | iE6-S2 |

No case is dropped. Skipped cases use the `QMOB-iE6` marker. Each starts with one skip line; the story that satisfies
the case deletes that line, and removes the `epicPending` flag with the last one.

The bodies have never run against real screens: the story that removes a skip may need to adjust text entry, stream
pacing and timeouts.

## Fixtures

The copied Android fixtures, with neutral names (`sample-course-alpha`): the `chat-*.json` and `chat-stream-*.ndjson`
set, `error-busy.json`, `error-ai-unavailable.json`, the course bundle and `lecture-1.pdf`. The normal and replay
streams cite page 4 of the 5-page deck. No fixture is missing.

## Differences from Android

- History and thread-list `GET`s are served for every request, so a refetch does not fail the strict server. Posted
  questions are queued, one answer each, as on Android.
- The stop case uses a slower stream than Android's, so Stop can be tapped in time.
- The citation chip is found by identifier (Android drives a text span through Espresso).
- Request bodies are compared as JSON, not as strings.
- The offline relaunch terminates and relaunches the app.
