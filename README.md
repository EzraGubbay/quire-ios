# Quire for iOS

Native iOS client (Swift + SwiftUI) for [Quire](https://github.com/EzraGubbay/quire). Reader-first: courses, decks and
PDFs, downloads, AI chat. Background sync, uploads and push notifications (APNs) follow, in that order.

Status: **scaffold in place (M1).** The app builds and tests on the iOS Simulator in CI; features land story by
story per [docs/spec/roadmap.md](docs/spec/roadmap.md).

Requires iOS 18. Built with Swift 6, SwiftUI and GRDB; bundle id `com.ezragubbay.quire`.

Quick start (Xcode from `.xcode-version`, `brew install xcodegen swiftlint`): open `Quire.xcodeproj`, or run
`make build`, `make test`, `make lint`. Commands and conventions: [AGENTS.md](AGENTS.md); CI: [docs/CI-SPEC.md](docs/CI-SPEC.md).

- Rules for contributors and agents: [AGENTS.md](AGENTS.md)
- Backlog and sprint plan: [docs/BACKLOG.md](docs/BACKLOG.md)
- Board: GitHub Project "QMOB — Quire Mobile"
