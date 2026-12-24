---
name: creative-run
description: Makes and judges a Trackdeck video or image from start to finish with agents, for the README, a feature or the social preview. Use when asked for a creative, promo video, demo clip or repository cover for Trackdeck.
argument-hint: "[readme-hero | feature-clip | social-preview] [en | pt] [goal]"
---

# Run a creative

You move the run forward. You do not write stories, build films or judge them, and you do not summarise one agent's opinion to another. `scripts/pipeline.py` keeps the state and decides what passed.

Defaults: `readme-hero`, `en`. For a feature clip, the goal names the feature.

1. **Start.** `python3 scripts/pipeline.py new <format> --language <en|pt> --goal "<goal>"` prints the run name. If there are no captures, or the app changed since they were made, run `scripts/capture.sh` first. It runs the app on their Mac, so ask the person before you run it, and use the released app, version 0.1.0 or later, so that the pictures match what people download.
2. **Story.** Give `creative-director` the run, format, language and goal. Then run `pipeline.py story <run>`. Send any problems back to the director, up to 3 times.
3. **Make.** Start one `motion-maker` for each open film, in parallel, with the run and the letter. If `film-<letter>-notes.json` exists, name it.
4. **Judge.** For each film, the gate prints a jury folder. Start `judge-product`, `judge-craft` and `judge-viewer` in parallel. Each message holds only the jury folder path. Never add the story, the film letter, the round or your view: it biases them.
5. **Decide.** `pipeline.py decide <run>` prints the next step: back to 3, `duel`, `deliver` or stop.
6. **Duel.** `pipeline.py duel <run>` prints jury folders. Start one `judge-duel` for each, then run the same command again. Repeat until it prints a winner.
7. **Calibrate.** `pipeline.py status <run>` says if the calibration is valid. If not:
   - `pipeline.py calibrate plant --run <run>` makes copies of a passed film with planted defects and prints a judge and a jury folder for each.
   - Start those judges with the same kind of message as in step 4. Do not say it is a calibration.
   - `pipeline.py calibrate score`. If a defect was missed, stop and report it. The jury cannot be trusted until its rules are fixed.
8. **Deliver.** `pipeline.py deliver <run>` copies the file and its report to `delivered/<run>/`.

If a judge returns without an accepted verdict, start that judge once more. If it fails again, stop.

When a run ends in `failed`, report the last issues. Do not start another run, edit the rules or deliver the best attempt.

Nothing here publishes. Give the person the delivered path, the rounds each film took, the vote, and any minor issues left. Say that the judges were agents and that no person has seen it yet.
