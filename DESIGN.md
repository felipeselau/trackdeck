---
name: Trackdeck
description: A trackpad control pad for the Mac, built as a small Control Centre of Liquid Glass.
colors:
  sky-top: "#EAF7FA"
  sky-bottom: "#CFEBF0"
  sheet-far: "#D3F1EC"
  sheet-middle: "#C4F0DD"
  sheet-near: "#E6F6CF"
  sky-top-dark: "#0B2B38"
  sky-bottom-dark: "#0C2027"
  sheet-far-dark: "#134E54"
  sheet-middle-dark: "#176B66"
  sheet-near-dark: "#3C7A5C"
  icon-teal: "#12A594"
  icon-amber: "#FFB21E"
typography:
  display:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "28px"
    fontWeight: 700
  readout:
    fontFamily: "SF Pro Rounded (macOS system font)"
    fontSize: "32px"
    fontWeight: 600
  lead:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "14px"
    fontWeight: 400
  body:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "13px"
    fontWeight: 400
  caption:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "13px"
    fontWeight: 600
  zone:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "12px"
    fontWeight: 500
rounded:
  key: "11px"
  field-group: "12px"
  banner: "14px"
  tile: "14px"
  capsule: "999px"
spacing:
  line-gap: "6px"
  panel-gap: "14px"
  panel-side: "16px"
  stage: "24px"
  hud-margin: "28px"
---

# Design System: Trackdeck

## Overview

**Creative North Star: "A control desk on your trackpad"**

Hold a key and the trackpad becomes a small Control Centre in its own shape. Every zone is one piece of glass. The settings window shows the same pad at a larger size over a soft landscape, inside an ordinary Mac window: system sidebar, unified toolbar, trailing inspector, grouped form. The look comes from macOS, so it follows macOS.

**Key characteristics**

- One geometry, `ZoneMap`, draws the pad, reads the finger and names the parts for VoiceOver.
- Glass is the control layer. Lists, forms and text are content and stay plain.
- The accent colour belongs to the person, from System Settings.
- Nothing moves unless a state changed.

## Colors

Text, controls, selection and window backgrounds are system colours. The palette above is only the **backdrop** (three sweeping sheets under a sky) and the app icon.

- **Accent (system):** the slider under the finger, a fired button, a stroke, the selected zone, the chosen key.
- **Quiet level:** black at 17 percent in light, white at 17 percent in dark. It shows the level of a slider nobody is touching.
- **Pressed:** the same veil at 24 percent.
- **Red:** a stroke that was not recognised, and problems. **Orange or yellow:** a warning symbol, always beside primary text.

**The Accent Is Live Rule.** Accent means live, chosen or done. It never decorates.

## Typography

System font only, so sizes and weights match the controls beside them. The readout uses the rounded design with fixed-width digits, so numbers do not shake. A button row shows all of its names at 12 or 11 points, or none: a name never breaks inside a word.

## Layout

- Settings: sidebar 190 to 260, inspector 270 to 360, the pad centred and at most 760 wide. Smallest window 980 by 600.
- Columns report no minimum height (`columnHeight()`). Without this, wrapped text makes the split view taller than its window.
- On screen: the pad is 324 wide in the ratio of the real trackpad; the one-line style is 300 by 56. Both have a clear margin of 28 for the shadow, and sit 32 above the bottom of the screen or beside the pointer.
- First run: words on the left, the pad on the backdrop at the right.

## Elevation & Depth

`Theme/Glass.swift` is the only file that checks for macOS 26.

- `GlassGroup` is one `GlassEffectContainer` per pad. `.glass(_:in:)` gives a piece regular glass, or accent-tinted glass for a fired button.
- A hairline of black at 10 percent keeps pieces visible on white pages in light. Increase Contrast makes it solid.
- macOS 14 and 15 use a material with a light rim and a soft shadow. Reduce Transparency and Increase Contrast make that solid.
- The backdrop continues under the sidebar and the inspector, so their glass has something to show.

**The One Layer Rule.** Never glass on glass. A glass piece holds symbols, text, a level or a stroke.

## Shapes

Sliders and buttons are capsules. The canvas corner is half a slider's width, so it follows the slider ends beside it. Zones that are off are dashed outlines, never only paler. A selected piece has a 3 point accent ring just outside its edge. Corners are continuous.

## Components

- **Slider:** fills from the bottom or the left. Controls without a level show a short marker that follows the finger.
- **Button:** shrinks to 92 percent under the finger; turns accent with a check mark when it fires.
- **Canvas:** shows taught shapes faintly, then the stroke, then the result. While a slider or button is in use it shows the value and the name.
- **One line:** symbol or small stroke, title, value, level bar, in one glass capsule.
- **Backdrop:** settings stage, teaching, first run, thumbnails. A plain window colour in Increase Contrast.
- **Banner:** plain background, coloured symbol, primary text, buttons at the right.
- **Undo capsule:** glass, for eight seconds after a deletion.
- **Key caps:** content, not glass. Accent means chosen; a dark edge and a small shrink mean held.
- **Icon:** the pad seen from above: slider, two buttons, canvas. The menu bar icon is the same drawing as a template, outlined when the pad is not ready.

**Motion.** The on-screen pad appears at once and grows from 94 to 100 percent in 0.18 s, animated by the window server. It fades out in 0.12 s, after 0.7 s if there is a result to read. A button reacts in 0.16 s. Reduce Motion removes growth and shrinking.

## Do's and Don'ts

- **Do** draw every pad from `ZoneMap`.
- **Do** judge glass only in captures of windows on screen (`--snapshot`). A cached view does not contain it.
- **Do** keep values that change with every touch inside the smallest view that shows them. Reading them higher up redraws all the glass.
- **Do** skip glass when there is no room for it. A glass shape without size crashes SwiftUI on macOS 26.
- **Don't** animate glass frames from SwiftUI in the on-screen pad: it raised the processor use by about half.
- **Don't** put glass on lists, forms, banners or key caps.
- **Don't** use a dark panel with a neon or red accent, a purple gradient, or a looped line as a logo. Those belong to the reference product.
