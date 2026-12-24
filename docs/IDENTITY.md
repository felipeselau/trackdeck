# Name and icon

**Name.** `identity.env` holds the display name, bundle id and settings folder. `scripts/bundle.sh` writes them into the app, the other scripts read the same file, and `{app}` in the `.strings` files is filled at run time. Portuguese treats the name as masculine ("o Trackdeck"); a feminine name needs those articles changed. The Swift targets are also called Trackdeck, but nobody sees that.

- A new bundle id is a new app to macOS: grant Accessibility again and turn "Open at login" on again.
- A new settings folder starts empty. `SettingsMigration` copies the settings from the former folder once; update its `formerFolder`.

**Icon.** Change `AppIcon.current` in `Sources/Trackdeck/Artwork/AppIcon.swift`, then run `scripts/bundle.sh`, `scripts/icon.sh` and `scripts/bundle.sh` again. The three candidates and a sheet of sizes are in `docs/identity`, drawn by the code in `Sources/Trackdeck/Artwork`.

- `icon-a` (in use): the pad itself, a slider, two buttons and the canvas, in dark blue.
- `icon-b`: a finger on the surface.
- `icon-c`: a bank of faders.
