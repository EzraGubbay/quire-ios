# iE2 — App shell: e2e contract

Mirrors Android's `docs/e2e/E2-shell.md` (`ShellJourneyTest`). The journey (`QuireUITests/Journeys/ShellJourneyTests.swift`)
finds UI by `accessibilityIdentifier` only, using Android's kebab-case tags unchanged.

## Identifiers

| Identifier | Meaning | Placed by |
|---|---|---|
| `app-root` | Root of the app (smoke test) | scaffold |
| `nav-courses`, `nav-downloads`, `nav-chats` | Tab bar items (see note) | scaffold |
| `screen-courses`, `screen-downloads`, `screen-chats` | Root of each tab | scaffold |
| `action-settings` | Toolbar action that pushes Settings | scaffold |
| `screen-settings` | Root of Settings | scaffold |
| `setting-version` | Version row in Settings | scaffold |
| `placeholder-<feature>` | Content of a feature that has not landed (`placeholder-courses`, `placeholder-chat`, …) | iE2-S7 |
| `setting-theme-system`, `setting-theme-light`, `setting-theme-dark` | Appearance options | iE2-S5 |
| `course-list`, `course-card-<slug>` | Course list and its rows, for the scroll-state case | iE4-S2 |

Note: SwiftUI cannot set an accessibility identifier on a tab bar item (`Tab` has no identifier modifier, and an
identifier on its label is not propagated). `XCUIApplication.tab(_:)` in `QuireUITests/Support/` maps each `nav-*`
tag to the item's position, which follows `AppTab.allCases`. Tests never match the label text.

## Cases

| Android case | iOS test | Status | Reason / un-skipped by |
|---|---|---|---|
| `launch_startsOnCoursesDestination` | `testLaunch_startsOnCoursesDestination` | green | |
| `switchingTabs_showsEachTopLevelDestination` | `testSwitchingTabs_showsEachTopLevelDestination` | green | |
| `switchingTabsAndBack_keepsCoursesScrollState` | `testSwitchingTabsAndBack_keepsCoursesScrollState` | skipped | iE4-S2 (needs a real course list) |
| `systemBack_fromOtherTab_returnsToCourses` | — | dropped | iOS has no system back; tabs are peers |
| `systemBack_fromCourses_exitsApp` | — | dropped | iOS apps do not exit on back |
| `topBarAction_opensSettings` | `testTopBarAction_opensSettings` | green | |
| `systemBack_fromSettings_returnsToShell` | `testBack_fromSettings_returnsToShell` | green | navigation-bar back button |
| `settings_exposesThemeOptions` | `testSettings_exposesThemeOptions` | skipped | iE2-S5 |
| `changingTheme_selectsOptionImmediately` | `testChangingTheme_selectsOptionImmediately` | skipped | iE2-S5 |
| `themeChoice_persistsAcrossRelaunch` | `testThemeChoice_persistsAcrossRelaunch` | skipped | iE2-S5 |

Skipped cases use the `QMOB-iE2` marker. Each starts with one skip line; the story that satisfies the case deletes
that line, and removes the `epicPending` flag with the last one.

The course-list case uses the last course of `courses-list.json`. iE4-S2 may need a longer list for the scroll to be
meaningful (add a new fixture, do not edit the copied one).
