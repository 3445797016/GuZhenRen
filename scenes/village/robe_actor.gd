extends Node3D
## 局部 +Z 朝前。每个关节只在建模时创建一次，动作沿用村落实际步距。
const INK: String = "191c2b"
const SILK: String = "304258"
const HAIR: String = "151422"
const GOLD: String = "cf9c58"
const SKIN: String = "e2ad87"
var _body: Node3D
var _tail: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _materials: Dictionary = {}
var _time: float = 0.0
var _stride: float = 0.0
var _motion: float = 0.0
var _knees: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _cast: float = 0.0
var _strike: float = 0.0


func _joint(parent: Node3D, p: Vector3) -> Node3D:
	var node: Node3D = Node3D.new()
	parent.add_child(node)
	node.position = p
	return node


# top < 0 为椭球，其余为椭圆截锥，尺寸均为全长。
func _piece(parent: Node3D, color: String, p: Vector3, dims: Vector3, top: float = -1.0, tilt: float = 0.0) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	if top < 0:
		var oval: SphereMesh = SphereMesh.new()
		oval.radial_segments = 20
		oval.rings = 12
		node.mesh = oval
	else:
		var tube: CylinderMesh = CylinderMesh.new()
		tube.radial_segments = 24
		tube.height = 1.0
		tube.top_radius = top * 0.5
		node.mesh = tube
	if not _materials.has(color):
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.44 if color == GOLD else 0.84
		mat.emission_enabled = true
		mat.emission = Color(color)
		mat.emission_energy_multiplier = 0.28
		_materials[color] = mat
	node.material_override = _materials[color]
	parent.add_child(node)
	node.position = p
	node.scale = dims
	node.rotation.z = tilt


func _init() -> void:
	_body = _joint(self,Vector3.ZERO)
	_piece(_body,INK,Vector3(0,0.78,0),Vector3(0.87,0.94,0.65),0.58)
	_piece(_body,SILK,Vector3(0,0.36,0),Vector3(0.88,0.08,0.66),0.97)
	_piece(_body,GOLD,Vector3(0,0.41,0),Vector3(0.84,0.018,0.63),1)
	_piece(_body,SILK,Vector3(0,1.42,0),Vector3(0.48,0.54,0.365),1.31)
	_piece(_body,SKIN,Vector3(0,1.73,0),Vector3(0.21,0.26,0.21),1)
	_piece(_body,"793631",Vector3(0,1.21,0),Vector3(0.57,0.14,0.425),1)
	_piece(_body,GOLD,Vector3(0,1.21,0.216),Vector3(0.13,0.11,0.04))
	_piece(_body,"6cceb1",Vector3(0.13,1.03,0.255),Vector3(0.068,0.19,0.048))
	for side: float in [-1.0,1.0]:
		var leg: Node3D = _joint(self,Vector3(side*0.14,0.78,0))
		_legs.append(leg)
		_piece(leg,INK,Vector3(0,-0.18,0),Vector3(0.181,0.39,0.19),1.18)
		var knee: Node3D = _joint(leg,Vector3(0,-0.35,0))
		_knees.append(knee)
		_piece(knee,INK,Vector3(0,-0.154,0),Vector3(0.161,0.356,0.18),1.17)
		_piece(knee,SILK,Vector3(0,-0.19,0),Vector3(0.18,0.07,0.20),1)
		_piece(knee,HAIR,Vector3(0,-0.34,0.06),Vector3(0.207,0.18,0.37))
		var arm: Node3D = _joint(_body,Vector3(side*0.298,1.6,0))
		_arms.append(arm)
		arm.rotation.z = side*0.19
		_piece(arm,SILK,Vector3(0,-0.124,0),Vector3(0.255,0.36,0.268),0.82)
		arm = _joint(arm,Vector3(0,-0.28,0))
		_elbows.append(arm)
		_piece(arm,SILK,Vector3(0,-0.115,0),Vector3(0.32,0.328,0.34),0.78)
		_piece(arm,INK,Vector3(0,-0.27,0),Vector3(0.324,0.12,0.35),0.94)
		_piece(arm,GOLD,Vector3(0,-0.303,0),Vector3(0.328,0.022,0.35),1)
		_piece(arm,SKIN,Vector3(0,-0.37,0.035),Vector3(0.14,0.2,0.16))
		_piece(_body,"b7d3c9",Vector3(side*0.067,1.52,0.221),Vector3(0.079,0.51,0.041),1,-side*0.58)
		_piece(_body,SILK,Vector3(side*0.16,0.775,0.266),Vector3(0.064,0.76,0.05),0.53,side*0.14)
	_head()


