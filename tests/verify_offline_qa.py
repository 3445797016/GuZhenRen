"""Verify engine logs and disk artifacts, not visual fidelity."""
from PIL import Image, ImageChops
import json
import re
import sys
from pathlib import Path


def frame(path):
    with Image.open(path, formats=["JPEG"]) as image:
        if image.width < 640 or image.height < 360:
            raise ValueError(f"Small frame: {path}")
        image.load()
        gray = image.convert("L")
        lo, hi = gray.getextrema()
        if hi - lo < 12:
            raise ValueError(f"Blank frame: {path}")
        return gray


def check(folder):
    if (folder / "exitcode.txt").read_text(encoding="ascii").strip() != "0":
        raise ValueError("Engine failed")
    log = (folder / "engine.log").read_text(encoding="utf-8", errors="replace")
    if "ERROR:" in log or "FAIL " in log or "CHECKPOINTS 199 SHOTS 398" not in log:
        raise ValueError("See engine.log")
    chapters = list(map(int, re.findall(r"^PASS (\d+)\s*$", log, re.M)))
    if chapters != list(range(1, 200)):
        raise ValueError("Missing, duplicate or unordered chapter")
    if len(list((folder / "frames").glob("*.jpg"))) != 398:
        raise ValueError("Expected exactly 398 JPEGs")
    for n in chapters:
        check_chapter(folder, n)


def check_chapter(folder, n):
    stem = folder / "frames" / f"{n:03d}"
    data = json.loads(stem.with_suffix(".json").read_text(encoding="utf-8"))
    if n >= 6 and (data["forest"]["chapter"] != n+1 or data["forest"]["recall"]):
        raise ValueError(f"Bad chapter {n} cursor")
    if n <= 3 and data["opening_chapter"] != n + 1:
        raise ValueError(f"Bad opening cursor after {n}")
    if (n == 4 and data["step"] != 1) or (n == 5 and data["opening_chapter"] != 6) or (n == 6 and data["step"] != 2):
        raise ValueError(f"Bad village transition after {n}")
    start, action = [frame(stem.with_name(f"{n:03d}_{tag}.jpg")) for tag in ("start", "action")]
    if start.size != action.size or not ImageChops.difference(start, action).getbbox():
        raise ValueError(f"Mismatched dimensions or identical frames: {n}")
    if n == 199 and not data["forest"]["finale"]["bai_companion"]:
        raise ValueError("Final companion flag missing")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
    print("199 engine checkpoints, 398 frame files, end state verified")
