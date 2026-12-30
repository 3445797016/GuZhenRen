#!/usr/bin/env python3
"""Generate compact, reproducible Noto CJK SC OTF subsets covering all repo text."""

from __future__ import annotations

import glob
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "fonts")
SANS_SRC = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
SERIF_SRC = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc"
EXTRA_PUNCT = (
    "·—…“”‘’《》〈〉【】「」『』、，。：；？！（）％＋－×÷→←↑↓"
    "★☆◆◇●○■□※§№①②③④⑤⑥⑦⑧⑨⑩•─═│┃┌┐└┘├┤┬┴┼▲▼◀▶✓✗✕"
    "０１２３４５６７８９"
)


def collect_chars() -> str:
    chars = {chr(c) for c in range(32, 127)}
    chars.update(EXTRA_PUNCT)
    patterns = (
        "data/*.json",
        "core/**/*.gd",
        "scenes/**/*.gd",
        "scenes/**/*.tscn",
        "ui/**/*.gd",
        "ui/**/*.tscn",
        "autoload/**/*.gd",
        "docs/*.md",
        "README.md",
    )
    files: set[str] = set()
    for pat in patterns:
        files.update(glob.glob(os.path.join(ROOT, pat), recursive=True))
    for path in sorted(files):
        try:
            with open(path, "r", encoding="utf-8") as fh:
                chars.update(fh.read())
        except OSError:
            continue
    # Include all non-control BMP characters that actually appear in the project.
    filtered = sorted(ch for ch in chars if ord(ch) >= 32 and ch != "\x7f")
    return "".join(filtered)


def build_subset(src: str, font_index: int, dst: str, text_file: str) -> None:
    cmd = [
        "/usr/bin/python3",
        "-m",
        "fontTools.subset",
        src,
        f"--font-number={font_index}",
        f"--text-file={text_file}",
        "--layout-features=*",
        "--no-hinting",
        "--desubroutinize",
        f"--output-file={dst}",
    ]
    subprocess.run(cmd, check=True)


def main() -> int:
    os.makedirs(OUT_DIR, exist_ok=True)
    text = collect_chars()
    cjk_count = sum(1 for ch in text if 0x4E00 <= ord(ch) <= 0x9FFF)
    text_file = "/tmp/guzhenren_font_chars.txt"
    with open(text_file, "w", encoding="utf-8") as fh:
        fh.write(text)
    print(f"Collected {len(text)} unique chars ({cjk_count} CJK ideographs)")

    sans_out = os.path.join(OUT_DIR, "noto_sans_sc_subset.otf")
    serif_out = os.path.join(OUT_DIR, "noto_serif_sc_subset.otf")
    build_subset(SANS_SRC, 2, sans_out, text_file)
    build_subset(SERIF_SRC, 2, serif_out, text_file)
    os.remove(text_file)

    for p in (sans_out, serif_out):
        sz = os.path.getsize(p)
        print(f"Generated {os.path.relpath(p, ROOT)}: {sz:,} bytes ({sz / 1024:.1f} KiB)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
