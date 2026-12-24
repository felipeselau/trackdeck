import json
import plistlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from verdicts import ROOT, digest

app = Path(sys.argv[1])
info = plistlib.loads((app / "Contents" / "Info.plist").read_bytes())
folder = ROOT / "captures"
files = {path.relative_to(folder).as_posix(): {"sha256": digest(path)} for path in sorted((folder / "screens").rglob("*")) if path.is_file()}
source = {"app": info.get("CFBundleName"), "version": info.get("CFBundleShortVersionString"), "build": info.get("CFBundleVersion"),
          "binary_sha256": digest(app / "Contents" / "MacOS" / info["CFBundleExecutable"])}
(folder / "manifest.json").write_text(json.dumps({"source": source, "files": files}, indent=2) + "\n", encoding="utf-8")
