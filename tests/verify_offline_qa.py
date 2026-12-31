"""Verify engine logs and disk artifacts, not visual fidelity."""
import json
import re
import sys
from pathlib import Path


def check(folder):
    if (folder / "exitcode.txt").read_text(encoding="ascii").strip() != "0":
        raise ValueError("Engine failed")
    log = (folder / "engine.log").read_text(encoding="utf-8", errors="replace")
    if "ERROR:" in log or "FAIL " in log or "CHECKPOINTS 199 SHOTS 398" not in log:
        raise ValueError("See engine.log")
    chapters = list(map(int, re.findall(r"^PASS (\d+)\s*$", log, re.M)))
    if chapters != list(range(1, 200)):
        raise ValueError("Missing, duplicate or unordered chapter")
    for n in chapters:
        stem = folder / "frames" / f"{n:03d}"
        data = json.loads(stem.with_suffix(".json").read_text(encoding="utf-8"))
        if n >= 6 and (data["forest"]["chapter"] != n+1 or data["forest"]["recall"]):
            raise ValueError(f"Bad chapter {n} cursor")
        for tag in ("start", "action"):
            image = stem.with_name(f"{n:03d}_{tag}.jpg").read_bytes()
            if not image.startswith(b"\xff\xd8") or not image.endswith(b"\xff\xd9"):
                raise ValueError(f"Invalid JPEG: {n} {tag}")
    if not data["forest"]["finale"]["bai_companion"]:
        raise ValueError("Final companion flag missing")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
    print("199 engine checkpoints, 398 frame files, end state verified")
