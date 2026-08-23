# Third-party notices

## CPython 3.14.6

The embedded Python runtime and standard library are distributed under the
Python Software Foundation License Version 2 and the additional historical
licenses reproduced in `Vendor/Python3.14/PYTHON-LICENSE.txt` (also present as
`Sources/PythonSupport/Resources/python-stdlib/LICENSE.txt`).

The iOS artifact is published by
[`flet-dev/python-build`](https://github.com/flet-dev/python-build). Its pinned
origin and SHA-256 are recorded in `Vendor/Python3.14/ORIGIN.json`.

## yt-dlp 2026.08.19

The offline bootstrap at `Sources/YoutubeDL/Resources/bootstrap/yt-dlp` is the
official standalone release from
[`yt-dlp/yt-dlp`](https://github.com/yt-dlp/yt-dlp), distributed under The
Unlicense. Its SHA-256 is recorded in the adjacent `manifest.json` and matches
the official release `SHA2-256SUMS` entry.

## certifi CA bundle

The bundled `Sources/PythonSupport/Resources/certificates/cacert.pem` is the
Mozilla root certificate collection published by
[`certifi/python-certifi`](https://github.com/certifi/python-certifi). It is
distributed under the Mozilla Public License 2.0; the upstream notice is
included beside the bundle. The pinned revision and SHA-256 are recorded in
the adjacent `ORIGIN.json`.

## PythonKit 0.5.1

[`pvieito/PythonKit`](https://github.com/pvieito/PythonKit) is resolved by
Swift Package Manager and distributed under the Apache License 2.0. Its exact
version and revision are recorded in `Package.resolved`.
