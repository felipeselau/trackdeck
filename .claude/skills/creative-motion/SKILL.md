---
name: creative-motion
description: How to build a Trackdeck film in HyperFrames so that it passes the gate - real captures, finger marks, key cap, timing. Preloaded into motion-maker.
user-invocable: false
---

# Building the film

The gate checks files, not intentions. These rules are what it reads.

## Files

- `index.html` starts from the staged template. Keep `#root` and its `data-` attributes.
- Every image comes from `assets/`, unchanged. Crop with CSS, never by making a new file.
- Text sits in the HTML, one approved line of copy in one element, letter for letter. No text from JavaScript or from CSS `content`. The only other texts allowed are `Trackdeck` and `⌘`.
- Nothing loads from the network except the pinned GSAP script in the template.

## HyperFrames

- Each scene is `<div class="clip" data-start="4" data-duration="6">` directly inside `#root`.
- One paused GSAP timeline in `window.__timelines["main"]`. Position every tween by absolute seconds, and use `fromTo`, so that any second can be drawn on its own.
- No `Date.now()`, `Math.random()`, timers or CSS transitions.
- `npx hyperframes docs gsap` and `npx hyperframes docs data-attributes` have the details.

## The pad

`pad-full-*` captures are the on-screen pad on a ground (`plain`, `page` and others), not transparent. They show separate moments: `idle`, `slider`, `button`, `fired`, `stroke`, `matched`. Use one ground in the whole film, crop to the pad with rounded corners, or let the ground run into the film's background. Stack the moments a scene needs at the same place and size, and switch between them with a 0.1 s cross-fade at the moment of contact or lift. `settings-*` captures are whole windows and are sharper when the pad must be large.

Show a capture at up to 1.8 times its pixel size. Above that it looks soft.

## The finger

A finger is a circle about 5 percent of the pad's width: soft white fill, 2 px ink outline at 40 percent. It lands with a 0.15 s scale from 1.4 to 1, and lifts by fading for 0.15 s.

Find the reacting zone in the capture itself and place the mark there. Coordinates are parts of the pad's face, from its top left: side sliders are the outer 12 percent of the width, the button row is the top 24 percent of the height, and the bottom slider is the lowest 16 percent. When the capture already draws the finger's position or stroke, put the mark exactly on it.

The mark must stand out from the glass in a 390 px wide picture, and must not hide the symbol it presses: rest it on the lower part of a button.

The pad reacts after the finger touches, never before. When the next gesture starts, the reading of the last one is gone.

## The key

A key cap is a plain rounded rectangle with `⌘`, not glass. Held, it shrinks to 95 percent and gets a dark edge, as in the app. It stays visible and held for as long as the pad is active, and goes back to rest in the release scene before the pad fades.

## Before the gate

Look at the snapshots as a stranger would: is the pad the first thing seen, can the copy be read in a 390 px wide picture, and is anything cropped, overlapping or left over from the scene before?
