extends RefCounted
## 小组队形与战时状态只在场内有效。与主角共用可行走格，不修改主角路径。
var members: Array[Vector2] = []
var paths: Array[PackedVector2Array] = []
var actions: Array[String] = []
var group: String = ""
var pressure: int = 0
var vigor: int = 0
var holding: bool = false
var engaged: bool = false
var _pulse: float = 0
var _plan: float = 0
var _goal: int = 0


func ready() -> bool:
	return engaged and _goal>0 and pressure>=_goal


func clear() -> void:
	members.clear()
	paths.clear()
	actions.clear()
	group = ""
	pressure = 0
	engaged = false
	holding = false
	_pulse = 0
	_plan = 0


func _path(v: VillageWalk, start: Vector2, target: Vector2) -> PackedVector2Array:
	var a: Vector2i = v._cell(start)
	var b: Vector2i = v._cell(target)
	if a==Vector2i.MAX or b==Vector2i.MAX:
		return PackedVector2Array()
	return v.grid.get_point_path(a,b)


func _walk(v: VillageWalk, i: int, distance: float) -> void:
	var route: PackedVector2Array = paths[i]
	while distance>0 and not route.is_empty():
		var next: Vector2 = members[i].move_toward(route[0],distance)
		if not v.walkable(next):
			route.clear()
			return
		distance -= members[i].distance_to(next)
		members[i] = next
		if next!=route[0]:
			break
		route.remove_at(0)


## 近战牵制，空井分担反击，蛛网叠加束缚，治疗者优先救治前排。
func _attack(at: Vector2, b: Dictionary) -> void:
	actions.fill("")
	if ready() or holding:
		return
	if members[0].distance_to(at)>b.reach:
		return
	if members[3].distance_to(members[0])<=b.reach and vigor<b.hp:
		vigor = mini(int(b.hp),vigor+int(b.heal))
		actions[3] = "heal"
	if vigor<=0:
		return
	var impact: int = int(b.impact)
	if members[1].distance_to(at)<=b.reach:
		impact = maxi(0,impact-int(b.block))
		actions[1] = "cover"
	vigor = maxi(0,vigor-impact)
	actions[0] = "bind"
	pressure += 1
	if members[2].distance_to(at)<=b.reach:
		pressure += int(b.shot)
		actions[2] = "shoot"
	pressure = mini(pressure,_goal)


func advance(v: VillageWalk, stop: Dictionary, dt: float) -> void:
	var name: String = stop.get("team","")
	var b: Dictionary = v.rules.escort
	if name=="":
		if group!="":
			clear()
		return
	if name!=group:
		clear()
		group = name
		vigor = int(b.hp)
		_goal = int(b.resolve)
		for i: int in range(4):
			members.append(v.pos)
			paths.append(PackedVector2Array())
			actions.append("")
	var at: Vector2 = v.point(stop.id)
	holding = stop.get("release",false)
	var combat: bool = (holding or stop.get("battle",false)) and v.pos.distance_to(at)<=b.engage
	if combat!=engaged:
		_plan = 0
		_pulse = 0
		actions.fill("")
		pressure = 0
		vigor = int(b.hp)
		engaged = combat
	_plan -= dt
	for i: int in range(members.size()):
		if _plan<=0:
			if members[i].distance_to(v.pos)>b.rejoin:
				members[i] = v.pos
			var slot: Vector2 = Vector2(-1 if i%2==0 else 1,1 if i<2 else 2)
			var goal: Vector2 = at+Vector2(slot.x,slot.y-2) if combat else v.pos+slot
			paths[i] = _path(v,members[i],goal)
			if paths[i].is_empty():
				paths[i] = _path(v,members[i],at if combat else v.pos)
		_walk(v,i,dt*b.pace)
	if _plan<=0:
		_plan = b.replan
	if combat:
		_pulse += dt
		if _pulse>=b.pulse:
			_pulse = 0
			_attack(at,b)
