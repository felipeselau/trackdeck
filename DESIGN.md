---
name: Orla
description: A trackpad control pad for the Mac, drawn as a marked sheet of ice.
colors:
  ground: "#D6E3EA"
  ground-dark: "#0E1B26"
  sidebar: "#C4D6E1"
  sidebar-dark: "#0A151E"
  panel: "#E8F1F5"
  panel-dark: "#142533"
  sheet: "#F8FCFE"
  sheet-dark: "#1C3345"
  ink: "#0E2438"
  ink-dark: "#E8F2F7"
  soft-ink: "#3C566A"
  soft-ink-dark: "#A3BBCA"
  line: "#1E50C8"
  line-dark: "#7FB0FF"
  on-line: "#FFFFFF"
  on-line-dark: "#08131C"
  control: "#1E50C8"
  control-dark: "#3672DC"
  live: "#FFC21A"
  live-dark: "#FFCB3D"
  on-live: "#1B1500"
  on-live-dark: "#1B1500"
  alert: "#B9112D"
  alert-dark: "#FF8291"
  hairline: "#A9C1CF"
  hairline-dark: "#2C475A"
typography:
  display:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "26px"
    fontWeight: 600
  headline:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "20px"
    fontWeight: 600
  title:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "15px"
    fontWeight: 600
  lead:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "14px"
    fontWeight: 400
  caption:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "14px"
    fontWeight: 600
  section:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "13px"
    fontWeight: 600
  body:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "13px"
    fontWeight: 400
  zone:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "13px"
    fontWeight: 500
  note:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "12px"
    fontWeight: 400
  label:
    fontFamily: "SF Pro (macOS system font)"
    fontSize: "11px"
    fontWeight: 600
rounded:
  check: "4px"
  row: "6px"
  key: "7px"
  box: "8px"
  float: "10px"
  indicator-line: "14px"
  indicator-pad: "20px"
spacing:
  hair: "2px"
  tight: "6px"
  inline: "8px"
  row: "12px"
  group: "16px"
  panel: "20px"
  pane: "24px"
  section: "28px"
  title-bar: "36px"
components:
  sidebar-row:
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.row}"
    padding: "0 8px"
    height: "30px"
  sidebar-row-selected:
    backgroundColor: "{colors.line}"
    textColor: "{colors.on-line}"
  picker-row:
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.row}"
    padding: "0 8px"
    height: "28px"
  picker-row-selected:
    backgroundColor: "{colors.line}"
    textColor: "{colors.on-line}"
  sheet-box:
    backgroundColor: "{colors.sheet}"
    rounded: "{rounded.box}"
  field:
    backgroundColor: "{colors.sheet}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.row}"
    padding: "0 8px"
    height: "28px"
  checkbox:
    backgroundColor: "{colors.sheet}"
    rounded: "{rounded.check}"
    size: "16px"
  checkbox-on:
    backgroundColor: "{colors.control}"
    textColor: "#FFFFFF"
  key-cap:
    backgroundColor: "{colors.sheet}"
    textColor: "{colors.ink}"
    rounded: "{rounded.key}"
    height: "44px"
  key-cap-selected:
    backgroundColor: "{colors.line}"
    textColor: "{colors.on-line}"
  key-cap-held:
    backgroundColor: "{colors.live}"
    textColor: "{colors.on-live}"
  pad-zone:
    backgroundColor: "{colors.sheet}"
    textColor: "{colors.ink}"
    typography: "{typography.zone}"
  pad-zone-selected:
    backgroundColor: "{colors.line}"
    textColor: "{colors.on-line}"
  pad-zone-live:
    backgroundColor: "{colors.live}"
    textColor: "{colors.on-live}"
  indicator-pad:
    backgroundColor: "{colors.ground}"
    textColor: "{colors.ink}"
    typography: "{typography.caption}"
    rounded: "{rounded.indicator-pad}"
    padding: "16px"
    width: "300px"
  indicator-line:
    backgroundColor: "{colors.ground}"
    textColor: "{colors.ink}"
    typography: "{typography.caption}"
    rounded: "{rounded.indicator-line}"
    padding: "0 16px"
    width: "340px"
    height: "60px"
---

# Design System: Orla

## Overview

**Creative North Star: "Compulsory Figures on Ice"**

The trackpad is a sheet of ice. A pale sheet lies on a blue-grey surround, divided by painted cobalt lines. A finger leaves a mark, the mark is read, and the sheet clears. Shapes are taught as skaters practised compulsory figures: the same figure traced three times, one over another, with the earlier tracings still visible.

The drawing of the pad carries the identity. Around it, the app is a native Mac tool: system type, SF Symbols, standard buttons, menus and switches, in flat tonal panes separated by hairlines. Light and dark follow the system, and every color has a separate value for Increase Contrast.

The system rejects a dark glass panel with a neon accent, and a plain settings form with no picture of the trackpad.

