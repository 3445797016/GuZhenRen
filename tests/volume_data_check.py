"""Offline data checks only. No engine or save file required."""
import json
from pathlib import Path

world = json.loads((Path(__file__).resolve().parents[1] / "data/guyue.json").read_text(encoding="utf-8"))
volume = world["volume"]
rows = volume["rows"]
assert [row["n"] for row in rows] == list(range(1, 200))
for n in [*range(7,24), *range(60,98), *range(196,200)]:
    row = rows[n-1]
    assert all(row[key].strip() for key in ("title","verb","note")), n
    assert row["page"] >= rows[n-2]["page"], n
    place = world["places"][row["id"]]
    x,y = place["at"]
    left,top,right,bottom = world["stone_forest"]["bounds"] if n == 80 else world["bounds"]
    assert left <= x <= right and top <= y <= bottom, (n,x,y)
    if "event" in row:
        assert row["event"] in volume["events"], n
    print(n, row["title"], place["name"])
