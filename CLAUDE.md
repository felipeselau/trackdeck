# Trackdeck creatives

Videos and images for Trackdeck, made and judged by agents. Start with `/creative-run`.

- `product/` holds the facts, formats, checks and look. `captures/` holds real screens of the app. `runs/` is work in progress. `delivered/` is what passed.
- A person changes `product/`, `scripts/` or `.claude/`, in a session started with `TRACKDECK_MAINTAIN=1 claude`. Any change there makes the calibration invalid.
- Nothing is published from here.
- Tests: `python3 -m unittest discover tests`.
