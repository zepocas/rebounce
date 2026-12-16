# Audio Converter

Lightweight native macOS batch audio converter. Drop files or folders, pick a preset, convert.

- Primary engine: `/usr/bin/afconvert` (no dependencies).
- Optional fallback: a user-installed `ffmpeg` (Homebrew paths or `PATH`) for OGG/Opus/WMA input and MP3 output. It is never bundled.
- Default output is next to the source and never overwrites (`_converted` suffix on collision).

## Build

```sh
./scripts/bundle.sh --run    # builds build/AudioConverter.app (ad-hoc signed) and opens it
swift run core-checks        # unit + end-to-end checks for the core library
```

The app is intentionally **not sandboxed**: it spawns `afconvert`/`ffmpeg` and writes beside the source files.
No entitlements are needed. Gatekeeper will warn on first launch of an ad-hoc signed build (right-click, Open).

Requires macOS 14+, Swift 6 toolchain.
