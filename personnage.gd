extends Node3D

var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var arms: Array[Node3D] = []
var t := 0.0

static func part(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	parent.add_child(n)
	return n

static func cap(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return m

static func ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m

func joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j

func build(shirt: Color, skin: Color, woman: bool) -> void:
	var pants := Color("26324d")
	var black := Color("151010")
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var hip := joint(self, Vector3(s * 0.11, 0.92, 0))
		part(hip, cap(0.09, 0.52), Vector3(0, -0.22, 0), pants)
		var knee := joint(hip, Vector3(0, -0.45, 0))
		part(knee, cap(0.07, 0.48), Vector3(0, -0.21, 0), pants)
		part(knee, cap(0.065, 0.24), Vector3(0, -0.43, 0.05), black).rotation.x = PI / 2
		var arm := joint(self, Vector3(s * 0.26, 1.43, 0))
		arm.rotation.z = s * 0.1
		part(arm, cap(0.07, 0.34), Vector3(0, -0.13, 0), shirt)
		part(arm, cap(0.048, 0.36), Vector3(0, -0.42, 0), skin)
		part(arm, ball(0.058), Vector3(0, -0.62, 0), skin)
		part(self, ball(0.022), Vector3(s * 0.055, 1.76, 0.138), Color.WHITE)
		part(self, ball(0.012), Vector3(s * 0.055, 1.76, 0.157), black)
		part(self, ball(0.035), Vector3(s * 0.148, 1.73, 0), skin)
		legs.append(hip)
		knees.append(knee)
		arms.append(arm)
	part(self, cap(0.2, 0.68), Vector3(0, 1.2, 0), shirt).scale.z = 0.65
	part(self, cap(0.17, 0.36), Vector3(0, 0.95, 0), pants).scale.z = 0.75
	part(self, cap(0.055, 0.18), Vector3(0, 1.56, 0), skin)
	part(self, ball(0.15), Vector3(0, 1.74, 0), skin).scale.y = 1.15
	part(self, ball(0.158), Vector3(0, 1.82, -0.035), shirt if woman else black).scale.y = 0.75
	part(self, ball(0.028), Vector3(0, 1.715, 0.15), skin)
	part(self, cap(0.012, 0.08), Vector3(0, 1.66, 0.135), Color("7a3b32")).rotation.z = PI / 2
	if woman:
		var skirt := CylinderMesh.new()
		skirt.top_radius = 0.17
		skirt.bottom_radius = 0.29
		skirt.height = 0.55
		part(self, skirt, Vector3(0, 0.7, 0), shirt)

func animate(delta: float, walking: bool) -> void:
	t += delta * 7.0
	for i in 2:
		var s := sin(t + i * PI) if walking else 0.0
		legs[i].rotation.x = s * 0.5
		knees[i].rotation.x = maxf(0.0, -s) * 0.9
		arms[i].rotation.x = -s * 0.4