**Key Characteristics:**
- One pad drawing, generated from the geometry that reads the finger, used in settings, first run and the on-screen pad.
- Cobalt draws the lines and marks what is chosen; yellow marks what is happening now.
- State is carried by fill, texture, dash or symbol as well as color.
- Overlaid tracings are the signature image.
- Flat panes, one-point hairlines, almost no shadow, almost no motion.

## Colors

Cold blue-whites and navy, with one structural blue, one live yellow and one problem red. The source of truth is `Sources/Orla/Theme/Ice.swift`; names ending in `-dark` are the dark-appearance values of the same token. Component tokens cite the light value and switch with it.

### Primary
- **Painted Cobalt** (`line`, #1E50C8 / #7FB0FF): zone lines, the pad outline, tracings, and the solid fill of anything selected. Text on it uses `on-line` (#FFFFFF / #08131C).
- **Control Cobalt** (`control`, #1E50C8 / #3672DC): tint for native controls and the checkbox. In dark it is deeper than `line`, because native controls keep white content.

### Secondary
- **Kick-plate Yellow** (`live`, #FFC21A / #FFCB3D): a finger or key is acting now. Text on it uses `on-live` (#1B1500).

### Tertiary
- **Line Red** (`alert`, #B9112D / #FF8291): a shape that was not recognised, or a problem that needs attention.

### Neutral
- **Ice Sheet** (`sheet`, #F8FCFE / #1C3345): the pad face, lists, fields and key caps.
- **Rink Surround** (`ground`, #D6E3EA / #0E1B26): the window and the on-screen pad's backing.
- **Side Boards** (`sidebar`, #C4D6E1 / #0A151E): the sidebar only, the deepest tone.
- **Choice Panel** (`panel`, #E8F1F5 / #142533): the right column, status banner and first-run footer.
- **Navy Ink** (`ink`, #0E2438 / #E8F2F7): primary text and symbols.
- **Soft Ink** (`soft-ink`, #3C566A / #A3BBCA): explanations, group headings, off zones.
- **Hairline** (`hairline`, #A9C1CF / #2C475A): one-point pane dividers and box borders.

### Named Rules

**The Yellow Is Now Rule.** Yellow means input in progress. A completed button or matched shape turns cobalt. The only exceptions are pictures of the live state: the app icon and the One line preview in General.

**The Second Signal Rule.** No state depends on color alone. Off zones are hatched and dashed, a failed stroke is dotted, a selected list choice has a checkmark, and a level is a length.

**The Four Values Rule.** Every new color needs light, dark, light-contrast and dark-contrast values, added to `Ice`.

## Typography

**Display, Body and Label Font:** the macOS system font (SF Pro), through `.system(size:weight:)`.

One family in a compact ramp. Weight, not size, separates a heading from its content. Line height and tracking are the system defaults, except first-run text, which adds 3 pt of line spacing. Sizes are fixed points, written as `px` in the frontmatter.

### Hierarchy
- **Display** (600, 26): first-run questions and statements only.
- **Headline** (600, 20): the title of a settings page.
- **Title** (600, 15): the title of the right column.
- **Lead** (400, 14): first-run explanation.
- **Caption** (600, 14): the line in the on-screen pad that says what is happening.
- **Section** (600, 13): a group heading inside a page or form.
- **Body** (400, 13): rows, fields and control labels.
- **Zone** (500, 13): names on sliders. Button names use 12, or 11 if needed. The whole row shares one size, and shows symbols alone if any name does not fit.
- **Note** (400, 12): soft-ink help text under a title or control. At 600 it heads the sidebar list.
- **Label** (600, 11): group headings inside the action list. At 400 it names a shape on the pad.

### Named Rules

**The Steady Figures Rule.** Changing numbers use monospaced digits, so a level reading does not shift.

## Layout

Settings opens at 1120 by 700, with a 980 by 600 minimum. It has three panes: a 212 pt sidebar, a flexible middle and a 300 pt right column, divided by one-point hairlines. The pad fills the middle up to 720 pt and is about 558 pt wide at the opening size. General uses one left-aligned column up to 640 pt.

Content starts 36 pt from the top, below a transparent title bar. Pane insets are 24 in the middle, 20 in the right column and 10 in the sidebar. Vertical gaps are 28 between General groups, 20 between major blocks, 16 between panel groups, 12 inside a group, and 2 between list rows. Rows and inline items use 6, 8 and 12.

First run is 880 by 500 with 36 pt side insets, a text column up to 300 pt beside the pad, and a 68 pt footer. The key step has no pad and uses the full width.

### Named Rules

**The One Geometry Rule.** Every pad drawing takes its zones from `ZoneMap`: side sliders are 12% of the width, the bottom slider is 16% of the height, the button row is 24% of the height, and the canvas is the rest. Never position a zone by eye.

**The Fixed Places Rule.** Zones stay in place when state changes. Only their fill, label or stroke changes.

## Elevation & Depth

Depth comes from tone. In both appearances the order from deepest to nearest is sidebar, ground, panel, sheet. Hairlines finish the edges.

### Shadow Vocabulary
- **Undo bar** (black at 18%, radius 12, y 5): the only shadow drawn by the interface.
- **On-screen pad** (the macOS window shadow): separates it from the app behind.

### Named Rules

**The Floating Only Rule.** Only something that floats over other content gets a shadow. Panes, boxes, rows and the pad stay flat.

The on-screen pad's backing is the ground color at 94%, and solid under Reduce Transparency or Increase Contrast. It has no blur.

## Shapes

Corners are continuous and grow with the object: 4 for a checkbox, 6 for rows and fields, 7 for key caps, 8 for boxes, 10 for floating bars and preview cards, 14 and 20 for the two on-screen forms. The pad's own radius is 4.5% of its width, so it looks like the same trackpad at any size. Zones inside it have square corners and are clipped by the outline.

Painted lines are 2.5 pt on a large pad and 1.5 pt on a pad 320 pt wide or less. Slider ticks are 1 pt, cobalt at 55%, with every fourth tick longer. An off zone has a 1.5 pt cobalt dash (6 on, 5 off), inset 5 pt, around 1 pt diagonal hatching every 8 pt.

Strokes have round caps and joins. A live stroke is a dark line inside a yellow band three times as wide. A stroke that was not recognised is a red dotted line.

## Components

### Pad (signature)
The user's trackpad, drawn flat. The same view serves settings with names, and the on-screen pad with symbols only.
- **On:** sheet fill, cobalt lines, ink label. Sliders show ticks along their inner edge.
- **Hover:** cobalt at 10%.
- **Selected:** solid cobalt with `on-line` content. The canvas takes a 9% wash and a heavier inset line, so its shapes stay readable.
- **Live:** a button fills yellow. A slider has a 25% yellow wash with solid yellow up to its level; with no level to report, a yellow block follows the finger.
- **Off:** hatching, dashes and soft-ink text. In settings, an off slider invites with a plus sign and "Add a slider".
- **Focus:** a 3 pt system focus ring, 5 pt outside the outline. Arrow keys move between zones.

### Tracings (signature)
A taught shape is drawn as all of its samples overlaid: earlier ones at 38%, the last one solid, with a dot at the start point. They appear on the canvas, in the shape list, while teaching and when a shape is matched. While teaching, every sample is shown at 42% so none looks like the correct one.

### Rows
Quiet until touched. Sidebar rows are 30 pt high and picker rows 28, with a 6 pt radius. Hover is cobalt at 10%, press is 24%, and selected is solid cobalt with `on-line` text. The current choice in a picker also has a checkmark.

### Buttons
Native macOS buttons. The main action is the default button tinted `control`; the rest are untinted. A button carries a verb, such as "Save Shape" or "Add Button". Disabled uses the system appearance.

### Sheet boxes
The container for lists and small content: sheet fill, 8 pt radius, hairline border, no shadow. List content is inset 6 pt.

### Fields and checkboxes
Fields are 28 pt high with a 6 pt radius and a hairline that becomes a 2 pt cobalt line on focus. Checkboxes are 16 pt squares with a 1.25 pt soft-ink border; on, they fill with `control` and show a white checkmark. Disabled is 50% opacity.

### Key caps
A drawing of the modifier keys, 44 pt high. Sheet fill at rest, cobalt when chosen, yellow while the real key is held.

### On-screen pad
Two forms: the whole pad (300 pt wide) and one line (340 by 60). Both have a caption line with a symbol, a name and a value. The one-line form shows a 38 by 34 chip, yellow while acting and cobalt with a checkmark when done, and a 7 pt level bar.

It appears at once. After an outcome it stays for 700 ms, then fades in 120 ms; with Reduce Motion it disappears without the fade.

### Notes, banners and undo
A note is a symbol and 12 pt text, red only for a problem. A status banner sits above the page on the panel tone, with its action at the right. Deleting something shows an Undo bar at the bottom of the window for 8 seconds.

## Do's and Don'ts

### Do:
- **Do** take every color from `Ice`, and give any new one four values.
- **Do** draw every pad with `PadFace` or `PadGeometry`, so the picture and the finger agree.
- **Do** pair each state color with a second signal: hatching, dash, checkmark, symbol or length.
- **Do** use native buttons, menus, pickers and switches, tinted with `control` where they carry the accent.
- **Do** offer a way back after a deletion.
- **Do** check labels in English and Brazilian Portuguese at the 980 by 600 minimum.

### Don't:
- **Don't** use yellow for decoration, selection, warnings or completed actions.
- **Don't** show an off zone only by making it paler.
- **Don't** use `line` as the tint of a native control in dark; its white content would be hard to read. Use `control`.
- **Don't** add shadows to panes, boxes, rows or the pad.
- **Don't** put the on-screen pad on blurred glass or give it a glow.
- **Don't** animate the on-screen pad's arrival. It must be there when the key goes down.
