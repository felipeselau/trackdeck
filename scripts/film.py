import json
import subprocess
import sys
from pathlib import Path

GESTURES = ("slider", "button", "matched")
LEAD, TAIL, SLOWER = 0.3, 0.7, 2


def presses(frames):
    runs, start = [], None
    for index, frame in enumerate(frames):
        touched = frame.get("finger") is not None
        if touched and start is None:
            start = index
        if not touched and start is not None:
            runs.append((start, index))
            start = None
    return runs + ([(start, len(frames))] if start is not None else [])


def track(reel, press, first):
    begin, end = press
    step = max(1, reel["fps"] // 20)
    picks = sorted({*range(begin, end, step), end - 1})
    points = [{"t": round((index - first) / reel["fps"] * SLOWER, 3),
               "xPercent": round(reel["frames"][index]["finger"]["pixelX"] / reel["width"] * 100, 2),
               "yPercent": round(reel["frames"][index]["finger"]["pixelY"] / reel["height"] * 100, 2)} for index in picks]
    return {"press": points[0]["t"], "lift": round((end - first) / reel["fps"] * SLOWER, 3), "points": points}


def cut(folder, target):
    reel = json.loads((folder / "film.json").read_text(encoding="utf-8"))
    frames, fps = reel["frames"], reel["fps"]
    runs = presses(frames)
    if len(runs) < len(GESTURES):
        raise SystemExit(f"{folder.name} has {len(runs)} gestures. It needs {len(GESTURES)}: {', '.join(GESTURES)}.")
    label = folder.name.replace("full-", "", 1)
    for index, name in enumerate(GESTURES):
        before = runs[index - 1][1] if index else 0
        after = runs[index + 1][0] if index + 1 < len(runs) else len(frames)
        first = max(before, runs[index][0] - round(LEAD * fps))
        last = min(after, runs[index][1] + round(TAIL * fps))
        base = target / f"pad-film-{name}-{label}"
        command = ["ffmpeg", "-v", "error", "-y", "-framerate", str(fps / SLOWER), "-start_number", str(first), "-i", str(folder / "%04d.png"),
                   "-frames:v", str(last - first), "-c:v", "libvpx-vp9", "-pix_fmt", "yuva420p", "-crf", "14", "-b:v", "0", "-g", "15", "-row-mt", "1", "-cpu-used", "4", f"{base}.webm"]
        subprocess.run(command, check=True)
        for part, frame in (("start", first), ("press", (runs[index][0] + runs[index][1]) // 2), ("end", last - 1)):
            Path(f"{base}-{part}.png").write_bytes((folder / frames[frame]["file"]).read_bytes())
        note = {"seconds": round((last - first) / fps * SLOWER, 3), "speed": f"{SLOWER} times slower than real use",
                "width": reel["width"], "height": reel["height"], "finger": track(reel, runs[index], first)}
        Path(f"{base}.json").write_text(json.dumps(note, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    source, target = Path(sys.argv[1]), Path(sys.argv[2])
    folders = sorted(path.parent for path in source.glob("full-*/film.json"))
    if not folders:
        raise SystemExit("The app wrote no film.")
    for folder in folders:
        cut(folder, target)
