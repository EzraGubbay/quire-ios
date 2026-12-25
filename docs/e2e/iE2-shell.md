# iE2 — App shell: e2e contract

Mirrors Android's `docs/e2e/E2-shell.md` (`ShellJourneyTest`). The journey (`QuireUITests/ShellJourneyTests.swift`)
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
| `course-row-{n}` | Course rows, for the scroll-state case | iE4-S2 |

Note: SwiftUI cannot set an accessibility identifier on a tab bar item (`Tab` has no identifier modifier, and an
identifier on its label is not propagated). `XCUIApplication.tab(_:)` in `QuireUITests/Support/` maps each `nav-*`
tag to the item's position, which follows `AppTab.allCases`. Tests never match the label text.

## Cases

| iOS case | Android case | Status |
|---|---|---|
| `testLaunch_startsOnCoursesDestination` | `launch_startsOnCoursesDestination` | green |
| `testSwitchingTabs_showsEachTopLevelDestination` | `switchingTabs_showsEachTopLevelDestination` | green |
| `testTopBarAction_opensSettings` | `topBarAction_opensSettings` | green |
| `testBack_fromSettings_returnsToShell` | `systemBack_fromSettings_returnsToShell` | green (navigation-bar back button) |
| — | `switchingTabsAndBack_keepsCoursesScrollState` | to add with iE4-S2 (needs a real course list) |
| — | `settings_exposesThemeOptions`, `changingTheme_selectsOptionImmediately`, `themeChoice_persistsAcrossRelaunch` | to add with iE2-S5 |
| — | `systemBack_fromOtherTab_returnsToCourses` | dropped: iOS has no system back; tabs are peers |
| — | `systemBack_fromCourses_exitsApp` | dropped: iOS apps do not exit on back |
