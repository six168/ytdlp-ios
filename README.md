# YoutubeDL-iOS

`YoutubeDL-iOS` embeds Python 3.14 and runs the official standalone `yt-dlp`
module inside an iOS app.

## What is bundled

- CPython 3.14.6 for iOS device and simulator
- CPython standard library and native extension frameworks
- certifi's Mozilla CA bundle for verified Python HTTPS requests
- yt-dlp 2026.08.19 as an offline bootstrap
- PythonKit 0.5.1

Python is part of the app binary, so changing the Python minor/runtime build
requires a new package and app release. yt-dlp updates independently at runtime.

## Installation

```swift
.package(
  url: "https://github.com/six168/ytdlp-ios.git",
  branch: "main"
)
```

The package supports iOS 13 and later and requires a Swift 5.9-compatible
toolchain.

## Basic usage

```swift
import YoutubeDL

let youtubeDL = YoutubeDL()
let info = try await youtubeDL.getInfo(
  url: URL(string: "https://www.youtube.com/watch?v=...")!
)
```

Certificate validation is enabled by default. Before Python initializes, the
package points OpenSSL's `SSL_CERT_FILE` at its pinned certifi/Mozilla CA bundle
so yt-dlp HTTPS requests do not depend on a nonexistent iOS filesystem CA path.
If an app deliberately wants to change validation behavior, it must set the
corresponding yt-dlp option in `pythonOptionsConfigurator` explicitly.

Embedded Python execution is serialized by the package. Every call attaches a
CPython thread state and holds the GIL while PythonKit values are alive; Python
exceptions are converted to Swift errors before the GIL is released. Callers
may invoke `getInfo` from different Swift tasks, but configurator closures must
not retain their `PythonObject` arguments after the closure returns.

## JavaScript runtime integration

Recent YouTube extraction may require a supported JavaScript runtime. Register
the app's provider before the first extraction instead of replacing
`subprocess.Popen` or pretending that an unavailable executable succeeded:

```swift
import PythonKit
import YoutubeDL

let youtubeDL = YoutubeDL(
  pythonModuleConfigurator: { ytDlpModule in
    // Register the app's JavaScript runtime provider here.
    _ = ytDlpModule
  },
  pythonOptionsConfigurator: { options in
    options["remote_components"] = Python.list(["ejs:github"])
  }
)

let info = try await youtubeDL.getInfo(
  url: URL(string: "https://www.youtube.com/watch?v=...")!
)
```

Both closures run inside the package's serialized GIL scope and may throw. A
thrown error is returned to the caller so runtime setup failures are observable
instead of being converted into misleading extractor errors.

## yt-dlp updates

Automatic updates are enabled by default with a 24-hour check interval.

1. A verified bundled yt-dlp is copied into Application Support on first use.
2. Extraction starts immediately from the active copy; it does not wait for
   GitHub.
3. The latest official release is checked and downloaded in the background.
4. Both GitHub's asset digest and the release `SHA2-256SUMS` entry are checked.
5. A valid download is staged and activated atomically on the next app process.
6. The previous active file is retained. An import failure rolls back to it, or
   to the bundled bootstrap when no previous file exists.

Disable network updates when deterministic/offline behavior is required:

```swift
YoutubeDL.runtimeConfiguration = .init(updatePolicy: .disabled)
```

Or use a different check interval:

```swift
YoutubeDL.runtimeConfiguration = .init(
  updatePolicy: .automatic(checkInterval: 6 * 60 * 60)
)
```

`downloadPythonModule(from:)` remains available for caller-controlled URLs.
When Python has already been prepared in the current process, the custom module
is staged for the next process so a live `sys.modules` graph is never mixed with
new files.

## Distribution warning

This runtime-update design downloads executable Python code. Apple App Review
Guideline 2.5.2 generally prohibits apps from downloading or executing code that
changes app features or functionality. It is suitable for internal, enterprise,
development, or other distribution paths where that policy is acceptable; do
not assume that enabling runtime yt-dlp updates is App Store-safe.

The pinned upstream Python artifact also currently contains publisher signature
blobs that macOS `codesign --verify` reports as invalid after upstream packaging.
Xcode re-signs embedded frameworks with the app identity during a signed build,
but an archive must still be validated for SDK-signature/App Store warnings such
as `ITMS-91065` before release.

## Reproducibility

Runtime origins, versions, sizes, and checksums are recorded in
`Vendor/Python3.14/ORIGIN.json` and
`Sources/YoutubeDL/Resources/bootstrap/manifest.json`. Do not modify files inside
the vendored XCFrameworks: replace them from a verified upstream artifact when
upgrading Python.

See `THIRD_PARTY_NOTICES.md` for licenses and upstream projects.

## License

MIT. See `LICENSE`.
