# Changelog

## [Unreleased]

### Fixed
- Logs no longer send the full path of the source file on the build machine (such as `/Users/<you>/Projects/MyApp/MyApp/CheckoutView.swift`), which showed the developer's user name and folder layout. They now send `MyApp/CheckoutView.swift`. The Console, Loglytics groups and alerts use only the file name, so they don't change.

## [3.0.0]
Upgrade to get an SDK that follows the Shipbook server: it stops sending when the server refuses your app or is busy, and calling `ShipBook.start` again costs nothing.

### Added
- The SDK obeys the server. If the server refuses the app (an unknown app ID, or traffic far past fair use), the SDK pauses: it sends nothing and drops new logs until the pause ends, at most 30 days and across restarts. If the server or a proxy answers busy (429 or 503), it waits (the `Retry-After` time, 5 minutes without one, at most an hour) and sends the saved logs afterwards. `ShipBook.enableInnerLog(true)` prints `paused until …` or `backing off until …`.
- Every request carries `x-shipbook-app-id` and `x-shipbook-sdk: ios/3.0.0`.
- tvOS 12+ is declared as supported in `Package.swift`.

### Changed
- Calling `ShipBook.start` again with the same app ID and key does nothing: no new login and no new session. A completion passed then replaces the earlier one, and is called at once if login already finished.

### Removed
- `ShipBook.start(appId:appKey:completion:url:)`, which read a config file from that URL. Use `start(appId:appKey:completion:)`.

## [2.1.1]
- Fixed crash reports from other crash reporters (such as Sentry) when they start before Shipbook. Shipbook called their signal handler with the wrong arguments, so a crash like `abort()` was reported as an `EXC_BAD_ACCESS` inside that reporter and the original crash was lost.
- A signal your app ignores (commonly `SIGPIPE`) now stays ignored. Before, Shipbook recorded it as a crash and then crashed the app.
- Calling `ShipBook.start` a second time no longer reinstalls the crash handlers, which could make a crash loop into Shipbook's own handler.

## [2.1.0]

### Added
- `ShipBook.getSessionHeaders()`. Add its headers to requests toward your own backend, and the Shipbook console links this app session to the sessions those requests create in your Node.js backend. It returns an empty dictionary until login completes, so adding it is always safe.

### Fixed
- Fixed a crash under memory pressure while loading queued logs from disk. Date formatters are now created once and reused instead of on every call.

## [2.0.2]
- Stop retrying `loginSdk` after a 4xx response — broken credentials no longer cause an upload-loop against the server until app restart.
- Fix dead-token-restore loop in `refreshToken`: on a 4xx refresh the SDK now stops retrying instead of restoring the expired token and immediately re-trying.

## [2.0.1]
- Swift 6 compatibility

## [2.0.0]

### Added
- Custom appender support via `ShipBook.registerAppender(type:appenderClass:)`

### Removed
- CocoaPods and Carthage support — SPM is now the only installation method
