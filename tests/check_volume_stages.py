"""Offline consistency check. Does not import Godot or access saves."""
import json
import re
from pathlib import Path
from collections import Counter

root = Path(__file__).resolve().parents[1]
folder = root / "scenes" / "village"
world = json.loads((root / "data/guyue.json").read_text(encoding="utf-8"))
router = (folder / "opening.gd").read_text(encoding="utf-8")
runtime = (folder / "volume_stage.gd").read_text(encoding="utf-8")
actions = Counter()
layouts = set()
for n in range(98, 196):
    row = world["volume"]["rows"][n - 1]
    assert row["n"] == n and row["id"] in world["places"], n
    path = folder / "volume" / f"chapter_{n}.gd"
    link = f'{n}: page = preload("res://{path.relative_to(root).as_posix()}").new()'
    assert router.count(link) == 1, n
    src = path.read_text(encoding="utf-8")
    body = src.split("func _init() -> void:")[1].split("func spectacle")[0]
    layout = body.split("beat(")[0]
    assert layout not in layouts, n
    layouts.add(layout)
    beats = re.findall(r'beat\("(.)",([1-9][1-5]),"([^"]+)"\)', body)
    assert len(beats) == body.count("beat(") >= 3, n
    assert row["verb"] == beats[0][2], n
    for kind, cell, label in beats:
        assert f'"{kind}":' in runtime.split("var terrain")[0], (n, kind)
        actions[kind] += 1

print(len(layouts), "layouts,", sum(actions.values()), "steps,", len(actions), "actions")
