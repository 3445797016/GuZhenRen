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
assert 'range(7,200)' in read("scenes/village/guyue.gd")
assert len(set(paths.values())) == 193
assert set(paths) == set(range(7,200))
preloads = dict(re.findall(r'const (\w+) = preload\("res://([^"]+)"\)', router))
for n, name in re.findall(r'^\s+([1-6]): page = (\w+)\.new', router, re.M):
    paths[int(n)] = preloads[name]
assert len(set(paths.values())) == 199
for n, path in paths.items():
    body = read(path)
    if n >= 196:
        assert all(("func "+f+"(") in body for f in ["enter","step","goal","use","paint"])
        assert "s.complete()" in body

# Opening checkpoints use step and opening_chapter before the volume cursor.
def finale(c):
    if c < 196:
        return {}
    return dict(reborn=c>=197, blood_skull=c>=198, yin=c in (198,199),
                yang=c>=198, frozen=c>=199, story_rank=1 if c>=199 else 3,
                aptitude=90 if c>=199 else 43, bai_companion=c==200,
                central_continent=c==200)

def valid(data):
    c, r = data["chapter"], data["recall"]
    if not 7 <= c <= 200 or not (r == 0 or c>=98 and 24 <= r <= 59):
        return False
    state = finale(c)
    return json.dumps(data.get("finale",state),sort_keys=True)==json.dumps(state,sort_keys=True)

save = dict(chapter=98,recall=0,step=0,opening_chapter=1,rank=1,relic=0,winter=0)
checks = 0
for row in rows:
    n = row["n"]
    assert row["id"] in world["places"] and row["title"] and row["verb"], n
    if n <= 3:
        assert save["opening_chapter"] == n
        save["opening_chapter"] += 1
    elif n == 4:
        assert save["step"] == 0 and save["opening_chapter"] == 4
        save["step"] = 1
    elif n == 5:
        assert save["step"] == 1
        save["opening_chapter"] = 6
    elif n == 6:
        assert save["opening_chapter"] == 6
        save.update(step=2,opening_chapter=4,chapter=7)
    else:
        assert save["chapter"] == n and save["recall"] == 0
        save["chapter"] += 1
        if n in (7,8,12,13,16,19,22):
            save["step"] += 1
        if n == 23:
            assert save["step"] == 9
        if n in (59,60,63):
            save["relic"] = {59:2,60:3,63:4}[n]
        if row["id"]=="red_soil":
            assert save["relic"]>=2
        if n in (92,152):
            save["rank"] += 1
        if n == 97:
            assert save["rank"] == 2
            save["winter"] = len(world["stone_forest"]["winter"])
        if n >= 98:
            assert save["winter"] == len(world["stone_forest"]["winter"])
    save["finale"] = finale(save["chapter"])
    save = json.loads(json.dumps(save))
    assert valid(save)
    assert valid({k:v for k,v in save.items() if k!="finale"})
    if n>=195:
        bad = json.loads(json.dumps(save))
        bad["finale"]["yin"] = not bad["finale"]["yin"]
        assert not valid(bad)
    checks += 1
assert checks == 199 and save["chapter"]==200 and save["finale"]["bai_companion"]
print("199 scene routes; 199 modeled JSON checkpoints; engine verification separate")

# Flood fill the same half-unit cells as VillageWalk._build_grid. With diagonal
# corner cutting forbidden, four-neighbour reachability suffices.
from math import floor, ceil
rules = json.loads(read("data/balance.json"))["village"]
forest_cfg = world["stone_forest"]
boxes = list(forest_cfg["ridges"])
r = rules["forest"]["column_radius"]
for x,y,*_ in forest_cfg["columns"]:
    boxes.append([x-r,y-r,2*r,2*r])
for kind,x,y,size,*_ in world["houses"]:
    if kind != 6:
        w = size*.43
        boxes.append([x-w-.24,y-w*.87-.24,2*w+.48,w*.87+.60])
for _,x,y,size,*_ in world["outskirts"]:
    boxes.append([x-size*.4,y-2.1,size*.8,2.35])
for x,y,w,h in world["blocks"]:
    boxes.append([x-.22,y-.22,w+.44,h+.44])
for kind,x,y,*_ in world["props"]:
    if kind in (2,7,8,11):
        boxes.append([x-.33,y-.55,.66,.78])
for x,y in world["targets"]:
    boxes.append([x-.4,y-.4,.8,.8])
solid = {(i,j) for x,y,w,h in boxes for i in range(ceil(x*2),ceil((x+w)*2))
         for j in range(ceil(y*2),ceil((y+h)*2))}
sites = {k:v["at"] for k,v in world["places"].items()}
def check_region(rect, spawn, goals):
    a,b,c,d = [int(q*2) for q in rect]
    free = {(x,y) for x in range(a,c) for y in range(b,d)} - solid
    def snap(pt):
        x,y = [z*2 for z in pt]
        return min(((i-x)**2+(j-y)**2,i,j)
                   for i in range(round(x)-2,round(x)+3)
                   for j in range(round(y)-2,round(y)+3) if (i,j) in free)
    queue = [snap(spawn)[1:]]
    seen = set(queue)
    for x,y in queue:
        for cell in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if cell in free and cell not in seen:
                seen.add(cell)
                queue.append(cell)
    for key in goals:
        dist,i,j = snap(sites[key])
        assert dist < (2*rules["reach"])**2 and (i,j) in seen, key

below = {"stone_trace","forest_gate",forest_cfg["exit"]}
above = {row["id"] for row in rows[6:]} - below
check_region(world["bounds"], world["spawn"], above | {"hall","gate",forest_cfg["entrance"]})
check_region(world["cavern"],world["entry"],{"spring","stairs"})
check_region(forest_cfg["bounds"],sites[forest_cfg["exit"]],below)
print("Connected village, spring and stone forest objective cells")
