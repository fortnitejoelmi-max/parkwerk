class_name ParkwerkParkLayout
extends Node3D
## Park-Layout des Phase-0-Testparks.
##
## Haelt den Wege-Graphen (Knoten + Kanten), die POIs (Attraktionen/Shops)
## und baut die zusaetzlichen Platzhalter-Wege, Plaetze, Warteschlangen-
## Markierung, Baenke, Lampen und Baeume der Testszene in Code auf.
## ALLE Objekte hier sind bewusst einfache Platzhalter (Godot-Primitives
## mit Farbmaterialien) - keine echten Assets, keine Fake-Modelle.
## Die Hauptstrasse, Attraktionen und Shops liegen als Knoten in Main.tscn;
## dieses Skript ergaenzt Netz und Deko, damit ein begehbarer Probepark
## entsteht.

# --- Wege-Graph -------------------------------------------------------------
# Knoten: Name -> Position (Bodenebene, y = 0)
var nodes: Dictionary = {
	"entrance": Vector3(0, 0, 27),
	"gate": Vector3(0, 0, 20),
	"plaza_south": Vector3(0, 0, 8),
	"kiosk_point": Vector3(8, 0, 11.5),
	"junction_mid": Vector3(0, 0, -6),
	"food_point": Vector3(9, 0, -13),
	"plaza_center": Vector3(0, 0, -18),
	"west_path": Vector3(-14, 0, -18),
	"east_path": Vector3(14, 0, -18),
	"wheel_point": Vector3(-22, 0, -17.5),
	"coaster_queue": Vector3(-6, 0, -21),
	"coaster_ride": Vector3(-6, 0, -26.2),
}

# Kanten: Name -> Nachbarn (bidirektional gepflegt)
var edges: Dictionary = {
	"entrance": ["gate"],
	"gate": ["entrance", "plaza_south"],
	"plaza_south": ["gate", "junction_mid", "kiosk_point"],
	"kiosk_point": ["plaza_south"],
	"junction_mid": ["plaza_south", "plaza_center", "food_point"],
	"food_point": ["junction_mid"],
	"plaza_center": ["junction_mid", "west_path", "east_path"],
	"west_path": ["plaza_center", "wheel_point", "coaster_queue"],
	"east_path": ["plaza_center"],
	"wheel_point": ["west_path"],
	"coaster_queue": ["west_path", "coaster_ride"],
	"coaster_ride": ["coaster_queue"],
}

# POIs: kind "ride_queue" = mit Warteschlange, "ride_simple" = Punkt mit
# Verweildauer, "shop" = Stand mit Verweildauer.
var pois: Array = [
	{"id": "coaster", "kind": "ride_queue", "node": "coaster_queue", "ride_node": "coaster_ride"},
	{"id": "wheel", "kind": "ride_simple", "node": "wheel_point"},
	{"id": "food", "kind": "shop", "node": "food_point"},
	{"id": "kiosk", "kind": "shop", "node": "kiosk_point"},
]

const QUEUE_CAPACITY: int = 6
const QUEUE_FIRST_SLOT: Vector3 = Vector3(-6, 0, -22.0)
const QUEUE_SLOT_STEP: float = 0.62  # Abstand in -z Richtung


func _enter_tree() -> void:
	add_to_group("park_layout")


func _ready() -> void:
	_build_paths()
	_build_deco()


# --- Graph-API ---------------------------------------------------------------

func get_node_pos(node_id: StringName) -> Vector3:
	return nodes.get(node_id, Vector3.ZERO)


func get_pois() -> Array:
	return pois


func get_queue_slot_pos(slot_index: int) -> Vector3:
	return QUEUE_FIRST_SLOT + Vector3(0, 0, -QUEUE_SLOT_STEP * float(slot_index))


func get_ride_pos() -> Vector3:
	return nodes["coaster_ride"]


