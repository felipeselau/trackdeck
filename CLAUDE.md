# Trackdeck

Native macOS trackpad control pad. SwiftUI and Swift Package Manager; there is no Xcode on this Mac.

- `swift build` and `swift test` work with the Command Line Tools. `#Preview` does not: leave it out.
- `scripts/bundle.sh` builds and signs `dist/Trackdeck.app`.
- No code comments. No third-party dependencies.
- Module interfaces are in `docs/CONTRACT.md`. Vocabulary: pad, zone, slider, button, canvas, stroke, shape, layout.
- Minimum macOS is 14. Guard anything newer with `if #available`.
- Trackdeck is its own product. Never use ZincWolf's name, text, artwork or code in it.
