# iE5 — Reader (PDF viewer / downloads / open-file / share / notes): e2e contract

Mirrors Android's `docs/e2e/E5-reader.md` (`ReaderJourneyTest`). The journey
(`QuireUITests/Journeys/ReaderJourneyTests.swift`) finds UI by `accessibilityIdentifier` only, using Android's
kebab-case tags unchanged, and runs against the fixture server, already paired. The file-content and note calls of the
mobile API are the same as Android's.

## Identifiers

| Identifier | Meaning | Placed by |
|---|---|---|
| `screen-pdf-viewer` | Root of the PDF viewer | iE5-S2 |
| `pdf-page-{n}` | The nth page (1-based) | iE5-S2 |
| `page-indicator`, `action-jump-to-page`, `viewer-top-bar` | Viewer chrome | iE5-S2 |
| `viewer-progress` | Determinate stream-to-cache progress | iE5-S3 |
| `viewer-download-actions` | Container of the viewer's download state and toggle | iE5-S3 |
| `viewer-download-toggle` | Download / remove download | iE5-S3 |
| `download-state-idle`, `-running`, `-done`, `-failed` | Download state, in the viewer, in a file row and in a download row | iE5-S3, iE5-S4 |
| `action-open-with` | Offered for an original-only file (`hasOriginal && !hasPdf`) | iE5-S3 |
| `downloads-list`, `download-group-{courseId}`, `download-row-{fileId}` | Downloads tab | iE5-S4 |
| `download-remove`, `download-retry`, `downloads-remove-all`, `storage-usage` | Downloads actions and storage use | iE5-S4 |
| `action-share` | Share the downloaded file | iE5-S5 |
| `ActivityListView` | The system share sheet's own identifier | system |
| `screen-note-reader`, `note-markdown`, `note-math` | Notes reader | iE5-S6b |

Inherited from iE2 and iE4: `screen-downloads`, `course-card-{slug}`, `screen-course`, `tab-files`, `tab-notes`,
`file-list`, `file-row-{fileId}`, `note-row-{noteId}`.

## What the stories must provide

- `pdf-page-{n}` must be queryable from XCUITest; `PDFView` does not expose its pages by itself.
- `viewer-download-actions` and `download-row-{fileId}` are containers: the state identifiers stay queryable inside.
- `download-remove` and `download-retry` may be buttons in the row or swipe actions that carry the identifier.
- The content request names its format (`format=pdf`).

## Cases

| Android case | iOS test | Status | Un-skipped by |
|---|---|---|---|
| `openDeck_rendersFirstPage_withPageIndicator` | `testOpenDeck_rendersFirstPage_withPageIndicator` | skipped | iE5-S2 |
| `pdfViewer_scrollToThirdPage_rendersThatPage` | `testPdfViewer_scrollToThirdPage_rendersThatPage` | skipped | iE5-S2 |
| `pdfViewer_doubleTap_zoomsPage` | `testPdfViewer_doubleTap_zoomsPage` | skipped | iE5-S2 |
| `pdfViewer_reopen_resumesLastReadPage` | `testPdfViewer_reopen_resumesLastReadPage` | skipped | iE5-S2 |
| `pdfViewer_reopenCached_revalidatesWithIfNoneMatch` | `testPdfViewer_reopenCached_revalidatesWithIfNoneMatch` | skipped | iE5-S3 |
| `tapFile_streamsContentToCache_thenShowsViewer` | `testTapFile_streamsContentToCache_thenShowsViewer` | skipped | iE5-S3 |
| `viewer_toggleDownload_persistsOffline_reachesDoneState` | `testViewer_toggleDownload_persistsOffline_reachesDoneState` | skipped | iE5-S3 |
| `downloadedFile_opensWithServerDown` | `testDownloadedFile_opensWithServerDown` | skipped | iE5-S3 |
| `originalOnlyFile_offersOpenWith` | `testOriginalOnlyFile_offersOpenWith` | skipped | iE5-S3 |
| `downloadsTab_listsOfflineFile_withSizeAndStorageUse` | `testDownloadsTab_listsOfflineFile_withSizeAndStorageUse` | skipped | iE5-S4 |
| `downloadsTab_removeFile_removesRow` | `testDownloadsTab_removeFile_removesRow` | skipped | iE5-S4 |
| `downloadsTab_retryFailedDownload_restarts` | `testDownloadsTab_retryFailedDownload_restarts` | skipped | iE5-S4 |
| `viewer_offersShareAndSaveCopy_forDownloadedFile` | `testViewer_offersShare_forDownloadedFile` | skipped, adapted | iE5-S5. No `action-save-copy`: "Save to Files" is in the share sheet |
| `openNote_fromNotesTab_rendersMarkdownBody` | `testOpenNote_fromNotesTab_rendersMarkdownBody` | skipped | iE5-S6b |
| `noteReader_rendersMathBlock` | `testNoteReader_rendersMathBlock` | skipped | iE5-S6b |
| (iOS only) | `testPdfViewer_threeHundredPageDeck_scrollsToTheEnd` | skipped | iE5-S2. Fixture `deck-300.pdf` does not exist yet |
| (iOS only) | `testInterruptedDownload_resumesWithRange` | skipped | iE5-S4 |

No case is dropped. Skipped cases use the `QMOB-iE5` marker. Each starts with one skip line; the story that satisfies
the case deletes that line, and removes the `epicPending` flag with the last one.

The bodies have never run against real screens: the story that removes a skip may need to adjust gestures and timing.
The interrupted-download case in particular depends on how the download engine behaves when the app is terminated.

## Fixtures

The copied Android fixtures, with neutral names: `me.json`, `courses-list.json`, `course-detail.json`,
`course-sessions.json`, `course-files.json`, `course-notes.json`, `reader-note.json`,
`reader-files-original.json`, `error-not-found.json` and the 5-page `lecture-1.pdf`.

Missing:

- `deck-300.pdf`, a 300-page deck for the stress case. iE5-S2 adds it as a new fixture.
- An original-format file (for example `.docx`). The original-only case only checks that the action is offered; a story
  that previews the file on tap needs one, and a content route for it.
- A truncated or partial download body is not needed: the interrupted case paces `lecture-1.pdf`, and the fixture
  server answers `Range` itself.

## Differences from Android

- Android's system back is the navigation bar's back button.
- Originals preview in Quick Look (parity matrix); the identifier stays `action-open-with`.
- The deck is served for every content request (`Range`, `If-None-Match` handled by the server) instead of one queued
  response per request.
