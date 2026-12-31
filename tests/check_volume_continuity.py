"""Read-only offline audit of chapter routing and the story save contract.
This cannot validate engine input, pathfinding, resource imports or GuPractice.restore.
"""
from pathlib import Path
import json
import re

root = Path(__file__).resolve().parents[1]
def read(path):
    return (root / path).read_text(encoding="utf-8")

world = json.loads(read("data/guyue.json"))
rows = world["volume"]["rows"]
assert [r["n"] for r in rows] == list(range(1, 200))
router = read("scenes/village/opening.gd")
paths = dict((int(n), path) for n, path in re.findall(
    r'(\d+): page = preload\("res://([^"]+)"\)', router))
volume = read("core/sim/qingmao_volume.gd")
forest = read("core/sim/stone_forest.gd")
assert 'chapter += 1' in volume and 'recall+1 if recall<59 else 0' in volume
assert 'volume.finale()' in forest and 'volume.cfg.rows.size()+1' in forest
assert 'range(98,200)' in read("scenes/village/guyue.gd")
assert len(set(paths.values())) == 138
assert set(paths) == set(range(24,60)) | set(range(98,200))
for n, path in paths.items():
    body = read(path)
    if n >= 196:
        assert all(("func "+f+"(") in body for f in ["enter","step","goal","use","paint"])
        assert "s.complete()" in body

# Only advance the chapter pointers owned by QingmaoVolume.
# Village tasks 7–23 and 60–97 have no one-to-one save pointer.
def finale(c):
    if c < 196:
        return {}
    return dict(reborn=c>=197, blood_skull=c>=198, yin=c in (198,199),
                yang=c>=198, frozen=c>=199, story_rank=1 if c>=199 else 3,
                aptitude=90 if c>=199 else 43, bai_companion=c==200,
                central_continent=c==200)

def valid(data):
    c, r = data["chapter"], data["recall"]
    if not 98 <= c <= 200 or not (r == 0 or 24 <= r <= 59):
        return False
    state = finale(c)
    return json.dumps(data.get("finale",state),sort_keys=True)==json.dumps(state,sort_keys=True)

save = dict(chapter=98,recall=0)
checks = 0
for row in rows:
    n = row["n"]
    assert row["id"] in world["places"] and row["title"] and row["verb"], n
    if n == 24:
        save["recall"] = 24
    if n not in paths:
        continue
    assert (save["recall"] or save["chapter"]) == n
    if n <= 59:
        save["recall"] = 0 if n==59 else n+1
    else:
        save["chapter"] += 1
    save["finale"] = finale(save["chapter"])
    save = json.loads(json.dumps(save))
    assert valid(save)
    assert valid({k:v for k,v in save.items() if k!="finale"})
    if n>=195:
        bad = json.loads(json.dumps(save))
        bad["finale"]["yin"] = not bad["finale"]["yin"]
        assert not valid(bad)
    checks += 1
assert checks == 138 and save["chapter"]==200 and save["finale"]["bai_companion"]
print("199 rows; 138 modeled transitions; 61 chapter rows outside volume pointers")
