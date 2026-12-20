class_name ParkwerkFigure
extends Node3D
## Stilisierte Low-Poly-Person aus Einzelteilen (kein Kapsel-Platzhalter):
## Kopf mit Augen, Mund und Haar, Oberkoerper, Arme und Beine an
## Drehpivots, prozedurale Geh-Animation (Beine/Arme schwingen gegenlaeufig),
## Sitz-/Jubel-/Arbeits-Posen. Farb- und Groessen-Varianten per Palette.

var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var head_g: Node3D
var body_root: Node3D

var _phase: float = 0.0
var _swing: float = 0.0
var _pose: String = "stand"  # stand | seated | cheer | work
var _time: float = 0.0


static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m


static func _box(parent: Node, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	parent.add_child(inst)
	return inst


## cfg: shirt, pants, skin, hair (Color), cap (bool), scale (float)
func build_figure(cfg: Dictionary) -> void:
	var shirt := _mat(cfg.get("shirt", Color(0.5, 0.5, 0.6)))
	var pants := _mat(cfg.get("pants", Color(0.25, 0.25, 0.35)))
	var skin := _mat(cfg.get("skin", Color(0.9, 0.7, 0.55)))
	var hair := _mat(cfg.get("hair", Color(0.3, 0.2, 0.12)))
	var dark := _mat(Color(0.08, 0.08, 0.1))
	body_root = Node3D.new()
	body_root.name = "BodyRoot"
	add_child(body_root)
	scale = Vector3.ONE * float(cfg.get("scale", 1.0))
	# Beine (Pivot an der Huefte, y=0.92)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "LegL" if side < 0.0 else "LegR"
		pivot.position = Vector3(side * 0.11, 0.92, 0)
		body_root.add_child(pivot)
		_box(pivot, Vector3(0.15, 0.86, 0.17), Vector3(0, -0.45, 0), pants)
		_box(pivot, Vector3(0.16, 0.09, 0.27), Vector3(0, -0.88, 0.045), dark)
		if side < 0.0:
			leg_l = pivot
		else:
			leg_r = pivot
	# Oberkoerper
	_box(body_root, Vector3(0.52, 0.58, 0.28), Vector3(0, 1.21, 0), shirt)
	# Arme (Pivot an der Schulter, y=1.44)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "ArmL" if side < 0.0 else "ArmR"
		pivot.position = Vector3(side * 0.335, 1.44, 0)
		body_root.add_child(pivot)
		_box(pivot, Vector3(0.13, 0.74, 0.15), Vector3(0, -0.34, 0), shirt)
		_box(pivot, Vector3(0.11, 0.12, 0.12), Vector3(0, -0.76, 0), skin)
		if side < 0.0:
			arm_l = pivot
		else:
			arm_r = pivot
	# Kopf mit Gesicht
	head_g = Node3D.new()
	head_g.name = "Head"
	head_g.position = Vector3(0, 1.5, 0)
	body_root.add_child(head_g)
	_box(head_g, Vector3(0.36, 0.4, 0.34), Vector3(0, 0.22, 0), skin)
	# Augen + Mund auf der Frontseite (+Z)
	_box(head_g, Vector3(0.05, 0.08, 0.02), Vector3(-0.085, 0.27, 0.175), dark)
	_box(head_g, Vector3(0.05, 0.08, 0.02), Vector3(0.085, 0.27, 0.175), dark)
	_box(head_g, Vector3(0.13, 0.03, 0.02), Vector3(0, 0.1, 0.175), dark)
	if bool(cfg.get("cap", false)):
		_box(head_g, Vector3(0.4, 0.09, 0.38), Vector3(0, 0.45, 0), hair)
		_box(head_g, Vector3(0.38, 0.04, 0.2), Vector3(0, 0.42, 0.26), hair)
	else:
		_box(head_g, Vector3(0.39, 0.13, 0.37), Vector3(0, 0.45, -0.01), hair)
		_box(head_g, Vector3(0.39, 0.3, 0.06), Vector3(0, 0.28, -0.17), hair)


func set_pose(pose: String) -> void:
	_pose = pose


## Jeden Frame rufen: moving_speed > 0 beim Laufen, sonst 0 (Stehen).
func animate(delta: float, moving_speed: float) -> void:
	_time += delta
	var target_swing := 0.0
	if _pose == "stand" and moving_speed > 0.1:
		_phase += delta * (5.2 + moving_speed * 1.1)
		target_swing = 1.0
	_swing = lerpf(_swing, target_swing, clampf(delta * 8.0, 0.0, 1.0))
	match _pose:
		"stand":
			var s := sin(_phase)
			leg_l.rotation.x = s * 0.62 * _swing
			leg_r.rotation.x = -s * 0.62 * _swing
			arm_l.rotation.x = -s * 0.5 * _swing
			arm_r.rotation.x = s * 0.5 * _swing
			body_root.position.y = absf(cos(_phase)) * 0.045 * _swing
			head_g.rotation.z = sin(_time * 0.7) * 0.02
		"seated":
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.25, delta * 6.0)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.25, delta * 6.0)
			arm_l.rotation.x = lerpf(arm_l.rotation.x, -0.55, delta * 6.0)
			arm_r.rotation.x = lerpf(arm_r.rotation.x, -0.55, delta * 6.0)
			body_root.position.y = 0.0
		"cheer":
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, delta * 6.0)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, delta * 6.0)
			var wave := sin(_time * 6.0) * 0.18
			arm_l.rotation.x = lerpf(arm_l.rotation.x, PI - 0.25 + wave, delta * 6.0)
			arm_r.rotation.x = lerpf(arm_r.rotation.x, PI - 0.25 - wave, delta * 6.0)
			body_root.position.y = absf(sin(_time * 6.0)) * 0.03
		"work":
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, delta * 6.0)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, delta * 6.0)
			var wob := sin(_time * 5.0) * 0.12
			arm_l.rotation.x = lerpf(arm_l.rotation.x, -0.75 + wob, delta * 6.0)
			arm_r.rotation.x = lerpf(arm_r.rotation.x, -0.75 - wob, delta * 6.0)
			body_root.position.y = 0.0