## Kuerzester Weg per BFS. Ergebnis: Knotenliste inkl. Start und Ziel,
## leeres Array, wenn kein Weg existiert.
func find_path(from_id: StringName, to_id: StringName) -> Array:
	if from_id == to_id:
		return [from_id]
	if not nodes.has(from_id) or not nodes.has(to_id):
		return []
	var prev: Dictionary = {from_id: ""}
	var frontier: Array = [from_id]
	while not frontier.is_empty():
		var cur: StringName = frontier.pop_front()
		for nb in edges.get(cur, []):
			if prev.has(nb):
				continue
			prev[nb] = cur
			if nb == to_id:
				var path: Array = [to_id]
				var step: StringName = to_id
				while prev[step] != "":
					step = prev[step]
					path.push_front(step)
				return path
			frontier.append(nb)
	return []


# --- Szenenaufbau (Platzhalter) ----------------------------------------------

var _mat_path: StandardMaterial3D
var _mat_plaza: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_leaf: StandardMaterial3D
var _mat_trunk: StandardMaterial3D
var _mat_lamp: StandardMaterial3D


func _make_mat(color: Color, roughness: float = 0.95, emission: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.6
	return m


func _add_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	inst.rotation.y = rot_y
	parent.add_child(inst)
	return inst


func _add_disc(parent: Node3D, node_name: String, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.06
	mesh.radial_segments = 28
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	parent.add_child(inst)
	return inst


func _build_paths() -> void:
	_mat_path = _make_mat(Color(0.55, 0.53, 0.5))
	_mat_plaza = _make_mat(Color(0.6, 0.57, 0.52))
	_mat_metal = _make_mat(Color(0.35, 0.36, 0.4), 0.5)

	var root := Node3D.new()
	root.name = "Placeholder_Paths"
	add_child(root)

	# Eingangs-Vorplatz (deckt Gate- und Entrance-Knoten ab)
	_add_box(root, "Path_EntranceApron", Vector3(14, 0.06, 10), Vector3(0, 0.03, 23), _mat_path)
	# Platzscheiben Sued und Mitte
	_add_disc(root, "Plaza_South", 6.5, Vector3(0, 0.03, 8), _mat_plaza)
	_add_disc(root, "Plaza_Center", 7.5, Vector3(0, 0.03, -18), _mat_plaza)
	# Querweg auf Hoehe plaza_center (West <-> Ost, Riesenrad bis Fotopunkt)
	_add_box(root, "Path_Cross", Vector3(44, 0.06, 5), Vector3(-4, 0.03, -18), _mat_path)
	# West-Abzweig zur Achterbahn-Station (Queue-Bereich)
	_add_box(root, "Path_WestSpur", Vector3(5, 0.06, 12), Vector3(-6, 0.03, -23), _mat_path)
	# Abzweig zum Food-Stand
	_add_box(root, "Path_FoodSpur", Vector3(9, 0.06, 4.5), Vector3(4.5, 0.03, -13), _mat_path)
	# Abzweig zum Kiosk
	_add_box(root, "Path_KioskSpur", Vector3(8, 0.06, 4), Vector3(4, 0.03, 10.5), _mat_path)
	# Warteschlangen-Flaeche vor der Station
	_add_box(root, "Queue_Pad", Vector3(6, 0.06, 8), Vector3(-6, 0.03, -23.5), _mat_plaza)
	# Warteschlangen-Gelaender (zwei Reihen, lassen die Slot-Linie frei)
	_add_box(root, "Queue_Rail_L", Vector3(0.1, 0.5, 5.0), Vector3(-7.3, 0.28, -24.0), _mat_metal)
	_add_box(root, "Queue_Rail_R", Vector3(0.1, 0.5, 5.0), Vector3(-4.7, 0.28, -24.0), _mat_metal)


func _build_deco() -> void:
	_mat_wood = _make_mat(Color(0.42, 0.3, 0.18))
	_mat_leaf = _make_mat(Color(0.16, 0.42, 0.18), 1.0)
	_mat_trunk = _make_mat(Color(0.4, 0.26, 0.14), 1.0)
	_mat_lamp = _make_mat(Color(1.0, 0.85, 0.55), 0.4, true)
	_mat_metal = _make_mat(Color(0.3, 0.3, 0.33), 0.5)

	var root := Node3D.new()
	root.name = "Placeholder_Deco"
	add_child(root)

	# Baeume (Stamm + Kugelkrone) entlang der Wege, abseits der Wegflaechen
	var tree_positions: Array = [
		Vector3(-12, 0, 14), Vector3(12.5, 0, 16), Vector3(-12, 0, -2),
		Vector3(16, 0, -6), Vector3(-18, 0, -30), Vector3(10, 0, -30),
		Vector3(20, 0, -24), Vector3(-26, 0, -12), Vector3(24, 0, 4),
		Vector3(-16, 0, 24), Vector3(18, 0, 26), Vector3(-24, 0, -26),
	]
	var idx := 0
	for p in tree_positions:
		idx += 1
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.18
		trunk.bottom_radius = 0.24
		trunk.height = 1.6
		trunk.radial_segments = 8
		var trunk_inst := MeshInstance3D.new()
		trunk_inst.name = "Tree%d_Trunk" % idx
		trunk_inst.mesh = trunk
		trunk_inst.material_override = _mat_trunk
		trunk_inst.position = p + Vector3(0, 0.8, 0)
		root.add_child(trunk_inst)
		var top := SphereMesh.new()
		top.radius = 1.3
		top.height = 2.6
		top.radial_segments = 12
		top.rings = 8
		var top_inst := MeshInstance3D.new()
		top_inst.name = "Tree%d_Top" % idx
		top_inst.mesh = top
		top_inst.material_override = _mat_leaf
		top_inst.position = p + Vector3(0, 2.9, 0)
		root.add_child(top_inst)

	# Baenke an den Plaetzen (Sitzflaeche + Lehne, stark vereinfacht)
	var bench_data: Array = [
		[Vector3(3.6, 0, 4), 0.0], [Vector3(-3.6, 0, -13), 0.0],
		[Vector3(3.6, 0, -22), 0.0], [Vector3(-11, 0, -14.5), 0.6],
	]
	idx = 0
	for b in bench_data:
		idx += 1
		_add_box(root, "Bench%d_Seat" % idx, Vector3(2.0, 0.12, 0.5), b[0] + Vector3(0, 0.45, 0), _mat_wood, b[1])
		_add_box(root, "Bench%d_Back" % idx, Vector3(2.0, 0.5, 0.1), b[0] + Vector3(0, 0.75, -0.22), _mat_wood, b[1])

	# Lampen (Pfosten + Leuchtkugel-Platzhalter) an Hauptweg und Plaetzen
	var lamp_positions: Array = [
		Vector3(3.4, 0, 14), Vector3(-3.4, 0, -2), Vector3(3.4, 0, -12),
		Vector3(-3.4, 0, -25), Vector3(-11, 0, -15), Vector3(11, 0, -21),
	]
	idx = 0
	for p in lamp_positions:
		idx += 1
		var pole := CylinderMesh.new()
		pole.top_radius = 0.06
		pole.bottom_radius = 0.08
		pole.height = 3.4
		pole.radial_segments = 8
		var pole_inst := MeshInstance3D.new()
		pole_inst.name = "Lamp%d_Pole" % idx
		pole_inst.mesh = pole
		pole_inst.material_override = _mat_metal
		pole_inst.position = p + Vector3(0, 1.7, 0)
		root.add_child(pole_inst)
		var bulb := SphereMesh.new()
		bulb.radius = 0.22
		bulb.height = 0.44
		bulb.radial_segments = 10
		bulb.rings = 6
		var bulb_inst := MeshInstance3D.new()
		bulb_inst.name = "Lamp%d_Bulb" % idx
		bulb_inst.mesh = bulb
		bulb_inst.material_override = _mat_lamp
		bulb_inst.position = p + Vector3(0, 3.5, 0)
		root.add_child(bulb_inst)
