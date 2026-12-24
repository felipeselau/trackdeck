import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SEVERITIES = {"blocker", "major", "minor"}


def load(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def problems(path, judge):
    try:
        data = load(path)
    except (OSError, ValueError) as error:
        return [f"The file is not valid JSON: {error}"]
    if not isinstance(data, dict):
        return ["The verdict must be a JSON object."]
    folder = Path(path).parent
    out = []
    if data.get("judge") != judge:
        out.append(f'"judge" must be "{judge}".')
    if data.get("token") != folder.name:
        out.append(f'"token" must be "{folder.name}".')
    if judge == "judge-duel":
        if data.get("winner") not in ("A", "B"):
            out.append('"winner" must be "A" or "B". A tie is not allowed.')
        if len(str(data.get("reason", ""))) < 40:
            out.append('"reason" must name the visible difference that decided it.')
        return out
    if judge == "judge-viewer":
        wanted = load(folder / "ask.json")["quiz"]
        answers = data.get("answers")
        if not isinstance(answers, dict) or set(answers) != set(wanted):
            out.append(f'"answers" must have exactly these keys: {", ".join(wanted)}.')
        elif any(value not in list("abcde") for value in answers.values()):
            out.append("Each answer is one letter, a to e.")
        if len(str(data.get("recall", ""))) < 40:
            out.append('"recall" must say in your own words what the piece showed.')
        return out
    wanted = load(ROOT / "product" / "checks.json")[judge]
    checks = data.get("checks")
    if not isinstance(checks, dict) or set(checks) != set(wanted):
        out.append(f'"checks" must have exactly these keys: {", ".join(wanted)}.')
        checks = {}
    failed = set()
    for name, item in checks.items():
        if not isinstance(item, dict) or not isinstance(item.get("ok"), bool):
            out.append(f'checks.{name} needs "ok": true or false.')
            continue
        if not (folder / str(item.get("frame", ""))).is_file():
            out.append(f'checks.{name}.frame must name an image in your jury folder.')
        if len(str(item.get("seen", ""))) < 25:
            out.append(f'checks.{name}.seen must say what is visible in that frame.')
        if not item["ok"]:
            failed.add(name)
    issues = data.get("issues")
    if not isinstance(issues, list):
        return out + ['"issues" must be a list, empty when nothing is wrong.']
    named = set()
    for index, issue in enumerate(issues):
        if not isinstance(issue, dict) or issue.get("severity") not in SEVERITIES:
            out.append(f"issues[{index}].severity must be blocker, major or minor.")
            continue
        if issue["severity"] != "minor":
            named.add(issue.get("check"))
        for key in ("check", "frame", "problem", "fix"):
            if not issue.get(key):
                out.append(f"issues[{index}].{key} is missing.")
    if failed - named:
        out.append(f"Each failed check needs a blocker or major issue: {', '.join(sorted(failed - named))}.")
    if named - failed:
        out.append(f"These checks have a blocker or major issue but are marked ok: {', '.join(sorted(map(str, named - failed)))}.")
    return out


def seal_path(path):
    path = Path(path)
    return path.parents[2] / "seals" / f"{path.parent.name}-{path.stem}"


def seal(path):
    target = seal_path(path)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(digest(path), encoding="utf-8")


def sealed(path):
    target = seal_path(path)
    return Path(path).is_file() and target.is_file() and target.read_text(encoding="utf-8") == digest(path)
