# Trackdeck

Native macOS trackpad control pad. SwiftUI and Swift Package Manager; there is no Xcode on this Mac.

- `swift build` and `swift test` work with the Command Line Tools. `#Preview` does not: leave it out.
- `scripts/bundle.sh` builds and signs `dist/Trackdeck.app`.
- No code comments. No third-party dependencies.
- Module interfaces are in `docs/CONTRACT.md`. Vocabulary: pad, zone, slider, button, canvas, stroke, shape, layout.
- Minimum macOS is 14. Guard anything newer with `if #available`.
- Trackdeck is its own product. Never use ZincWolf's name, text, artwork or code in it.
- `openwiki/` describes behaviour, in Brazilian Portuguese. When you change what a page says, update that page in the same change with the `openwiki_*` tools: `openwiki_begin` in `update` mode, only the affected pages, then `openwiki_finish`. Cite the lines that hold the values. Never edit the pages or `.claims` by hand, and delete `.github/workflows/openwiki-update.yml` if OpenWiki creates it: it needs a paid key.
- Prices, competitors and launch plans never go in this repository.

<!-- OPENWIKI:START -->

## OpenWiki

@AGENTS.md

<!-- OPENWIKI:END -->
