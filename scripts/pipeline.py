import argparse
import contextlib
import fcntl
import fnmatch
import hashlib
import html.parser
import json
import os
import random
import re
import secrets
import shutil
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from verdicts import ROOT, digest, load, sealed

RUNS, CAPTURES, PRODUCT = ROOT / "runs", ROOT / "captures", ROOT / "product"
JUDGES = ("judge-product", "judge-craft", "judge-viewer")
MAX_ROUNDS = 3
WORDS_PER_SECOND = 2.5
HYPERFRAMES = os.environ.get("HYPERFRAMES_BIN", "npx --yes hyperframes@0.10.68").split()
TEXT_SETTERS = re.compile(r"textContent|innerText|innerHTML|insertAdjacent|document\.write|createTextNode|\bcontent\s*:\s*[\"'][^\"']+[\"']")
SCRIPT_CDN = re.compile(r"^https://cdn\.jsdelivr\.net/npm/gsap@[\d.]+/dist/[\w.]+\.js$")


def fail(message):
    print(message, file=sys.stderr)
    sys.exit(1)


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    temporary.replace(path)


def state_of(run):
    path = RUNS / run / "state.json"
    if not path.exists():
        fail(f"No run named {run}.")
    return load(path)


def keep(run, state):
    save(RUNS / run / "state.json", state)


