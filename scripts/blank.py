import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path


def is_blank(path):
    result = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-vf", "format=rgba,alphaextract", "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "gray", "-"],
                            capture_output=True)
    return result.returncode != 0 or not any(result.stdout)


def blanks(folder):
    pictures = sorted(folder.rglob("*.png"))
    if not pictures:
        raise SystemExit(f"{folder} has no pictures.")
    with ThreadPoolExecutor(4) as pool:
        return [path for path, blank in zip(pictures, pool.map(is_blank, pictures)) if blank]


if __name__ == "__main__":
    found = [path for folder in sys.argv[1:] for path in blanks(Path(folder))]
    if found:
        names = ", ".join(f"{path.parent.name}/{path.name}" for path in found[:5])
        raise SystemExit(f"{len(found)} pictures are transparent or damaged: {names}. The app draws nothing while the display is off. The old captures were kept.")
