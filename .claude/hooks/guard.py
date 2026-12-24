import hashlib
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(os.environ.get("CLAUDE_PROJECT_DIR") or Path(__file__).resolve().parents[2]).resolve()
sys.path.insert(0, str(ROOT / "scripts"))
from verdicts import problems, seal

JUDGES = {"judge-product", "judge-craft", "judge-viewer", "judge-duel"}
PROTECTED = ("product/", "captures/", "scripts/", ".claude/", "tests/", "delivered/", "calibration.json")
OUTWARD = re.compile(
    r"\bgit\s+(\S+\s+)*push\b|\bgh\s+\w|\bnpm\s+publish\b|\bclaude\s+mcp\b"
    r"|\bhyperframes(@\S+)?\s+(share|publish|cloud|auth|lambda|cloudrun|feedback|billing)\b"
    r"|\bcurl\b|\bwget\b|\bscp\b|\brsync\b|\bssh\b"
)
STATEFUL = re.compile(r"state\.json|\bseals\b|verdict-|quiz-key|calibration\.json")
MAKER_OK = re.compile(
    r"^(python3 scripts/pipeline\.py (stage|status|gate)\b[\w ./:-]*"
    r"|npx hyperframes (check|snapshot|docs|keyframes)\b[\w ./:,=#-]*"
    r"|ls\b[\w ./-]*|mkdir -p runs/[\w./-]+)$"
)
MAKER_READS = re.compile(r"product/|captures(/|$)|\.claude/skills/creative-motion/|runs/[\w-]+/(film-[ab](/|$)|(story-[ab]|film-[ab]-notes)\.json$)")


def deny(reason):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": reason}}))
    sys.exit(0)


def relative(path, cwd):
    full = Path(path) if os.path.isabs(path) else Path(cwd) / path
    try:
        return full.resolve().relative_to(ROOT).as_posix()
    except ValueError:
        return None


def check_write(agent, path):
    if path is None:
        deny("Writes stay inside this project.")
    if agent in JUDGES:
        if not re.fullmatch(rf"runs/[\w-]+/jury/[\w-]+/verdict-{agent}\.json", path):
            deny(f"{agent} may write only its own verdict file: runs/<run>/jury/<token>/verdict-{agent}.json")
        return
    if "verdict-" in path or path.endswith("state.json") or "/seals/" in path:
        deny("Verdicts are written by judges and state by scripts/pipeline.py.")
    if os.environ.get("TRACKDECK_MAINTAIN") == "1" and not agent:
        return
    if path.startswith(PROTECTED):
        deny("Rules, facts, captures and delivered files are read-only during a run. A person starts Claude with TRACKDECK_MAINTAIN=1 to change them.")
    if agent == "creative-director" and not re.fullmatch(r"runs/[\w-]+/story-[ab]\.json", path):
        deny("creative-director writes only runs/<run>/story-a.json and story-b.json.")
    if agent == "motion-maker" and not re.fullmatch(r"runs/[\w-]+/film-[ab]/(?!assets/)[\w./-]+", path):
        deny("motion-maker writes only inside its film folder. Assets come from `pipeline.py stage`.")
    if "/jury/" in path:
        deny("The jury folder is prepared by scripts/pipeline.py.")


def check_read(agent, path):
    if path == "product/quiz-key.json" and os.environ.get("TRACKDECK_MAINTAIN") != "1":
        deny("The quiz key is read only by scripts/pipeline.py.")
    if agent == "motion-maker" and not MAKER_READS.match(path or ""):
        deny("motion-maker reads its story, notes, film folder, product/ and captures/. How the jury looks at a film is not its concern.")
    if agent not in JUDGES:
        return
    ok = path is not None and re.match(r"runs/[\w-]+/jury/[\w-]+/", path)
    if ok and "verdict-" in path and f"verdict-{agent}.json" not in path:
        deny("A judge does not read another judge's verdict.")
    if agent == "judge-viewer":
        ok = ok or path == "product/quiz.json"
    elif agent == "judge-product":
        ok = ok or (path or "").startswith("captures/") or path in ("product/facts.json", "product/checks.json")
    elif agent == "judge-craft":
        ok = ok or path in ("product/checks.json", "product/style.md")
    if not ok:
        deny(f"{agent} judges from its jury folder only, so that its opinion stays independent.")


def pre_tool(event):
    agent = event.get("agent_type") or ""
    tool, data, cwd = event["tool_name"], event.get("tool_input") or {}, event.get("cwd") or str(ROOT)
    if tool == "Bash":
        command = (data.get("command") or "").strip()
        if agent in JUDGES or agent == "creative-director":
            deny(f"{agent} does not run commands.")
        if agent == "motion-maker" and not MAKER_OK.match(command):
            deny("motion-maker may run only: pipeline.py stage/status/gate, npx hyperframes check/snapshot/docs/keyframes, ls, mkdir -p runs/... One plain command per call, from the project root.")
        if OUTWARD.search(command):
            deny("This pipeline does not publish or send anything. A person does that.")
        if STATEFUL.search(command) and os.environ.get("TRACKDECK_MAINTAIN") != "1":
            deny("State, seals, verdicts and the quiz key are touched only by scripts/pipeline.py.")
        return
    path = data.get("file_path") or data.get("notebook_path") or data.get("path")
    if tool in ("Write", "Edit", "NotebookEdit"):
        check_write(agent, relative(path or "", cwd))
    elif tool == "Read":
        check_read(agent, relative(path or "", cwd))
    elif agent == "motion-maker":
        check_read(agent, relative(path or ".", cwd))
    elif agent in JUDGES:
        deny(f"{agent} opens files by path. It does not search the project.")


def subagent_stop(event):
    agent = event.get("agent_type") or ""
    if agent not in JUDGES:
        return
    message = event.get("last_assistant_message") or ""
    found = re.search(rf"runs/[\w-]+/jury/[\w-]+/verdict-{agent}\.json", message)
    path = ROOT / found.group(0) if found else None
    if path is None:
        issues = [f"End with the path of your verdict file: runs/<run>/jury/<token>/verdict-{agent}.json"]
    elif not path.is_file():
        issues = [f"{found.group(0)} was not written."]
    else:
        issues = problems(path, agent)
    if not issues:
        seal(path)
        return
    tries = ROOT / "runs" / ".tries" / hashlib.sha256((event.get("agent_id") or "x").encode()).hexdigest()[:16]
    tries.parent.mkdir(parents=True, exist_ok=True)
    count = int(tries.read_text()) + 1 if tries.exists() else 1
    tries.write_text(str(count))
    if count > 3:
        return
    print("Verdict not accepted:\n- " + "\n- ".join(issues), file=sys.stderr)
    sys.exit(2)


if __name__ == "__main__":
    event = json.load(sys.stdin)
    name = event.get("hook_event_name")
    if name == "PreToolUse":
        pre_tool(event)
    elif name == "SubagentStop":
        subagent_stop(event)