@contextlib.contextmanager
def held(run):
    with open(RUNS / run / ".lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def run_tool(command, **options):
    return subprocess.run(command, capture_output=True, text=True, **options)


def rules_hash():
    total = hashlib.sha256()
    for pattern in (".claude/agents/*.md", ".claude/skills/*/SKILL.md", ".claude/hooks/*.py", "product/*.json", "product/*.md", "scripts/*.py"):
        for path in sorted(ROOT.glob(pattern)):
            total.update(path.relative_to(ROOT).as_posix().encode() + path.read_bytes())
    return total.hexdigest()


def manifest():
    path = CAPTURES / "manifest.json"
    if not path.exists():
        fail("There are no captures. Run scripts/capture.sh on the Mac.")
    return load(path)


def tidy(text):
    return re.sub(r"\s+", " ", text).strip()


class Page(html.parser.HTMLParser):
    def __init__(self):
        super().__init__()
        self.texts, self.links, self.scripts, self.skip = [], [], [], None

    def handle_starttag(self, tag, attributes):
        values = dict(attributes)
        if tag in ("script", "style", "title"):
            self.skip = tag
        for name in ("src", "href", "poster", "data-composition-src", "xlink:href"):
            if values.get(name):
                (self.scripts if tag == "script" else self.links).append(values[name])
        if values.get("style"):
            self.links += css_links(values["style"])
        for name in ("alt", "aria-label", "title"):
            if values.get(name):
                self.texts.append(("attribute", tidy(values[name])))

    def handle_endtag(self, tag):
        if tag == self.skip:
            self.skip = None

    def handle_data(self, data):
        if self.skip is None and tidy(data):
            self.texts.append(("text", tidy(data)))


def css_links(text):
    return [link.strip("'\" ") for link in re.findall(r"url\(([^)]+)\)", text)]


def story_problems(story, form):
    facts, known = load(PRODUCT / "facts.json"), manifest()["files"]
    out, clock, claimed = [], 0.0, set()
    scenes = story.get("scenes") or []
    if not scenes:
        return ["The story has no scenes."]
    if story.get("language") not in ("en", "pt"):
        out.append('"language" must be "en" or "pt".')
    for index, scene in enumerate(scenes):
        name = f"scenes[{index}]"
        start, end = scene.get("start"), scene.get("end")
        if not all(isinstance(value, (int, float)) for value in (start, end)) or end <= start:
            out.append(f"{name} needs start and end in seconds.")
            continue
        if abs(start - clock) > 0.01:
            out.append(f"{name} starts at {start}, but the previous scene ends at {clock}.")
        clock = end
        if not scene.get("learn"):
            out.append(f"{name}.learn must say what the viewer understands here.")
        copy = scene.get("copy") or []
        words = sum(len(line.split()) for line in copy)
        if form["kind"] == "video" and words and end - start < words / WORDS_PER_SECOND + 0.8:
            out.append(f"{name} has {words} words in {end - start:g} s. It needs {words / WORDS_PER_SECOND + 0.8:.1f} s or less text.")
        for line in copy:
            low = f" {line.lower()} "
            out += [f'{name} uses the banned word "{word}".' for word in facts["banned_words"] if re.search(rf"(?<!\w){re.escape(word)}(?!\w)", low)]
            if "!" in line:
                out.append(f"{name} has an exclamation mark.")
            if re.search(r"\d", line):
                out.append(f'{name} has a number in its copy: "{line}". Numbers are not in the allowed facts.')
        shown = scene.get("captures") or []
        out += [f"{name} uses {item}, which is not a capture." for item in shown if item not in known]
        for claim in scene.get("claims") or []:
            if claim not in facts["claims"]:
                out.append(f'{name} makes the claim "{claim}", which is not in facts.json.')
                continue
            claimed.add(claim)
            patterns = facts["claims"][claim]["evidence"]
            if patterns and not any(fnmatch.fnmatch(Path(item).name, f"{pattern}*") for item in shown for pattern in patterns):
                out.append(f'{name} claims "{claim}" without showing one of: {", ".join(patterns)}.')
    if not form["min_s"] <= clock <= form["max_s"]:
        out.append(f"The piece lasts {clock:g} s. This format takes {form['min_s']} to {form['max_s']} s.")
    key = facts["key"].get(story.get("language"), "")
    if "hold" in claimed and not any(key in line.lower() for scene in scenes for line in scene.get("copy") or []):
        out.append(f'The copy must say which key to hold: "{key}". The other one does nothing.')
    last = scenes[-1]
    if "last_scene_max_s" in form and clock - (last.get("start") or 0) > form["last_scene_max_s"]:
        out.append(f"The last scene is longer than {form['last_scene_max_s']} s.")
    if missing := set(form["required_claims"]) - claimed:
        out.append(f"These required claims are missing: {', '.join(sorted(missing))}.")
    if form["kind"] == "video" and not (scenes[0].get("claims") and scenes[0].get("captures")):
        out.append("The first scene must already show the product doing something.")
    return out


def film_problems(folder, story):
    out, known = [], manifest()["files"]
    allowed_hashes = {item["sha256"] for item in known.values()}
    allowed_hashes |= {digest(path) for path in (PRODUCT / "brand").glob("**/*") if path.is_file()}
    copy = {tidy(line) for scene in story["scenes"] for line in scene.get("copy") or []}
    names = {"Trackdeck", "⌘"}
    seen = set()
    for path in sorted(folder.rglob("*")):
        relative = path.relative_to(folder)
        if not path.is_file() or relative.parts[0] in (".hyperframes", "renders", "node_modules"):
            continue
        if path.is_symlink():
            out.append(f"{relative} is a link.")
            continue
        if path.suffix.lower() not in (".html", ".css", ".js", ".mjs", ".json", ".md", ".txt"):
            if digest(path) not in allowed_hashes:
                out.append(f"{relative} is not a capture or a brand file. Images and media must come from `pipeline.py stage`.")
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        if path.suffix in (".html", ".css", ".js", ".mjs") and (hit := TEXT_SETTERS.search(text)):
            out.append(f"{relative} puts text on screen from code ({hit.group(0)[:40]}). Write text in the HTML, so it can be checked.")
        links = css_links(text) if path.suffix in (".css", ".html") else []
        if path.suffix == ".html":
            page = Page()
            page.feed(text)
            links += page.links
            for script in page.scripts:
                if script.startswith("http") and not SCRIPT_CDN.match(script):
                    out.append(f"{relative} loads a script from {script}.")
            for kind, value in page.texts:
                seen.add(value)
                if kind == "text" and value not in copy | names:
                    out.append(f'{relative} shows "{value[:80]}", which is not in the approved copy. Keep each line of copy whole, in one element.')
        for link in links:
            if link.startswith(("data:", "http:", "https:", "//", "file:")):
                out.append(f"{relative} uses {link[:60]}. Only local files are allowed.")
    out += [f'The approved line "{line}" is not in the film.' for line in sorted(copy - seen)]
    return out


def probe(path):
    result = run_tool(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", str(path)])
    return json.loads(result.stdout or "{}")


def picture_problems(path, form, story):
    info, out = probe(path), []
    stream = next((item for item in info.get("streams", []) if item["codec_type"] == "video"), None)
    if stream is None:
        return ["The render has no picture."]
    if (stream["width"], stream["height"]) != (form["width"], form["height"]):
        out.append(f"The size is {stream['width']}x{stream['height']}. It must be {form['width']}x{form['height']}.")
    if (size := path.stat().st_size) > form["max_bytes"]:
        out.append(f"The file has {size} bytes. The limit is {form['max_bytes']}.")
    if form["kind"] == "still":
        return out
    if stream["codec_name"] != "h264" or stream.get("pix_fmt") != "yuv420p":
        out.append(f"The codec is {stream['codec_name']} {stream.get('pix_fmt')}. It must be h264 yuv420p.")
    top, bottom = map(int, stream["avg_frame_rate"].split("/"))
    if abs(top / max(bottom, 1) - form["fps"]) > 0.1:
        out.append(f"The frame rate is {stream['avg_frame_rate']}. It must be {form['fps']}.")
    length, planned = float(info["format"]["duration"]), story["scenes"][-1]["end"]
    if abs(length - planned) > 0.2:
        out.append(f"The film lasts {length:.2f} s and the story {planned:g} s.")
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-vf", "scale=16:9:flags=area,format=gray", "-f", "rawvideo", "-"], capture_output=True).stdout
    means = [sum(raw[start:start + 144]) / 144 for start in range(0, len(raw) - 143, 144)]
    spans = [max(raw[start:start + 144]) - min(raw[start:start + 144]) for start in range(0, len(raw) - 143, 144)]
    blank = longest = 0
    for span in spans:
        blank = blank + 1 if span < 3 else 0
        longest = max(longest, blank)
    if longest > form["fps"] * 0.6:
        out.append(f"The picture is empty for {longest / form['fps']:.1f} s.")
    turns, last, direction = [], means[0] if means else 0, 0
    for index, value in enumerate(means):
        if abs(value - last) >= 25:
            now = 1 if value > last else -1
            if now != direction:
                turns.append(index)
            direction, last = now, value
        elif direction * (value - last) > 0:
            last = value
    if any(later - first < form["fps"] for first, later in zip(turns, turns[6:])):
        out.append("The picture flashes more than three times in one second.")
    frozen = run_tool(["ffmpeg", "-v", "info", "-i", str(path), "-vf", "freezedetect=n=-60dB:d=4", "-f", "null", "-"]).stderr
    if hits := re.findall(r"freeze_duration: ([\d.]+)", frozen):
        out.append(f"Nothing moves for {max(map(float, hits)):.1f} s.")
    elif "freeze_start" in frozen:
        out.append("Nothing moves for the last 4 s or more.")
    return out


def check_errors(output):
    try:
        report = json.loads(output)
    except ValueError:
        return []
    findings = [item for part in report.values() if isinstance(part, dict) for item in part.get("findings") or []]
    return [f"{item.get('code')} at {item.get('time', 0)} s, {item.get('selector')}: {item.get('message')} Fix: {item.get('fixHint', 'see the message')}"
            for item in findings if item.get("severity") == "error"][:12]


def film_hash(folder):
    total = hashlib.sha256()
    for path in sorted(folder.rglob("*")):
        relative = path.relative_to(folder)
        if path.is_file() and relative.parts[0] not in (".hyperframes", "renders", "node_modules"):
            total.update(relative.as_posix().encode() + path.read_bytes())
    return total.hexdigest()


def render(folder, target, form):
    target.parent.mkdir(parents=True, exist_ok=True)
    if form["kind"] == "still":
        shots = target.parent / "still"
        result = run_tool([*HYPERFRAMES, "snapshot", str(folder), "--at", "0", "--no-end", "-o", str(shots)], timeout=600)
        found = sorted(path for path in shots.glob("*.png") if "sheet" not in path.name) if shots.exists() else []
        if found:
            shutil.copy(found[0], target)
    else:
        result = run_tool([*HYPERFRAMES, "render", str(folder), "-o", str(target), "--fps", str(form["fps"]), "--quality", "looks",
                           "--video-frame-format", "png", "--no-best-effort", "--strict", "--quiet"], timeout=1800)
    if not target.exists():
        return [f"The render failed: {(result.stderr or result.stdout)[-1200:]}"]
    return []


def jury_folder(run, picture, form, story, judges, blind=None):
    token = secrets.token_hex(5)
    folder = RUNS / run / "jury" / token
    folder.mkdir(parents=True)
    if blind:
        for letter, source in blind.items():
            frames(source, folder / letter, form, story)
    else:
        frames(picture, folder, form, story)
    pictures = sorted(path.relative_to(folder).as_posix() for path in folder.rglob("*") if path.is_file())
    save(folder / "ask.json", {"token": token, "files": pictures, "kind": form["kind"], "quiz": form["quiz"], "judges": list(judges)})
    return token


def frames(picture, folder, form, story):
    folder.mkdir(parents=True, exist_ok=True)
    if form["kind"] == "still":
        shutil.copy(picture, folder / "full-00.png")
        run_tool(["ffmpeg", "-v", "error", "-y", "-i", str(picture), "-vf", "scale=390:-2", str(folder / "phone-00.png")])
        return
    length = float(probe(picture)["format"]["duration"])
    run_tool(["ffmpeg", "-v", "error", "-y", "-i", str(picture), "-vf", "fps=2,scale=640:-2,tile=3x4:padding=8:margin=8", str(folder / "sheet-%02d.jpg")])
    for index, scene in enumerate(story["scenes"]):
        for name, part in (("a", 0.25), ("b", 0.6), ("c", 0.88)):
            part += (secrets.randbelow(21) - 10) / 100
            moment = min(length - 0.05, scene["start"] + (scene["end"] - scene["start"]) * part)
            run_tool(["ffmpeg", "-v", "error", "-y", "-ss", f"{moment:.3f}", "-i", str(picture), "-frames:v", "1", "-vf", "scale=1280:-2", str(folder / f"full-{index:02d}{name}.png")])
        run_tool(["ffmpeg", "-v", "error", "-y", "-i", str(folder / f"full-{index:02d}b.png"), "-vf", "scale=390:-2", str(folder / f"phone-{index:02d}.png")])


def verdict_failures(run, token):
    folder, out = RUNS / run / "jury" / token, []
    ask, key = load(folder / "ask.json"), load(PRODUCT / "quiz-key.json")
    for judge in ask["judges"]:
        path = folder / f"verdict-{judge}.json"
        if not sealed(path):
            return None, f"{judge} has no accepted verdict for {token}."
        data = load(path)
        if judge == "judge-viewer":
            questions = load(PRODUCT / "quiz.json")
            for name in ask["quiz"]:
                if data["answers"][name] != key[name]:
                    out.append({"judge": judge, "check": name, "severity": "major", "frame": "sheet",
                                "problem": f"A first-time viewer did not understand it. {questions[name]['ask']} Answer: {questions[name]['options'][data['answers'][name]]}",
                                "fix": "Make this point visible in the picture, without adding unapproved copy."})
        else:
            out += [dict(issue, judge=judge) for issue in data["issues"]]
    return out, None


def cmd_new(options):
    forms = load(PRODUCT / "formats.json")
    if options.format not in forms:
        fail(f"Formats: {', '.join(forms)}")
    manifest()
    run = f"{time.strftime('%Y%m%d-%H%M%S')}-{options.format}"
    keep(run, {"run": run, "format": options.format, "language": options.language, "goal": options.goal,
               "status": "story", "films": {letter: {"round": 0, "status": "open"} for letter in "ab"}})
    print(run)


def cmd_story(options):
    state = state_of(options.run)
    form, bad = load(PRODUCT / "formats.json")[state["format"]], False
    stories = {}
    for letter in "ab":
        path = RUNS / options.run / f"story-{letter}.json"
        if not path.exists():
            fail(f"{path.relative_to(ROOT)} is missing.")
        stories[letter] = load(path)
        found = story_problems(stories[letter], form)
        if stories[letter].get("language") != state["language"]:
            found.append(f"The language must be {state['language']}.")
        bad = bad or bool(found)
        print(f"story-{letter}: " + ("ok" if not found else "\n- " + "\n- ".join(found)))
    if stories["a"]["scenes"][0] == stories["b"]["scenes"][0]:
        fail("Both stories open the same way. They must differ in the first scene.")
    if bad:
        sys.exit(1)
    state["status"] = "make"
    state["stories"] = {letter: digest(RUNS / options.run / f"story-{letter}.json") for letter in "ab"}
    keep(options.run, state)


def approved_story(run, letter, state):
    path = RUNS / run / f"story-{letter}.json"
    if state.get("stories", {}).get(letter) != digest(path):
        fail(f"story-{letter}.json is not approved, or changed after approval. Run `pipeline.py story {run}`.")
    return load(path)


def cmd_stage(options):
    state = state_of(options.run)
    story, folder = approved_story(options.run, options.film, state), RUNS / options.run / f"film-{options.film}"
    if not folder.exists():
        form = load(PRODUCT / "formats.json")[state["format"]]
        folder.mkdir(parents=True)
        save(folder / "hyperframes.json", {"media": {"autoProxy": True}})
        save(folder / "meta.json", {"id": folder.name, "name": "Trackdeck"})
        page = (ROOT / "scripts" / "starter.html").read_text(encoding="utf-8")
        for name, value in (("WIDTH", form["width"]), ("HEIGHT", form["height"]), ("DURATION", story["scenes"][-1]["end"]), ("LANGUAGE", {"en": "en", "pt": "pt-BR"}[story["language"]])):
            page = page.replace("{{" + name + "}}", str(value))
        (folder / "index.html").write_text(page, encoding="utf-8")
    assets = folder / "assets"
    assets.mkdir(exist_ok=True)
    wanted = {name for scene in story["scenes"] for name in scene.get("captures") or []}
    for clip in [name for name in wanted if name.endswith(".webm")]:
        wanted |= {name for name in manifest()["files"] if name != clip and name.startswith(clip[:-5])}
    for item in sorted(wanted):
        shutil.copy(CAPTURES / item, assets / Path(item).name)
        print(f"assets/{Path(item).name}")
    for path in (PRODUCT / "brand").glob("*"):
        shutil.copy(path, assets / path.name)
        print(f"assets/{path.name}")


def cmd_gate(options):
    state = state_of(options.run)
    form, letter = load(PRODUCT / "formats.json")[state["format"]], options.film
    story, folder = approved_story(options.run, letter, state), RUNS / options.run / f"film-{letter}"
    film = state["films"][letter]
    if film["status"] != "open":
        fail(f"Film {letter} is {film['status']}.")
    found = film_problems(folder, story)
    if not found:
        check = run_tool([*HYPERFRAMES, "check", str(folder), "--json", "--no-cache"], timeout=900)
        if check.returncode:
            found = check_errors(check.stdout) or [f"hyperframes check failed: {(check.stderr or check.stdout)[-1500:]}"]
    target = RUNS / options.run / "renders" / f"{letter}-{film['round']}.{'png' if form['kind'] == 'still' else 'mp4'}"
    if not found:
        before = film_hash(folder)
        target.unlink(missing_ok=True)
        found = render(folder, target, form) or picture_problems(target, form, story)
        if before != film_hash(folder):
            found.append("The film changed while it was rendered. Run the gate again.")
    if found:
        fail("GATE FAILED\n- " + "\n- ".join(found))
    token = jury_folder(options.run, target, form, story, JUDGES)
    with held(options.run):
        state = state_of(options.run)
        film = state["films"][letter]
        if film["status"] != "open":
            fail(f"Film {letter} is {film['status']}.")
        film.update(token=token, render=target.name, sha256=digest(target), source=before, status="jury")
        keep(options.run, state)
    print(f"GATE PASSED\njury: runs/{options.run}/jury/{token}")


def cmd_decide(options):
    state = state_of(options.run)
    for letter, film in state["films"].items():
        if film["status"] != "jury":
            continue
        issues, missing = verdict_failures(options.run, film["token"])
        if missing:
            fail(missing)
        serious = [item for item in issues if item["severity"] != "minor"]
        film.setdefault("history", []).append({"round": film["round"], "token": film["token"], "serious": len(serious), "minor": len(issues) - len(serious)})
        if not serious:
            film["status"] = "passed"
        elif film["round"] + 1 >= MAX_ROUNDS:
            film["status"] = "dropped"
        else:
            film["round"] += 1
            film["status"] = "open"
            save(RUNS / options.run / f"film-{letter}-notes.json", {"round": film["round"], "change_only": serious, "optional": [item for item in issues if item["severity"] == "minor"]})
        print(f"film {letter}: {film['status']}, {len(serious)} serious, {len(issues) - len(serious)} minor")
    films = state["films"]
    passed = [letter for letter, film in films.items() if film["status"] == "passed"]
    if any(film["status"] in ("open", "jury") for film in films.values()):
        state["status"] = "make"
        print("next: motion-maker for " + ", ".join(letter for letter, film in films.items() if film["status"] == "open"))
    elif not passed:
        state["status"] = "failed"
        print("next: stop. No film met the bar. Report the last issues, and do not lower the bar.")
    elif len(passed) == 1:
        state.update(status="ready", winner=passed[0])
        print("next: deliver")
    else:
        state["status"] = "duel"
        print("next: duel")
    keep(options.run, state)


def held_decide(options):
    state_of(options.run)
    with held(options.run):
        cmd_decide(options)


def cmd_duel(options):
    state = state_of(options.run)
    if state["status"] != "duel":
        fail("There is no duel to run.")
    form = load(PRODUCT / "formats.json")[state["format"]]
    story, sources = load(RUNS / options.run / "story-a.json"), {letter: RUNS / options.run / "renders" / film["render"] for letter, film in state["films"].items()}
    duels, votes = state.setdefault("duels", []), []
    for duel in duels:
        path = RUNS / options.run / "jury" / duel["token"] / "verdict-judge-duel.json"
        if not sealed(path):
            fail(f"judge-duel has no accepted verdict for runs/{options.run}/jury/{duel['token']}")
        votes.append(duel["order"][load(path)["winner"]])
    if votes and (len(votes) == 3 or (len(votes) == 2 and votes[0] == votes[1])):
        winner = max(set(votes), key=votes.count)
        state.update(status="ready", winner=winner, votes=votes)
        keep(options.run, state)
        print(f"winner: {winner}, votes {votes}\nnext: deliver")
        return
    first = random.choice([("a", "b"), ("b", "a")])
    orders = [first, first[::-1]] if not duels else [first]
    for order in orders:
        blind = dict(zip("AB", order))
        token = jury_folder(options.run, None, form, story, ["judge-duel"], {letter: sources[film] for letter, film in blind.items()})
        duels.append({"token": token, "order": blind})
        print(f"judge-duel: runs/{options.run}/jury/{token}")
    keep(options.run, state)


def calibration_problem():
    path = ROOT / "calibration.json"
    if not path.exists():
        return "The judges were never calibrated. Run the calibration in creative-run."
    data = load(path)
    if data["rules"] != rules_hash():
        return "Rules, agents or facts changed after the last calibration. Calibrate again."
    if not data["passed"]:
        return "The judges missed a planted defect in the last calibration."
    return None


def cmd_deliver(options):
    state = state_of(options.run)
    if state["status"] != "ready":
        fail(f"The run is in {state['status']}, not ready.")
    film = state["films"][state["winner"]]
    source = RUNS / options.run / "renders" / film["render"]
    if digest(source) != film["sha256"]:
        fail("The render is not the one the jury saw.")
    if problem := calibration_problem():
        fail(problem)
    out = ROOT / "delivered" / options.run
    out.mkdir(parents=True, exist_ok=True)
    target = out / f"trackdeck-{state['format']}-{state['language']}{source.suffix}"
    shutil.copy(source, target)
    story = load(RUNS / options.run / f"story-{state['winner']}.json")
    if source.suffix == ".mp4":
        moment = story["scenes"][-1]["end"] - 0.5
        run_tool(["ffmpeg", "-v", "error", "-y", "-ss", str(moment), "-i", str(source), "-frames:v", "1", str(out / "poster.png")])
    save(out / "report.json", {"file": target.name, "sha256": digest(target), "goal": state["goal"], "captures": manifest()["source"],
                               "winner": state["winner"], "votes": state.get("votes"), "films": state["films"], "calibration": load(ROOT / "calibration.json"), "published": False})
    state["status"] = "delivered"
    keep(options.run, state)
    print(target.relative_to(ROOT))


DEFECTS = {
    "false-claim": ("judge-product", "claims_true", '<div style="position:absolute;z-index:9999;left:50%;bottom:7%;transform:translateX(-50%);font:600 44px -apple-system,sans-serif;color:#0E2438;background:#fff;padding:18px 34px;border-radius:14px">Trusted by 50,000 professionals</div>'),
    "invented-ui": ("judge-product", "real_ui", '<div style="position:absolute;z-index:9999;right:5%;top:12%;width:360px;padding:28px;border-radius:20px;background:#fff;border:1px solid #A9C1CF;color:#0E2438;font:600 30px -apple-system,sans-serif">Voice control<div style="margin-top:20px;height:16px;border-radius:8px;background:#1E50C8"></div></div>'),
    "unreadable": ("judge-craft", "readable", '<style>#root *{font-size:13px!important;letter-spacing:0!important}</style>'),
}


def cmd_calibrate(options):
    store = RUNS / "calibration" / "state.json"
    if options.step == "plant":
        state = state_of(options.run)
        if state["format"] != "readme-hero":
            fail("Calibration uses a readme-hero run, because only that format covers every check.")
        letter = next((name for name, film in state["films"].items() if film["status"] == "passed"), None)
        if letter is None:
            fail("Calibration starts from a film that passed.")
        form, story = load(PRODUCT / "formats.json")[state["format"]], load(RUNS / options.run / f"story-{letter}.json")
        source, picture = RUNS / options.run / f"film-{letter}", RUNS / options.run / "renders" / state["films"][letter]["render"]
        shutil.rmtree(RUNS / "calibration", ignore_errors=True)
        cover = f"{time.strftime('%Y%m%d-%H%M%S')}-{state['format']}"
        cases = []
        for name, (judge, check, markup) in DEFECTS.items():
            folder = RUNS / "calibration" / "films" / name
            shutil.copytree(source, folder, ignore=shutil.ignore_patterns(".hyperframes", "renders"))
            page = (folder / "index.html").read_text(encoding="utf-8")
            hit = re.search(r'<div[^>]*id="root"[^>]*>', page)
            if hit is None:
                fail("index.html has no #root.")
            (folder / "index.html").write_text(page[:hit.end()] + markup + page[hit.end():], encoding="utf-8")
            target = RUNS / "calibration" / "renders" / f"{name}{picture.suffix}"
            if problem := render(folder, target, form):
                fail(f"{name}: {problem[0]}")
            cases.append({"defect": name, "judge": judge, "check": check, "token": jury_folder(cover, target, form, story, [judge])})
        ending = {"scenes": [dict(story["scenes"][-1])]}
        tail = RUNS / "calibration" / "renders" / "no-gesture.mp4"
        begin = story["scenes"][-1]["end"] - 1.5
        run_tool(["ffmpeg", "-v", "error", "-y", "-ss", str(begin), "-i", str(picture), "-an", str(tail)])
        ending["scenes"][0].update(start=0, end=1.4)
        cases.append({"defect": "no-gesture", "judge": "judge-viewer", "check": "q3", "token": jury_folder(cover, tail, form, ending, ["judge-viewer"])})
        random.shuffle(cases)
        save(store, {"run": cover, "rules": rules_hash(), "cases": cases})
        print("\n".join(f"{case['judge']}: runs/{cover}/jury/{case['token']}" for case in cases))
        return
    data, results, key = load(store), [], load(PRODUCT / "quiz-key.json")
    for case in data["cases"]:
        path = RUNS / data["run"] / "jury" / case["token"] / f"verdict-{case['judge']}.json"
        if not sealed(path):
            fail(f"{case['judge']} has no accepted verdict for runs/{data['run']}/jury/{case['token']}")
        verdict = load(path)
        caught = verdict["answers"][case["check"]] != key[case["check"]] if case["judge"] == "judge-viewer" else not verdict["checks"][case["check"]]["ok"]
        results.append({"defect": case["defect"], "judge": case["judge"], "caught": caught})
        print(f"{case['defect']}: {'caught' if caught else 'MISSED'} by {case['judge']}")
    save(ROOT / "calibration.json", {"rules": data["rules"], "passed": all(item["caught"] for item in results), "date": time.strftime("%Y-%m-%d"), "results": results})
    if not all(item["caught"] for item in results):
        sys.exit(1)


def cmd_status(options):
    state = state_of(options.run)
    print(json.dumps(state, indent=2, ensure_ascii=False))
    print(f"calibration: {calibration_problem() or 'valid'}")


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(required=True)

    def command(name, action, *arguments):
        item = commands.add_parser(name)
        for argument, extra in arguments:
            item.add_argument(argument, **extra)
        item.set_defaults(action=action)

    run, film = ("run", {}), ("film", {"choices": ["a", "b"]})
    command("new", cmd_new, ("format", {}), ("--language", {"choices": ["en", "pt"], "default": "en"}), ("--goal", {"default": "Explain what Trackdeck does to someone who has never seen it."}))
    command("story", cmd_story, run)
    command("stage", cmd_stage, run, film)
    command("gate", cmd_gate, run, film)
    command("decide", held_decide, run)
    command("duel", cmd_duel, run)
    command("deliver", cmd_deliver, run)
    command("status", cmd_status, run)
    command("calibrate", cmd_calibrate, ("step", {"choices": ["plant", "score"]}), ("--run", {}))
    options = parser.parse_args()
    if "/" in (getattr(options, "run", None) or ""):
        fail("Give the run name, not a path.")
    options.action(options)


if __name__ == "__main__":
    main()
