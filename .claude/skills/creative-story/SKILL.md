---
name: creative-story
description: Rules and file format for the story of a Trackdeck film or still, before anything is animated. Preloaded into creative-director.
user-invocable: false
---

# Writing the story

Read `product/facts.json`, `product/formats.json`, `product/style.md` and `captures/manifest.json` first.

## What works

- The scene that teaches the hold names the key as `key` in `facts.json` does. Only the right ⌘ works, so a plain ⌘ misleads.
- The first scene shows the product reacting to a finger. No logo, title card or question before it.
- One scene teaches one thing: cause on the pad, effect on the pad.
- The film makes sense without sound. The words name what the picture shows and add nothing it does not.
- Copy is a short plain sentence, eight words or fewer. The viewer needs 0.8 s plus 0.4 s for each word.
- The last scene is the release: the key goes up and the normal trackpad is back. The name Trackdeck appears here, large, as soon as the pad fades. In a README film this scene takes 4 s or less.
- Hand and Mac are never drawn. A finger is a round mark on the pad, and the key is a key cap.

## File

```json
{
  "language": "en",
  "angle": "the idea in one sentence",
  "scenes": [
    {
      "id": "hold",
      "start": 0,
      "end": 4,
      "learn": "what the viewer now understands",
      "copy": ["Hold right ⌘."],
      "claims": ["hold"],
      "captures": ["screens/pad-film-slider-light-en.webm"],
      "motion": "what moves, in what order, and why"
    }
  ]
}
```

- Scenes follow each other without a gap, from 0.
- `claims` are keys of `claims` in `facts.json`. A claim with evidence needs a matching capture in the same scene. The format lists the claims that must appear.
- `captures` are keys of `files` in the manifest. For a pad that moves, name the clip, `pad-film-<gesture>-<look>-<language>.webm`; its first, middle and last pictures come with it. Open its `-press.png` to see what it shows, and read `seconds` in its `.json`: the scene must be at least that long. Do not mix clips with `pad-full-*` stills in one film. Use one language and one appearance (light or dark) in the whole film.
- `copy` is the only text allowed on screen besides the name and text inside captures. Do not use numbers, exclamation marks, comparisons or praise.
- For a still, use one scene from 0 to 1.
