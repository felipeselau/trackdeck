---
name: creative-motion
description: How to build a Trackdeck film in HyperFrames so that it passes the gate - real captures, finger marks, key cap, timing. Preloaded into motion-maker.
user-invocable: false
---

# Building the film

The gate checks files, not intentions. These rules are what it reads.

## Files

- `index.html` starts from the staged template. Keep `#root` and its `data-` attributes.
- Every image and clip comes from `assets/`, unchanged. Crop with CSS, never by making a new file.
- Text sits in the HTML, one approved line of copy in one element, letter for letter. No text from JavaScript or from CSS `content`. The only other texts allowed are `Trackdeck` and `⌘`.
- Nothing loads from the network except the pinned GSAP script in the template.

## HyperFrames

- Each scene is `<div class="clip" data-start="4" data-duration="6">` directly inside `#root`.
- One paused GSAP timeline in `window.__timelines["main"]`. Position every tween by absolute seconds, and use `fromTo`, so that any second can be drawn on its own.
- No `Date.now()`, `Math.random()`, timers or CSS transitions.
- `npx hyperframes docs gsap` and `npx hyperframes docs data-attributes` have the details.

## The pad

`pad-film-<gesture>-<look>-<language>.webm` is the real on-screen pad recorded frame by frame, with a transparent background and at half the real speed. The gestures are `slider`, `button` and `matched` (a drawn shape). Next to each clip, `stage` puts:

- `-start.png`, `-press.png` and `-end.png`: exact frames of that clip. Hold a scene on the start or end picture before and after the clip. Look at `-press.png` to see what reacts.
- a `.json` with the length in `seconds` and the finger's path.

```html
<video id="slide" src="assets/pad-film-slider-light-en.webm" data-start="4.5" data-duration="4" muted playsinline></video>
```

Put the clip and its pictures in one wrapper at the same size, and scale or move only the wrapper. The wrapper is a direct child of `#root` and has no `data-start`: a video inside a timed scene shows the wrong frames, and the check refuses it. Time the video itself, and show or hide the wrapper with opacity on the timeline. Copy stays in timed scenes. Do not change the speed of a clip.

`pad-full-*` are still pictures of single moments on a ground (`plain`, `page`, `night`, `photo`), with real glass over it. The clips show the glass as one flat colour. Do not mix the two kinds of pad in one film: use clips when the pad moves, and stills only in a piece without clips, such as the cover. `settings-*` captures are whole windows.

Show a capture at up to its pixel size. Above that it looks soft.

## The finger

A finger is a circle about 5 percent of the pad's width: white fill at 85 percent, 3 px ink outline at 60 percent. It lands with a 0.15 s scale from 1.4 to 1, and lifts by fading for 0.15 s.

For a clip, the finger comes from its `.json`. `press` and `lift` are seconds from the start of the clip, and `points` is the path, in percentages of the clip's picture. Inside the wrapper, make a carrier `div` that covers it completely (`position:absolute; inset:0`), and put the mark in the carrier's top left corner with a negative margin of half its size. Move the carrier with one `fromTo` per pair of points (`xPercent`, `yPercent`, `ease: "none"`, `immediateRender: false` after the first), and add the clip's `data-start` to every time. Animate opacity and scale on the mark itself. Never animate `left` or `top`: the check refuses it. The mark lands exactly at `press`, so start its landing 0.15 s earlier.

For a still, find the reacting zone in the picture and put the mark there. Coordinates are parts of the pad's face, from its top left: side sliders are the outer 12 percent of the width, the button row is the top 24 percent of the height, and the bottom slider is the lowest 16 percent.

The mark must stand out from the glass in a 390 px wide picture. The pad reacts after the finger touches, never before. Before the copy for the next gesture appears, the reading of the last one is gone: cut to the next clip's start picture first.

## The key

A key cap is a plain rounded rectangle with `⌘`, not glass. The copy beside it says it is the right one. Held, it shrinks to 95 percent and gets a dark edge, as in the app. It stays visible and held for as long as the pad is active, and goes back to rest in the release scene before the pad fades.

## Before the gate

Look at the snapshots as a stranger would: is the pad the first thing seen, can the copy be read in a 390 px wide picture, and is anything cropped, overlapping or left over from the scene before?
