class_name ParkwerkWorldBuilder
extends RefCounted
## Baut die feste Park-Welt: Gelaende, Strassennetz (passend zum
## ParkwerkPathNetwork), Eingangsbereich mit Tor und Schriftzug, Zaun,
## Lampen und Rand-Begruenung. Alles Godot-Primitive mit Materialien;
## die baubaren Objekte kommen aus der ParkwerkFactory.

var dusk_lights: Array = []  # OmniLight3D an den Plaetzen (abends an)


func _mat(color: Color, rough: float = 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _box(parent: Node, node_name: String, size: Vector3, pos: Vector3, material: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	inst.rotation.y = rot_y
	parent.add_child(inst)
	return inst


func _cyl(parent: Node, node_name: String, r_top: float, r_bottom: float, h: float, pos: Vector3, material: Material, segments: int = 16) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bottom
	mesh.height = h
	mesh.radial_segments = segments
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	parent.add_child(inst)
	return inst


func _sphere_wo(parent: Node, node_name: String, r: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	parent.add_child(inst)
	return inst


func build(parent: Node3D) -> void:
	var world := Node3D.new()
	world.name = "World"
	parent.add_child(world)
	_build_ground(world)
	_build_streets(world)
	_build_entrance(world)
	_build_fence(world)
	_build_greenery(world)


## Textur-Material (CC0, ambientCG) mit Triplanar-Mapping, damit die
## Kachelung weltbasiert und ohne Verzerrung auf allen Flaechen sitzt.
## Faellt sauber auf ein Farbmaterial zurueck, wenn die Datei fehlt.
func _tex_mat(base: String, tint: Color, tri_scale: float = 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var color_path := "res://Assets/Textures/ambientCG/%s/%s_1K-JPG_Color.jpg" % [base, base]
	var normal_path := "res://Assets/Textures/ambientCG/%s/%s_1K-JPG_NormalGL.jpg" % [base, base]
	var rough_path := "res://Assets/Textures/ambientCG/%s/%s_1K-JPG_Roughness.jpg" % [base, base]
	if ResourceLoader.exists(color_path):
		m.albedo_texture = load(color_path)
		m.albedo_color = tint
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(tri_scale, tri_scale, tri_scale)
		if ResourceLoader.exists(normal_path):
			m.normal_enabled = true
			m.normal_texture = load(normal_path)
			m.normal_scale = 0.6
		if ResourceLoader.exists(rough_path):
			m.roughness_texture = load(rough_path)
		m.roughness = 1.0
	else:
		m.albedo_color = tint
		m.roughness = 1.0
	return m


## Farbkorrektur fuer Kenney-FBX-Baeume: Blatt-Oberflaechen (Gruen-Kanal
## dominant) bekommen Blattmaterial, alle anderen Stammaterial.
static func fix_tree_colors(inst: Node, leaf_mat: Material, trunk_mat: Material) -> void:
	var stack: Array = [inst]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				for si in mi.mesh.get_surface_count():
					var m := mi.mesh.surface_get_material(si)
					var is_leaf := false
					if m is StandardMaterial3D:
						var a := (m as StandardMaterial3D).albedo_color
						is_leaf = a.g >= a.r and a.g >= a.b
					mi.set_surface_override_material(si, leaf_mat if is_leaf else trunk_mat)
		for c in node.get_children():
			stack.append(c)


func _build_ground(parent: Node) -> void:
	# Gras: echte CC0-Textur (ambientCG Grass001), triplanar gekachelt
	var grass := _tex_mat("Grass001", Color(0.75, 0.9, 0.7), 0.32)
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.collision_layer = 1
	ground.collision_mask = 0
	parent.add_child(ground)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(240, 1, 240)
	var inst := MeshInstance3D.new()
	inst.name = "Grass"
	inst.mesh = mesh
	inst.material_override = grass
	inst.position = Vector3(0, -0.5, 0)
	ground.add_child(inst)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(240, 1, 240)
	shape.shape = box
	shape.position = Vector3(0, -0.5, 0)
	ground.add_child(shape)


func _build_streets(parent: Node) -> void:
	var asphalt := _tex_mat("Asphalt019", Color(0.62, 0.62, 0.66), 0.3)
	var paving := ParkwerkFactory.tex_ph("square_cobblestone", Color(0.98, 0.95, 0.9), Vector3(0.28, 0.28, 0.28), true)
	var curb_m := _tex_mat("Concrete034", Color(0.92, 0.92, 0.94), 0.35)
	var root := Node3D.new()
	root.name = "Streets"
	parent.add_child(root)
	# Hauptstrasse
	_box(root, "MainStreet", Vector3(7, 0.06, 140), Vector3(0, 0.03, -18), asphalt)
	# Querstrassen
	for z in ParkwerkPathNetwork.CROSS_ZS:
		_box(root, "CrossStreet", Vector3(136, 0.06, 7), Vector3(0, 0.03, z), asphalt)
	# Bordsteine entlang aller Strassen (heben die Wege vom Rasen ab)
	for sx in [-3.68, 3.68]:
		_box(root, "Curb", Vector3(0.36, 0.1, 140), Vector3(sx, 0.05, -18), curb_m)
	for z in ParkwerkPathNetwork.CROSS_ZS:
		for sz in [-3.68, 3.68]:
			_box(root, "Curb", Vector3(136, 0.1, 0.36), Vector3(0, 0.05, z + sz), curb_m)
	# Plaetze an den Kreuzungen (mit dunkler Randfassung) + Eingang
	var plaza_edge := _mat(Color(0.32, 0.3, 0.28), 0.95)
	for z in [24.0, -8.0, -40.0, -72.0]:
		_cyl(root, "PlazaEdge", 8.3, 8.3, 0.05, Vector3(0, 0.026, z), plaza_edge, 26)
		_cyl(root, "Plaza", 7.5, 7.5, 0.07, Vector3(0, 0.035, z), paving, 26)
	_box(root, "EntranceApron", Vector3(18, 0.06, 16), Vector3(0, 0.03, 44), ParkwerkFactory.tex_ph("stone_pavers", Color(0.98, 0.96, 0.92), Vector3(0.3, 0.3, 0.3), true))
	# Laternen entlang der Hauptstrasse: echtes Poly-Haven-Modell + Licht
	var bulb_m := StandardMaterial3D.new()
	bulb_m.albedo_color = Color(1.0, 0.86, 0.55)
	bulb_m.emission_enabled = true
	bulb_m.emission = Color(1.0, 0.8, 0.45)
	bulb_m.emission_energy_multiplier = 1.6
	var lamp_path := "res://Assets/Models/PolyHaven/street_lamp_01/street_lamp_01_1k.gltf"
	var lamp_zs: Array = [36.0, 16.0, 0.0, -16.0, -32.0, -48.0, -64.0, -80.0]
	for i in lamp_zs.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := Vector3(side * 4.6, 0, lamp_zs[i])
		var lamp := ParkwerkFactory.place_model(root, "StreetLamp", lamp_path, p, 1.0, PI if side > 0.0 else 0.0)
		if lamp == null:
			_cyl(root, "LampPole", 0.06, 0.08, 3.6, p + Vector3(0, 1.8, 0), _mat(Color(0.22, 0.23, 0.26), 0.5), 8)
		var bulb_mesh := SphereMesh.new()
		bulb_mesh.radius = 0.16
		bulb_mesh.height = 0.32
		var bulb := MeshInstance3D.new()
		bulb.mesh = bulb_mesh
		bulb.material_override = bulb_m
		bulb.position = p + Vector3(-side * 0.28, 3.66, 0)
		root.add_child(bulb)
		var omni := OmniLight3D.new()
		omni.position = p + Vector3(-side * 0.28, 3.6, 0)
		omni.light_color = Color(1.0, 0.8, 0.5)
		omni.light_energy = 0.0
		omni.omni_range = 11.0
		root.add_child(omni)
		dusk_lights.append(omni)
	for z in [24.0, -8.0, -40.0, -72.0]:
		var omni := OmniLight3D.new()
		omni.position = Vector3(0, 6.5, z)
		omni.light_color = Color(1.0, 0.82, 0.55)
		omni.light_energy = 0.0
		omni.omni_range = 26.0
		root.add_child(omni)
		dusk_lights.append(omni)
	# Sitzmodule + Pflanzkaesten an den Plaetzen (Deko-Dichte)
	var seat_path := "res://Assets/Models/PolyHaven/modular_street_seating/modular_street_seating_1k.gltf"
	var planter_path := "res://Assets/Models/PolyHaven/planter_box_01/planter_box_01_1k.gltf"
	for z in [24.0, -8.0, -40.0, -72.0]:
		for sx in [-6.4, 6.4]:
			ParkwerkFactory.place_model(root, "PlazaSeat", seat_path, Vector3(sx, 0.05, z), 1.0, PI / 2.0 if sx < 0.0 else -PI / 2.0)
		for cx in [-8.6, 8.6]:
			for cz in [-5.6, 5.6]:
				ParkwerkFactory.place_model(root, "Planter", planter_path, Vector3(cx, 0.05, z + cz), 1.7, 0.3 if cx > 0.0 else -0.3)


func _build_entrance(parent: Node) -> void:
	var root := Node3D.new()
	root.name = "Entrance"
	parent.add_child(root)
	var purple := ParkwerkFactory.tex_acg("Concrete034", Color(0.62, 0.4, 0.95), Vector3(1, 3, 1))
	var gold := _mat(Color(0.9, 0.7, 0.25), 0.4)
	for sx in [-5.5, 5.5]:
		_box(root, "Pillar", Vector3(1.3, 7.5, 1.3), Vector3(sx, 3.75, 44), purple)
		_box(root, "PillarCap", Vector3(1.7, 0.5, 1.7), Vector3(sx, 7.7, 44), gold)
		_sphere_wo(root, "PillarBall", 0.42, Vector3(sx, 8.35, 44), gold)
	_box(root, "Beam", Vector3(13.5, 1.4, 1.5), Vector3(0, 7.0, 44), purple)
	var lbl := Label3D.new()
	lbl.name = "ParkSign"
	lbl.text = "PARKWERK"
	lbl.font_size = 220
	lbl.pixel_size = 0.01
	lbl.modulate = Color(1.0, 0.85, 0.3)
	lbl.outline_size = 20
	lbl.outline_modulate = Color(0.15, 0.05, 0.25)
	lbl.position = Vector3(0, 7.0, 44.85)
	root.add_child(lbl)
	# Lichterkette unter dem Torbalken
	ParkwerkFactory.bulb_line(root, Vector3(-6.2, 6.22, 44.8), Vector3(6.2, 6.22, 44.8), 13, 0.3, ParkwerkFactory.glow_mats())
	# Echte Eisentor-Fluegel (Poly Haven), leicht geoeffnet
	var gate_path := "res://Assets/Models/PolyHaven/large_iron_gate/large_iron_gate_1k.gltf"
	ParkwerkFactory.place_model(root, "GateL", gate_path, Vector3(-4.9, 0.05, 51.6), 1.25, 0.5)
	ParkwerkFactory.place_model(root, "GateR", gate_path, Vector3(4.9, 0.05, 51.6), 1.25, PI - 0.5)
	# Kassenhaeuschen links/rechts vom Tor (Holz + Ziegeldach)
	var booth_m := ParkwerkFactory.tex_ph("wood_planks", Color(1.05, 0.98, 0.9), Vector3(2, 2, 2))
	var booth_roof := ParkwerkFactory.tex_ph("clay_roof_tiles", Color(1.1, 0.8, 0.7), Vector3(2, 1, 2))
	for sx in [-3.2, 3.2]:
		_box(root, "TicketBooth", Vector3(2.2, 2.6, 2.2), Vector3(sx, 1.3, 47.5), booth_m)
		_box(root, "BoothRoof", Vector3(2.7, 0.25, 2.7), Vector3(sx, 2.75, 47.5), booth_roof)
	# Drehkreuz-Andeutung
	for sx in [-1.4, 0.0, 1.4]:
		_cyl(root, "Turnstile", 0.09, 0.09, 1.1, Vector3(sx, 0.55, 44), _mat(Color(0.6, 0.62, 0.66), 0.4), 8)
	# Pflanzkuebel + Topfpflanzen flankieren den Vorplatz
	var pot_path := "res://Assets/Models/PolyHaven/potted_plant_01/potted_plant_01_1k.gltf"
	var planter_path := "res://Assets/Models/PolyHaven/planter_box_01/planter_box_01_1k.gltf"
	for sx in [-7.6, 7.6]:
		ParkwerkFactory.place_model(root, "EntrancePlanter", planter_path, Vector3(sx, 0.05, 41.5), 1.9, 0.0)
		ParkwerkFactory.place_model(root, "EntrancePot", pot_path, Vector3(sx * 0.82, 0.05, 45.5), 1.6, 0.8)


func _build_fence(parent: Node) -> void:
	var root := Node3D.new()
	root.name = "Fence"
	parent.add_child(root)
	var rail_m := _mat(Color(0.3, 0.32, 0.36), 0.6)
	var post_m := _mat(Color(0.24, 0.25, 0.28), 0.5)
	# Seiten: West/Ost (x = +/-100, z von -100 bis 52), Nord (z=-100), Sued (z=52, mit Torluecke)
	_fence_run(root, Vector3(-100, 0, -100), Vector3(-100, 0, 52), rail_m, post_m)
	_fence_run(root, Vector3(100, 0, -100), Vector3(100, 0, 52), rail_m, post_m)
	_fence_run(root, Vector3(-100, 0, -100), Vector3(100, 0, -100), rail_m, post_m)
	_fence_run(root, Vector3(-100, 0, 52), Vector3(-6.5, 0, 52), rail_m, post_m)
	_fence_run(root, Vector3(6.5, 0, 52), Vector3(100, 0, 52), rail_m, post_m)


func _fence_run(parent: Node, from: Vector3, to: Vector3, rail_m: Material, post_m: Material) -> void:
	var len := from.distance_to(to)
	var mid := (from + to) * 0.5
	var yaw := atan2(to.x - from.x, to.z - from.z)
	for y in [0.65, 1.25]:
		var rail := _box(parent, "Rail", Vector3(0.08, 0.1, len), Vector3(mid.x, y, mid.z), rail_m)
		rail.rotation.y = yaw
	var steps := int(len / 9.0)
	for i in range(steps + 1):
		var p := from.lerp(to, float(i) / float(maxi(steps, 1)))
		_cyl(parent, "Post", 0.07, 0.07, 1.5, Vector3(p.x, 0.75, p.z), post_m, 6)


func _build_greenery(parent: Node) -> void:
	var root := Node3D.new()
	root.name = "Greenery"
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	var nature := "res://Assets/Models/Kenney/Nature_Kit_(2.1)/Models/GLTF format/"
	var seed_i := 0
	# Hilfsfunktion als Lambda-Ersatz: Baum mit Streuung setzen
	var placed: Array = []
	# 1) Reihen entlang der Hauptstrasse (Allee), Luecken an den Plaetzen
	for z in range(36, -86, -11):
		for side in [-1.0, 1.0]:
			var pz := float(z) + rng.randf_range(-1.6, 1.6)
			var near_plaza := false
			for cz in [24.0, -8.0, -40.0, -72.0]:
				if absf(pz - cz) < 8.5:
					near_plaza = true
			if near_plaza:
				continue
			seed_i += 1
			var t := ParkwerkFactory.make_tree(root, seed_i * 13 + 5)
			if t != null:
				t.position = Vector3(side * (6.6 + rng.randf_range(-0.5, 0.7)), 0, pz)
				placed.append(t.position)
	# 2) Reihen entlang der Querstrassen
	for cz in ParkwerkPathNetwork.CROSS_ZS:
		for x in range(-62, 66, 13):
			for side in [-1.0, 1.0]:
				var px := float(x) + rng.randf_range(-1.8, 1.8)
				if absf(px) < 10.0:
					continue
				seed_i += 1
				var t := ParkwerkFactory.make_tree(root, seed_i * 17 + 9)
				if t != null:
					t.position = Vector3(px, 0, cz + side * (6.4 + rng.randf_range(-0.4, 0.8)))
					placed.append(t.position)
	# 3) Haine: Gruppen statt Gleichverteilung (Zentren + Streuradius)
	var groves: Array = [
		[Vector2(-34, 26), 6], [Vector2(38, -30), 6], [Vector2(-52, -60), 7],
		[Vector2(56, 14), 5], [Vector2(-72, -16), 6], [Vector2(74, -66), 6],
		[Vector2(26, 42), 4], [Vector2(-24, -92), 5], [Vector2(88, 34), 4],
	]
	for g in groves:
		var center: Vector2 = g[0]
		var count: int = g[1]
		for k in count:
			var off := Vector2(rng.randf_range(-7.5, 7.5), rng.randf_range(-7.5, 7.5))
			seed_i += 1
			var t := ParkwerkFactory.make_tree(root, seed_i * 23 + 2)
			if t != null:
				t.position = Vector3(center.x + off.x, 0, center.y + off.y)
				placed.append(t.position)
			# Unterholz: Busch/Fels/Grasbueschel am Baumfuss
			if k % 2 == 0:
				var bush := ParkwerkFactory.place_model(root, "Bush", nature + "plant_bushLarge.glb",
					Vector3(center.x + off.x + rng.randf_range(-1.6, 1.6), 0, center.y + off.y + rng.randf_range(-1.6, 1.6)), rng.randf_range(2.4, 3.4), rng.randf() * TAU)
				if bush != null:
					bush.position.y = 0
			if k % 3 == 0:
				ParkwerkFactory.place_model(root, "Rock", nature + "rock_smallA.glb",
					Vector3(center.x + off.x + rng.randf_range(-2.2, 2.2), 0, center.y + off.y + rng.randf_range(-2.2, 2.2)), rng.randf_range(1.8, 3.0), rng.randf() * TAU)
	# 4) Randbepflanzung innen am Zaun (locker, mit Luecken)
	for x in range(-92, 94, 14):
		seed_i += 1
		var t := ParkwerkFactory.make_tree(root, seed_i * 31 + 4)
		if t != null:
			t.position = Vector3(float(x) + rng.randf_range(-2.5, 2.5), 0, -94.0 + rng.randf_range(-1.5, 1.5))
	for z in range(-88, 44, 14):
		for side in [-1.0, 1.0]:
			seed_i += 1
			var t := ParkwerkFactory.make_tree(root, seed_i * 37 + 6)
			if t != null:
				t.position = Vector3(side * 94.0 + rng.randf_range(-1.5, 1.5), 0, float(z) + rng.randf_range(-2.5, 2.5))
	# 5) Hecken-Reihe innen an der Suedgrenze (Eingangsbereich frei lassen)
	for x in range(-90, 92, 6):
		if absf(float(x)) < 10.0:
			continue
		ParkwerkFactory.place_model(root, "Hedge", nature + "plant_bushLarge.glb", Vector3(float(x) + rng.randf_range(-0.7, 0.7), 0, 49.6), rng.randf_range(3.4, 4.4), rng.randf() * TAU)
	# 6) Felswand-Akzente in den Rueck-Ecken + Picknick-Ecke am Food-Bereich
	var rock_face := "res://Assets/Models/PolyHaven/rock_face_01/rock_face_01_1k.gltf"
	ParkwerkFactory.place_model(root, "RockFace", rock_face, Vector3(-93, 0, -90), 1.5, 0.7)
	ParkwerkFactory.place_model(root, "RockFace", rock_face, Vector3(93, 0, -88), 1.3, -0.9)
	var picnic := "res://Assets/Models/PolyHaven/wooden_picnic_table/wooden_picnic_table_1k.gltf"
	var tables := "res://Assets/Models/PolyHaven/outdoor_table_chair_set_01/outdoor_table_chair_set_01_1k.gltf"
	ParkwerkFactory.place_model(root, "PicnicTable", picnic, Vector3(17.5, 0, -24), 0.95, 0.4)
	ParkwerkFactory.place_model(root, "PicnicTable", picnic, Vector3(20.5, 0, -29), 0.95, -0.5)
	ParkwerkFactory.place_model(root, "TableSet", tables, Vector3(-17, 0, 22), 1.15, 0.9)
	ParkwerkFactory.place_model(root, "TableSet", tables, Vector3(-20, 0, 18), 1.15, -0.4)