func _head() -> void:
	var head: Node3D = _joint(_body,Vector3(0,1.966,0))
	head.rotation.x = -0.19
	_piece(head,SKIN,Vector3(0,0,0.046),Vector3(0.411,0.526,0.43))
	_piece(head,HAIR,Vector3(0,0.092,-0.049),Vector3(0.49,0.55,0.52))
	_piece(head,HAIR,Vector3(0,0.36,-0.086),Vector3(0.25,0.232,0.25))
	_piece(head,GOLD,Vector3(0,0.317,-0.086),Vector3(0.247,0.057,0.25),1)
	_piece(head,"924e49",Vector3(0,-0.124,0.233),Vector3(0.083,0.013,0.012))
	for s: float in [-1.0,1.0]:
		_piece(head,HAIR,Vector3(s*0.083,0,0.241),Vector3(0.085,0.035,0.031),-1,s*0.13)
		_piece(head,INK,Vector3(s*0.088,0.055,0.239),Vector3(0.121,0.018,0.025),-1,s*0.22)
		_piece(head,HAIR,Vector3(s*0.182,-0.033,0.137),Vector3(0.078,0.62,0.097),-1,s*0.115)
		_piece(head,HAIR,Vector3(s*0.114,0.172,0.178),Vector3(0.146,0.325,0.125),-1,s*0.79)
	_tail = _joint(head,Vector3(0,0.25,-0.225))
	_piece(_tail,HAIR,Vector3(0,-0.55,0),Vector3(0.348,1.34,0.215))
	_piece(_tail,"aa4438",Vector3(0.122,-0.456,-0.073),Vector3(0.055,1.034,0.023),1,0.19)


## 出拳由战斗命中流程起动。
func punch() -> void:
	_strike = 0.26


## 蓄腕、送掌和收势独立于近战挥拳。
func cast_blade() -> void:
	_cast = 0.4


## 转向取最短弧，停步后自然收势。
func pose(face: Vector2, distance: float, dt: float, hurt: bool) -> void:
	_time += dt
	_stride = fmod(_stride + distance*4.24,TAU)
	_motion = move_toward(_motion,1.0 if distance>0.00005 else 0.0,dt*9.0)
	_strike = maxf(0,_strike-dt)
	var reach: float = sin(PI*_strike/0.26)
	_cast = maxf(0,_cast-dt)
	var blade: float = sin(PI*_cast/0.4)
	var swing: float = sin(_stride)*_motion
	rotation.y = lerp_angle(rotation.y,atan2(face.x,face.y),1-exp(-18*dt))
	_body.position.y = 0.012*sin(3*_time)+0.043*absf(swing)
	_body.rotation.y = -0.35*blade-0.19*reach+0.08*swing
	_body.rotation.x = -0.19 if hurt else 0.09*_motion+0.14*reach
	_tail.rotation.x = 0.37+0.53*_motion+0.06*sin(3*_time)
	_tail.rotation.z = 0.16*swing+0.07*sin(2*_time)
	for i: int in 2:
		var angle: float = swing*(0.55 if i==0 else -0.55)
		var lift: float = maxf(0,cos(_stride)*(1 if i==0 else -1))*_motion
		_knees[i].rotation.x = 0.75*lift
		_legs[i].rotation.x = angle-0.35*lift
		var extend: float = maxf(blade,reach) if i==1 else 0.0
		_elbows[i].rotation.x = -(0.21+0.22*_motion)*(1.0-extend)
		_arms[i].rotation.x = lerpf(-angle-0.03,-1.64,extend)
		_arms[i].rotation.z = (0.19+0.46*blade)*(1 if i==1 else -1)
