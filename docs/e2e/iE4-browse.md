# iE4 — Browse (courses / sessions / files / notes / search): e2e contract

Mirrors Android's `docs/e2e/E4-browse.md` (`CoursesJourneyTest`). The journey
(`QuireUITests/Journeys/CoursesJourneyTests.swift`) finds UI by `accessibilityIdentifier` only, using Android's
kebab-case tags unchanged, and runs against the fixture server, already paired. The user journey and the mobile API
calls are the same as Android's.

## Identifiers

| Identifier | Meaning | Placed by |
|---|---|---|
| `screen-courses` | Root of the Courses screen | scaffold |
| `course-list` | Semester-grouped list; also the pull-to-refresh target | iE4-S2 |
| `course-group-{semester}` | Semester header (`winter-2026`) | iE4-S2 |
| `course-card-{slug}` | A course row; tapping opens the course | iE4-S2 |
| `courses-refreshing` | Present only while a refresh of the list is in flight | iE4-S2 |
| `offline-banner` | Shown over cached data when the server cannot be reached | iE4-S2 |
| `courses-skeleton`, `courses-empty`, `courses-error`, `action-retry` | Loading, empty and error states | iE4-S2 |
| `screen-course` | Root of the course screen | iE4-S3 |
| `course-tabs`, `tab-sessions`, `tab-files`, `tab-notes` | Sessions / Files / Notes switcher; the current tab is selected | iE4-S3 |
| `session-list`, `session-row-{kind}-{number}`, `session-deck-{fileId}`, `session-note-indicator` | Sessions timeline | iE4-S3 |
| `sessions-filter-lectures`, `sessions-filter-recitations` | Sessions filter | iE4-S3 |
| `note-list`, `note-row-{noteId}` | Notes tab | iE4-S3 |
| `file-list`, `file-group-{type}`, `file-row-{fileId}`, `file-type-chip` | Files tab | iE4-S4 |
| `filter-chip-{type}`, `sort-control`, `file-info-sheet` | Filter, sort and info sheet (long press) | iE4-S4 |
| `action-search` | Toolbar button on Courses | iE4-S5 |
| `screen-search`, `search-field`, `search-recent-{n}` | Search | iE4-S5 |
| `search-section-courses`, `search-section-files`, `search-result-course-{slug}`, `search-result-file-{fileId}` | Search results | iE4-S5 |

`{type}` is one of the seven server labels and `{kind}` is `lecture` or `recitation`, as on Android.

## What the stories must provide

- A segmented `Picker` cannot put identifiers or a selected state on its segments. `tab-sessions`, `tab-files` and
  `tab-notes` must be queryable elements with the selected trait, so iE4-S3 may need its own segment row.
- A row that is a single button merges its children. `session-deck-{fileId}` and `file-type-chip` must stay
  queryable inside their rows.
- Container identifiers (`course-list`, `file-list`, …) must not replace the identifiers of their children.

## Cases

| Android case | iOS test | Status | Un-skipped by |
|---|---|---|---|
| `signedInLaunch_showsSemesterGroupedCourseList` | `testSignedInLaunch_showsSemesterGroupedCourseList` | skipped | iE4-S2 |
| `coursesList_pullToRefresh_refetchesFromServer` | `testCoursesList_pullToRefresh_refetchesFromServer` | skipped | iE4-S2 |
| `relaunchWithServerDown_showsCachedCourses_withOfflineBanner` | `testRelaunchWithServerDown_showsCachedCourses_withOfflineBanner` | skipped | iE4-S2 |
| `tapCourseCard_opensCourse_onSessionsTab_showsLectureOneWithDeck` | `testTapCourseCard_opensCourse_onSessionsTab_showsLectureOneWithDeck` | skipped | iE4-S3 |
| `courseScreen_exposesSessionsFilesNotesTabs` | `testCourseScreen_exposesSessionsFilesNotesTabs` | skipped | iE4-S3 |
| `courseScreen_notesTab_listsCachedNotes` | `testCourseScreen_notesTab_listsCachedNotes` | skipped | iE4-S3 |
| `filesTab_recitationFilterChip_narrowsList` | `testFilesTab_recitationFilterChip_narrowsList` | skipped | iE4-S4 |
| `filesTab_showsTypeChipsAndSortControl` | `testFilesTab_showsTypeChipsAndSortControl` | skipped | iE4-S4 |
| `filesTab_openFileInfoSheet_showsFormatsAndSize` | `testFilesTab_openFileInfoSheet_showsFormatsAndSize` | skipped | iE4-S4 |
| `search_fromCourses_findsFileByTitle` | `testSearch_fromCourses_findsFileByTitle` | skipped | iE4-S5 |

No case is dropped. Skipped cases use the `QMOB-iE4` marker. Each starts with one skip line; the story that satisfies
the case deletes that line, and removes the `epicPending` flag with the last one.

## Fixtures

The copied Android fixtures, with neutral names: Android's `signals-and-systems`, `infi-1` and `intro-to-ml` are
`sample-course-alpha`, `-beta` and `-gamma`. Used: `me.json`, `courses-list.json`, `course-detail.json`,
`course-sessions.json`, `course-files.json`, `course-notes.json`.

## Differences from Android

- Android's system back is the navigation bar's back button.
- Pull-to-refresh is a slow drag on `course-list`.
- The relaunch with the server down terminates and relaunches the app (Android recreates the activity).
