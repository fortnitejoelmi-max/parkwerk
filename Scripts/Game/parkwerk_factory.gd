class_name ParkwerkFactory
extends RefCounted
## Baut die sichtbaren Modelle aller Katalog-Objekte aus Godot-Primitiven
## mit abgestimmten Farbmaterialien (Platzhalter-Modelle, ehrlich als
## solche benannt - keine Fremd-Assets). Erzeugt ParkwerkPlaceable-Knoten
## inkl. Sitzankern, Animations-Teilen, Kollision und Namensschild.

static var _mats: Dictionary = {}


static func mat(color: Color, rough: float = 0.85, metal: float = 0.0, emission_energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var key := "%s|%f|%f|%f|%f" % [color.to_html(), rough, metal, emission_energy, alpha]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var c := color
	c.a = alpha
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission_energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


# --- Visual-Helfer (Visual-Pass 2026-12-21): echte CC0-Texturen/-Modelle -------------

static var _tex_cache: Dictionary = {}
static var _scene_cache: Dictionary = {}


## ambientCG-PBR-Material (Color/NormalGL/Roughness). uv_scale = Wiederholungen
## pro Flaeche (nicht-triplanar) bzw. Weltmassstab (triplanar).
static func tex_acg(base: String, tint: Color, uv_scale: Vector3 = Vector3(1, 1, 1), triplanar: bool = false) -> StandardMaterial3D:
	var key := "acg|%s|%s|%s|%s" % [base, tint.to_html(), str(uv_scale), str(triplanar)]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var m := StandardMaterial3D.new()
	var dir := "res://Assets/Textures/ambientCG/%s/" % base
	var color_path := dir + base + "_1K-JPG_Color.jpg"
	if ResourceLoader.exists(color_path):
		m.albedo_texture = load(color_path)
		m.albedo_color = tint
		if triplanar:
			m.uv1_triplanar = true
		m.uv1_scale = uv_scale
		var npath := dir + base + "_1K-JPG_NormalGL.jpg"
		if ResourceLoader.exists(npath):
			m.normal_enabled = true
			m.normal_texture = load(npath)
			m.normal_scale = 0.55
		var rpath := dir + base + "_1K-JPG_Roughness.jpg"
		if ResourceLoader.exists(rpath):
			m.roughness_texture = load(rpath)
		m.roughness = 1.0
	else:
		m.albedo_color = tint
		m.roughness = 0.95
	_tex_cache[key] = m
	return m


## Poly-Haven-PBR-Material (diff/nor_gl/rough, optional arm fuer Metall).
static func tex_ph(base: String, tint: Color, uv_scale: Vector3 = Vector3(1, 1, 1), triplanar: bool = false, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "ph|%s|%s|%s|%s|%f" % [base, tint.to_html(), str(uv_scale), str(triplanar), metallic]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var m := StandardMaterial3D.new()
	var dir := "res://Assets/Textures/PolyHaven/%s/" % base
	var color_path := dir + base + "_diff_1k.jpg"
	if ResourceLoader.exists(color_path):
		m.albedo_texture = load(color_path)
		m.albedo_color = tint
		if triplanar:
			m.uv1_triplanar = true
		m.uv1_scale = uv_scale
		var npath := dir + base + "_nor_gl_1k.jpg"
		if ResourceLoader.exists(npath):
			m.normal_enabled = true
			m.normal_texture = load(npath)
			m.normal_scale = 0.55
		var rpath := dir + base + "_rough_1k.jpg"
		if ResourceLoader.exists(rpath):
			m.roughness_texture = load(rpath)
		m.roughness = 1.0
		m.metallic = metallic
	else:
		m.albedo_color = tint
		m.roughness = 0.95
		m.metallic = metallic
	_tex_cache[key] = m
	return m


## Laedt eine Modell-Szene (GLB/glTF) mit Cache; null, wenn nicht vorhanden.
static func model(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path]
	var sc: PackedScene = null
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is PackedScene:
			sc = res
	_scene_cache[path] = sc
	return sc


## Instanziiert ein Modell unter parent; gibt die Instanz oder null zurueck.
static func place_model(parent: Node, node_name: String, path: String, pos: Vector3, p_scale: float = 1.0, rot_y: float = 0.0) -> Node3D:
	var sc := model(path)
	if sc == null:
		return null
	var inst: Node3D = sc.instantiate()
	inst.name = node_name
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3.ONE * p_scale
	parent.add_child(inst)
	return inst


## Kleine Leuchtkugel (Lichterketten / Akzente).
static func _bulb(parent: Node, node_name: String, pos: Vector3, r: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 8
	mesh.rings = 6
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	parent.add_child(inst)
	return inst


## Ring aus Leuchtkugeln (Karussell/Riesenrad/Autoscooter), Farben im Wechsel.
static func bulb_ring(parent: Node, center: Vector3, radius: float, count: int, mats: Array) -> void:
	for i in count:
		var a := TAU * float(i) / float(count)
		_bulb(parent, "Bulb", center + Vector3(cos(a) * radius, 0, sin(a) * radius), 0.09,
			mats[i % mats.size()])


## Lichterkette zwischen zwei Punkten mit Durchhang (Eingang/Stände).
static func bulb_line(parent: Node, a: Vector3, b: Vector3, count: int, sag: float, mats: Array) -> void:
	for i in count:
		var t := float(i) / float(maxi(count - 1, 1))
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * sag
		_bulb(parent, "Bulb", p, 0.085, mats[i % mats.size()])


## Farbige Leucht-Materialien fuer Fahrgeschaeft-Lichter.
static func glow_mats() -> Array:
	return [
		mat(Color(1.0, 0.82, 0.45), 0.4, 0.0, 2.4),
		mat(Color(1.0, 0.35, 0.3), 0.4, 0.0, 2.2),
		mat(Color(0.35, 0.75, 1.0), 0.4, 0.0, 2.2),
		mat(Color(0.45, 1.0, 0.55), 0.4, 0.0, 2.0),
	]


static func _box(parent: Node, node_name: String, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	inst.rotation = rot
	parent.add_child(inst)
	return inst


static func _cyl(parent: Node, node_name: String, r_top: float, r_bottom: float, h: float, pos: Vector3, material: Material, segments: int = 20, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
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
	inst.rotation = rot
	parent.add_child(inst)
	return inst


static func _sphere(parent: Node, node_name: String, r: float, pos: Vector3, material: Material) -> MeshInstance3D:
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


static func _torus(parent: Node, node_name: String, r_in: float, r_out: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = r_in
	mesh.outer_radius = r_out
	mesh.rings = 28
	mesh.ring_segments = 12
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	inst.rotation = rot
	parent.add_child(inst)
	return inst


static func _seat(parent: Node, pos: Vector3, rot_y: float = 0.0) -> Node3D:
	var s := Node3D.new()
	s.name = "Seat"
	s.position = pos
	s.rotation.y = rot_y
	parent.add_child(s)
	return s


# --- Haupt-Einstieg ---------------------------------------------------------------

static func create(item: Dictionary, ghost: bool = false) -> ParkwerkPlaceable:
	var root := ParkwerkPlaceable.new()
	root.item = item.duplicate()
	root.name = "Placeable_%s" % String(item.get("id", "obj"))
	var id := String(item.get("id", ""))
	match id:
		"carousel":
			_build_carousel(root)
		"ferris_wheel":
			_build_wheel(root)
		"bumper_cars":
			_build_bumper(root)
		"drop_tower":
			_build_tower(root)
		"coaster":
			_build_coaster(root)
		"food_stand":
			_build_shop(root, Color(0.85, 0.25, 0.2), Color(0.98, 0.95, 0.88), "food")
		"drink_stand":
			_build_shop(root, Color(0.15, 0.45, 0.85), Color(0.92, 0.96, 1.0), "drink")
		"souvenir_shop":
			_build_shop(root, Color(0.55, 0.25, 0.75), Color(0.96, 0.92, 0.85), "souvenir")
		"tree":
			_build_tree(root)
		"bench":
			_build_bench(root)
		"lamp":
			_build_lamp(root)
		"trash_bin":
			_build_bin(root)
		"flower_bed":
			_build_flowers(root)
		"fountain":
			_build_fountain(root)
	if not ghost:
		_add_collision(root, float(item.get("radius", 1.0)))
		_add_sign(root, item)
		root.seats = root.find_children("Seat*", "Node3D", true, false)
		# Sitzanker eindeutig benennen (fuer Debug/Inspektion)
		for i in root.seats.size():
			root.seats[i].name = "Seat%d" % i
	else:
		_apply_ghost(root)
	return root


static func _add_collision(root: ParkwerkPlaceable, radius: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 3  # Ebene 1 (Spieler) + Ebene 2 (Interaktions-Raycast)
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius * 0.92
	cyl.height = 5.0
	shape.shape = cyl
	shape.position = Vector3(0, 2.5, 0)
	body.add_child(shape)
	root.add_child(body)


static func _add_sign(root: ParkwerkPlaceable, item: Dictionary) -> void:
	if String(item.get("category", "")) == "deco":
		return
	var lbl := Label3D.new()
	lbl.name = "Sign"
	lbl.text = String(item.get("name", ""))
	lbl.font_size = 128
	lbl.pixel_size = 0.0085
	lbl.modulate = Color(1, 1, 1)
	lbl.outline_size = 14
	lbl.outline_modulate = Color(0, 0, 0, 0.85)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0, 3.6, float(item.get("radius", 1.0)) + 1.4)
	root.add_child(lbl)
	root.anim["sign"] = lbl


static func _apply_ghost(root: ParkwerkPlaceable) -> void:
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.35, 1.0, 0.4, 0.45)
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	root.set_meta("ghost_mat", gm)
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			(n as MeshInstance3D).material_override = gm
		for c in n.get_children():
			stack.append(c)


static func set_ghost_valid(root: ParkwerkPlaceable, valid: bool) -> void:
	if root.has_meta("ghost_mat"):
		var gm: StandardMaterial3D = root.get_meta("ghost_mat")
		gm.albedo_color = Color(0.35, 1.0, 0.4, 0.45) if valid else Color(1.0, 0.3, 0.25, 0.45)


# --- Attraktionen -------------------------------------------------------------------

static func _build_carousel(root: ParkwerkPlaceable) -> void:
	var base := tex_acg("Concrete034", Color(0.85, 0.85, 0.88), Vector3(3, 1, 3))
	var red := mat(Color(0.78, 0.16, 0.22), 0.6)
	var gold := mat(Color(0.9, 0.7, 0.25), 0.4, 0.5)
	var teal := mat(Color(0.1, 0.55, 0.55), 0.7)
	var wood_floor := tex_acg("WoodFloor051", Color(1.05, 0.95, 0.85), Vector3(3, 1, 3))
	_cyl(root, "Base", 5.0, 5.2, 0.3, Vector3(0, 0.15, 0), base, 28)
	var platform := Node3D.new()
	platform.name = "Platform"
	platform.position = Vector3(0, 0.3, 0)
	root.add_child(platform)
	_cyl(platform, "Floor", 4.4, 4.4, 0.18, Vector3(0, 0.09, 0), wood_floor, 28)
	_cyl(platform, "CenterPole", 0.32, 0.32, 4.4, Vector3(0, 2.2, 0), gold, 12)
	var horse_colors: Array = [Color(0.95, 0.9, 0.85), Color(0.6, 0.4, 0.25), Color(0.9, 0.6, 0.7), Color(0.5, 0.65, 0.9),
		Color(0.95, 0.85, 0.5), Color(0.7, 0.55, 0.85), Color(0.55, 0.8, 0.6), Color(0.9, 0.5, 0.35)]
	var base_ys: Array = []
	for i in 8:
		var a := TAU * float(i) / 8.0
		var hg := Node3D.new()
		hg.name = "Horse%d" % i
		hg.position = Vector3(sin(a) * 2.9, 0.18, cos(a) * 2.9)
		hg.rotation.y = a + PI / 2.0
		platform.add_child(hg)
		_cyl(hg, "Pole", 0.045, 0.045, 2.3, Vector3(0, 1.15, 0), gold, 8)
		var hm := mat(horse_colors[i], 0.65)
		_box(hg, "Body", Vector3(0.48, 0.5, 1.05), Vector3(0, 1.02, 0), hm)
		_box(hg, "Head", Vector3(0.26, 0.36, 0.5), Vector3(0, 1.32, 0.6), hm)
		_box(hg, "Saddle", Vector3(0.52, 0.12, 0.5), Vector3(0, 1.3, -0.05), red)
		var seat := _seat(hg, Vector3(0, 1.48, -0.05))
		base_ys.append(seat.position.y)
	root.anim["platform"] = platform
	root.anim["seat_base_y"] = base_ys
	# Dach (statisch) mit Ziegel-Textur + Zierleiste + Lichterring
	var roof_m := tex_ph("clay_roof_tiles", Color(1.15, 0.72, 0.62), Vector3(10, 2, 10))
	_cyl(root, "Roof", 0.3, 5.5, 2.1, Vector3(0, 6.15, 0), roof_m, 28)
	_torus(root, "Skirt", 4.75, 5.05, Vector3(0, 5.12, 0), red, Vector3(PI / 2.0, 0, 0))
	bulb_ring(root, Vector3(0, 5.02, 0), 4.9, 20, glow_mats())
	_cyl(root, "RoofPole", 0.16, 0.16, 5.4, Vector3(0, 3.0, 0), gold, 10)
	_sphere(root, "RoofTip", 0.32, Vector3(0, 7.35, 0), gold)


static func _build_wheel(root: ParkwerkPlaceable) -> void:
	var steel := tex_ph("metal_plate", Color(0.75, 0.78, 0.85), Vector3(2, 2, 2), false, 0.55)
	var pink := mat(Color(0.85, 0.25, 0.45), 0.5, 0.3)
	var deck := tex_ph("wood_planks", Color(1.0, 0.92, 0.8), Vector3(5, 1, 3))
	_box(root, "Deck", Vector3(11, 0.3, 7), Vector3(0, 0.15, 0), deck)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(root, "Leg", Vector3(0.45, 11.0, 0.45), Vector3(sx * 2.7, 4.9, sz * 1.1), steel, Vector3(0, 0, sx * 0.26))
	var pivot := Node3D.new()
	pivot.name = "WheelPivot"
	pivot.position = Vector3(0, 9.4, 0)
	root.add_child(pivot)
	_torus(pivot, "Rim", 6.0, 6.9, Vector3.ZERO, pink)
	_torus(pivot, "RimBack", 6.0, 6.9, Vector3(0, 0, -0.7), pink)
	_torus(pivot, "RimFront", 6.0, 6.9, Vector3(0, 0, 0.7), pink)
	# Leuchtkugeln auf der Felge (drehen mit dem Rad)
	for i in 16:
		var a := TAU * float(i) / 16.0
		_bulb(pivot, "RimBulb", Vector3(cos(a) * 6.45, sin(a) * 6.45, 0.85), 0.11, glow_mats()[i % glow_mats().size()])
	for i in 4:
		_cyl(pivot, "Spoke%d" % i, 0.1, 0.1, 12.6, Vector3.ZERO, steel, 8, Vector3(0, 0, float(i) * PI / 4.0))
	_cyl(pivot, "Hub", 0.6, 0.6, 1.3, Vector3.ZERO, steel, 14, Vector3(PI / 2.0, 0, 0))
	var cabin_colors: Array = [Color(0.95, 0.5, 0.15), Color(0.2, 0.6, 0.9), Color(0.9, 0.8, 0.2), Color(0.4, 0.8, 0.4),
		Color(0.85, 0.3, 0.6), Color(0.3, 0.75, 0.75), Color(0.95, 0.65, 0.3), Color(0.65, 0.5, 0.9)]
	var hangers: Array = []
	for i in 8:
		var a := TAU * float(i) / 8.0
		var h := Node3D.new()
		h.name = "Hanger%d" % i
		h.position = Vector3(cos(a) * 6.45, sin(a) * 6.45, 0)
		pivot.add_child(h)
		hangers.append(h)
		_box(h, "Arm", Vector3(0.16, 0.8, 0.16), Vector3(0, -0.4, 0), steel)
		var cm := mat(cabin_colors[i], 0.6)
		_box(h, "Cabin", Vector3(2.0, 1.6, 1.5), Vector3(0, -1.6, 0), cm)
		_box(h, "CabinRoof", Vector3(2.25, 0.16, 1.7), Vector3(0, -0.72, 0), steel)
		_seat(h, Vector3(-0.5, -1.2, 0))
		_seat(h, Vector3(0.5, -1.2, 0))
	root.anim["pivot"] = pivot
	root.anim["hangers"] = hangers


static func _build_bumper(root: ParkwerkPlaceable) -> void:
	var floor_m := tex_acg("MetalPlates013", Color(0.55, 0.62, 0.85), Vector3(5, 1, 5))
	var rim_m := mat(Color(0.8, 0.2, 0.25), 0.6)
	var roof_m := mat(Color(0.45, 0.25, 0.7), 0.7)
	var post_m := tex_ph("metal_plate", Color(0.8, 0.82, 0.88), Vector3(1, 3, 1), false, 0.55)
	_cyl(root, "Floor", 6.4, 6.4, 0.3, Vector3(0, 0.15, 0), floor_m, 30)
	_torus(root, "Rim", 5.95, 6.55, Vector3(0, 0.42, 0), rim_m, Vector3(PI / 2.0, 0, 0))
	for i in 4:
		var a := PI / 4.0 + float(i) * PI / 2.0
		_cyl(root, "Post%d" % i, 0.12, 0.12, 4.4, Vector3(sin(a) * 6.1, 2.2, cos(a) * 6.1), post_m, 10)
	_cyl(root, "Roof", 7.0, 7.0, 0.22, Vector3(0, 4.5, 0), roof_m, 30)
	_cyl(root, "RoofLight", 0.5, 0.5, 0.3, Vector3(0, 4.3, 0), mat(Color(1.0, 0.85, 0.5), 0.4, 0.0, 1.6), 12)
	bulb_ring(root, Vector3(0, 4.32, 0), 6.7, 18, glow_mats())
	var car_colors: Array = [Color(0.9, 0.25, 0.2), Color(0.2, 0.5, 0.95), Color(0.95, 0.75, 0.15),
		Color(0.3, 0.8, 0.35), Color(0.9, 0.45, 0.75), Color(0.95, 0.55, 0.15)]
	var cars: Array = []
	var states: Array = []
	for i in 6:
		var a := TAU * float(i) / 6.0
		var car := Node3D.new()
		car.name = "BumperCar%d" % i
		car.position = Vector3(sin(a) * 3.3, 0.3, cos(a) * 3.3)
		car.rotation.y = a + PI / 2.0
		root.add_child(car)
		var cm := mat(car_colors[i], 0.35, 0.3)
		_box(car, "Body", Vector3(1.15, 0.42, 1.75), Vector3(0, 0.28, 0), cm)
		_box(car, "Nose", Vector3(0.9, 0.3, 0.5), Vector3(0, 0.24, 0.95), cm)
		_box(car, "Back", Vector3(0.95, 0.55, 0.25), Vector3(0, 0.55, -0.62), mat(Color(0.12, 0.12, 0.14), 0.7))
		_seat(car, Vector3(0, 0.5, -0.1))
		cars.append(car)
		states.append({"heading": a + PI / 2.0})
	root.anim["cars"] = cars
	root.anim["car_states"] = states


static func _build_tower(root: ParkwerkPlaceable) -> void:
	var steel := tex_ph("metal_plate", Color(0.45, 0.65, 1.05), Vector3(3, 10, 3), false, 0.5)
	var red := mat(Color(0.85, 0.2, 0.2), 0.55)
	var base_m := tex_acg("Concrete034", Color(0.85, 0.85, 0.88), Vector3(3, 1, 3))
	_cyl(root, "Base", 3.2, 3.4, 0.4, Vector3(0, 0.2, 0), base_m, 24)
	_cyl(root, "Tower", 0.85, 1.0, 24.0, Vector3(0, 12.4, 0), steel, 16)
	# Vertikale Lichtleiste am Turm (leuchtet bei Nacht/Daemmerung sichtbar)
	_box(root, "LightStrip", Vector3(0.14, 21.0, 0.14), Vector3(0, 12.2, 1.02), mat(Color(1.0, 0.45, 0.3), 0.4, 0.0, 1.8))
	_box(root, "LightStrip2", Vector3(0.14, 21.0, 0.14), Vector3(0, 12.2, -1.02), mat(Color(0.4, 0.7, 1.0), 0.4, 0.0, 1.8))
	_box(root, "TopCap", Vector3(2.7, 1.2, 2.7), Vector3(0, 24.9, 0), red)
	_sphere(root, "Beacon", 0.3, Vector3(0, 25.8, 0), mat(Color(1.0, 0.3, 0.25), 0.4, 0.0, 2.0))
	var ring := Node3D.new()
	ring.name = "Ring"
	ring.position = Vector3(0, 1.2, 0)
	root.add_child(ring)
	_torus(ring, "RingMesh", 1.5, 2.3, Vector3.ZERO, red, Vector3(PI / 2.0, 0, 0))
	for i in 8:
		var a := TAU * float(i) / 8.0
		_bulb(ring, "RingBulb", Vector3(sin(a) * 1.95, 0.62, cos(a) * 1.95), 0.09, glow_mats()[i % glow_mats().size()])
	for i in 8:
		var a := TAU * float(i) / 8.0
		var pos := Vector3(sin(a) * 1.95, -0.1, cos(a) * 1.95)
		_box(ring, "Gondola%d" % i, Vector3(0.85, 1.0, 0.45), pos, steel, Vector3(0, a, 0))
		_seat(ring, Vector3(sin(a) * 2.0, 0.45, cos(a) * 2.0), a)
	root.anim["ring"] = ring


static func _build_coaster(root: ParkwerkPlaceable) -> void:
	var track_m := mat(Color(0.85, 0.45, 0.1), 0.5, 0.4)
	var tie_m := tex_ph("wood_planks", Color(0.8, 0.68, 0.55), Vector3(1, 1, 1))
	var support_m := tex_ph("metal_plate", Color(0.8, 0.82, 0.88), Vector3(1, 4, 1), false, 0.55)
	var station_m := tex_acg("WoodFloor051", Color(1.0, 0.95, 0.88), Vector3(4, 1, 2))
	var station_wall := tex_acg("Concrete034", Color(0.62, 0.68, 0.9), Vector3(4, 2, 4))
	# Station: Holzplattform auf Beton-Sockel, Ziegeldach, Gelaender, Lichterkette
	_box(root, "StationBase", Vector3(9.9, 0.28, 4.9), Vector3(-9.5, 0.14, 8), station_wall)
	_box(root, "StationPlatform", Vector3(9.5, 0.22, 4.5), Vector3(-9.5, 0.39, 8), station_m)
	_box(root, "StationRoof", Vector3(10.4, 0.22, 5.6), Vector3(-9.5, 4.35, 8), tex_ph("clay_roof_tiles", Color(1.1, 0.8, 0.7), Vector3(6, 1, 3)), Vector3(-0.06, 0, 0))
	for sx in [-13.8, -5.2]:
		for sz in [6.2, 9.8]:
			_cyl(root, "StationPost", 0.12, 0.12, 4.0, Vector3(sx, 2.3, sz), support_m, 8)
	# Gelaender an der Plattform-Vorderkante
	for gx in range(-14, -4, 2):
		_cyl(root, "RailPost", 0.045, 0.045, 0.95, Vector3(float(gx), 0.95, 10.05), support_m, 6)
	_box(root, "RailBar", Vector3(9.6, 0.07, 0.07), Vector3(-9.5, 1.42, 10.05), support_m)
	bulb_line(root, Vector3(-14.2, 4.15, 10.6), Vector3(-4.8, 4.15, 10.6), 9, 0.35, glow_mats())
	# Schienenkurve (geschlossene Schleife)
	var pts: Array = [
		Vector3(-13, 1.4, 8), Vector3(-6, 1.4, 8), Vector3(2, 12.5, 8), Vector3(8, 3.0, 5),
		Vector3(13, 2.2, -2), Vector3(8, 5.5, -9), Vector3(-2, 3.0, -11), Vector3(-11, 1.6, -4),
	]
	var curve := Curve3D.new()
	curve.bake_interval = 1.2
	var n := pts.size()
	for i in n:
		var prev: Vector3 = pts[(i - 1 + n) % n]
		var next: Vector3 = pts[(i + 1) % n]
		var tangent: Vector3 = (next - prev).normalized() * (prev.distance_to(next) * 0.18)
		curve.add_point(pts[i], -tangent, tangent)
	# Schleife schliessen: erster Punkt erneut mit gleichen Griffen
	var t0: Vector3 = (pts[1] - pts[n - 1]).normalized() * (pts[n - 1].distance_to(pts[1]) * 0.18)
	curve.add_point(pts[0], -t0, t0)
	var path := Path3D.new()
	path.name = "CoasterPath"
	path.curve = curve
	root.add_child(path)
	# Schienen + Schwellen aus der gebackenen Kurve
	var baked := curve.get_baked_points()
	var unit_box := BoxMesh.new()
	unit_box.size = Vector3.ONE
	for i in range(baked.size() - 1):
		var p1 := baked[i]
		var p2 := baked[i + 1]
		var mid := (p1 + p2) * 0.5
		var dir := (p2 - p1)
		var len := dir.length()
		if len < 0.01:
			continue
		dir /= len
		var up := Vector3.UP
		if absf(dir.dot(up)) > 0.95:
			up = Vector3(1, 0, 0)
		var basis := Basis.looking_at(dir, up)
		var tie := MeshInstance3D.new()
		tie.name = "Tie"
		tie.mesh = unit_box
		tie.material_override = tie_m
		tie.transform = Transform3D(basis, mid)
		tie.scale = Vector3(1.9, 0.12, 0.4)
		root.add_child(tie)
		for side_sign in [-1.0, 1.0]:
			var rail := MeshInstance3D.new()
			rail.name = "Rail"
			rail.mesh = unit_box
			rail.material_override = track_m
			rail.transform = Transform3D(basis, mid + basis.x * (0.55 * side_sign) + basis.y * 0.14)
			rail.scale = Vector3(0.14, 0.16, len)
			root.add_child(rail)
		if i % 6 == 0 and mid.y > 1.7:
			_cyl(root, "Support", 0.16, 0.2, mid.y, Vector3(mid.x, mid.y / 2.0, mid.z), support_m, 8)
	# Zug: zwei Wagen auf PathFollow3D
	var car_colors: Array = [Color(0.85, 0.2, 0.2), Color(0.2, 0.4, 0.9)]
	var cars: Array = []
	for ci in 2:
		var follow := PathFollow3D.new()
		follow.name = "Car%d" % (ci + 1)
		follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
		follow.loop = true
		path.add_child(follow)
		var cm := mat(car_colors[ci], 0.4, 0.3)
		_box(follow, "CarBody", Vector3(1.5, 0.6, 2.6), Vector3(0, 0.45, 0), cm)
		_box(follow, "CarFront", Vector3(1.3, 0.45, 0.6), Vector3(0, 0.38, 1.5), cm)
		for s in 3:
			_seat(follow, Vector3(0, 0.95, -0.75 + float(s) * 0.75))
		cars.append(follow)
	root.anim["curve"] = curve
	root.anim["car1"] = cars[0]
	root.anim["car2"] = cars[1]


# --- Shops ----------------------------------------------------------------------------

static func _build_shop(root: ParkwerkPlaceable, accent: Color, body_color: Color, kind: String) -> void:
	var accent_m := mat(accent, 0.6)
	var wood := tex_ph("wood_planks", Color(1.0, 0.9, 0.78), Vector3(3, 1, 1))
	var deck_m := tex_acg("WoodFloor051", Color(1.02, 0.96, 0.88), Vector3(3, 1, 3))
	# Holzdeck als Fundament
	_box(root, "Deck", Vector3(6.4, 0.14, 6.0), Vector3(0, 0.07, -0.2), deck_m)
	# Gebaeude-Koerper: echtes Kenney-City-Kit-Modell (je Shop ein Typ),
	# dahinter die funktionale Theke (Kassierer steht bei z=2.15 davor).
	var sub := "res://Assets/Models/Kenney/kenney_city-kit-suburban_2.0/Models/GLB format/"
	var com := "res://Assets/Models/Kenney/kenney_city-kit-commercial_2.1/Models/GLB format/"
	var bpath := ""
	var bscale := 3.1
	var bz := -1.5
	match kind:
		"food":
			bpath = sub + "building-type-b.glb"
			bscale = 3.1
		"drink":
			bpath = sub + "building-type-d.glb"
			bscale = 3.1
		"souvenir":
			bpath = com + "building-a.glb"
			bscale = 3.9
			bz = -1.7
	var building := place_model(root, "ShopBuilding", bpath, Vector3(0, 0.14, bz), bscale)
	if building == null:
		# Fallback: texturierter Koerper statt Farbklotz
		var body_m := tex_acg("Tiles107", body_color.lightened(0.25), Vector3(3, 2, 3))
		_box(root, "Body", Vector3(4.6, 2.7, 3.2), Vector3(0, 1.49, -0.9), body_m)
		_box(root, "Roof", Vector3(5.3, 0.18, 4.4), Vector3(0, 3.05, -0.5), tex_ph("clay_roof_tiles", Color(1.1, 0.8, 0.7), Vector3(4, 1, 3)), Vector3(-0.1, 0, 0))
	# Theke (funktional unveraendert) + Stand-Ueberdachung + Schild an der Fassade
	_box(root, "Counter", Vector3(4.6, 1.05, 0.9), Vector3(0, 0.52, 1.55), wood)
	_box(root, "Canopy", Vector3(5.4, 0.12, 2.4), Vector3(0, 2.78, 0.95), accent_m, Vector3(-0.3, 0, 0))
	for sx in [-2.45, 2.45]:
		_cyl(root, "CanopyPost", 0.05, 0.05, 2.35, Vector3(sx, 1.32, 1.85), mat(Color(0.3, 0.3, 0.34), 0.5, 0.6), 8)
	_box(root, "SignBoard", Vector3(3.6, 0.85, 0.14), Vector3(0, 2.35, 0.42), accent_m)
	# Kisten/Faesser als echte Modelle statt Holz-Wuerfel
	var crate_p := "res://Assets/Models/PolyHaven/wooden_crate_01/wooden_crate_01_1k.gltf"
	var barrel_p := "res://Assets/Models/PolyHaven/wine_barrel_01/wine_barrel_01_1k.gltf"
	if place_model(root, "Crate1", crate_p, Vector3(-3.0, 0.14, 0.7), 1.5, 0.4) == null:
		_box(root, "Crate1", Vector3(0.8, 0.8, 0.8), Vector3(-2.9, 0.54, 0.6), wood)
	if place_model(root, "Barrel1", barrel_p, Vector3(2.95, 0.14, 0.5), 1.0, 0.9) == null:
		_cyl(root, "Barrel1", 0.36, 0.36, 0.85, Vector3(2.95, 0.56, 0.5), mat(Color(0.45, 0.3, 0.18), 0.9), 12)
	place_model(root, "Barrel2", barrel_p, Vector3(2.9, 0.14, 1.35), 0.92, 2.1)
	match kind:
		"food":
			# Grillplatte + Warmlampen auf der Theke
			_box(root, "Grill", Vector3(2.2, 0.12, 0.7), Vector3(-0.8, 1.1, 1.55), mat(Color(0.15, 0.15, 0.17), 0.4, 0.6))
			for i in 3:
				_sphere(root, "WarmLamp", 0.11, Vector3(-1.4 + float(i) * 0.7, 1.75, 1.5), mat(Color(1.0, 0.6, 0.25), 0.4, 0.0, 1.5))
				_box(root, "Burger", Vector3(0.3, 0.18, 0.3), Vector3(-1.4 + float(i) * 0.7, 1.2, 1.55), mat(Color(0.85, 0.6, 0.3), 0.8))
		"drink":
			# Tank + Becher
			_cyl(root, "Tank", 0.7, 0.7, 2.3, Vector3(2.55, 1.15, -1.1), mat(Color(0.6, 0.8, 0.95), 0.3, 0.4), 14)
			for i in 4:
				_box(root, "Cup", Vector3(0.16, 0.24, 0.16), Vector3(-1.2 + float(i) * 0.55, 1.17, 1.55), mat(Color(0.95, 0.95, 0.95), 0.5))
		"souvenir":
			# Auslage mit bunten Geschenkboxen
			_box(root, "DisplayTable", Vector3(3.4, 0.75, 0.9), Vector3(0.3, 0.37, 2.6), wood)
			var gift_colors: Array = [Color(0.9, 0.3, 0.3), Color(0.3, 0.7, 0.9), Color(0.95, 0.8, 0.25), Color(0.5, 0.85, 0.45), Color(0.85, 0.5, 0.85)]
			for i in 5:
				_box(root, "Gift", Vector3(0.42, 0.42, 0.42), Vector3(-0.9 + float(i) * 0.62, 0.97, 2.6), mat(gift_colors[i], 0.55))


# --- Deko -------------------------------------------------------------------------------

static var _tree_counter: int = 0


## Grosser Baum-Typenpool (Kenney Nature Kit, GLB = korrekte Farben).
## Eintrag: [Modellname, Zielhoehe in m]. Auswahl/Groesse deterministisch
## gestreut ueber den Bau-Zaehler, damit kein Park wie der andere wirkt.
const TREE_POOL: Array = [
	["tree_default", 5.8], ["tree_oak", 5.4], ["tree_detailed", 5.2], ["tree_fat", 4.8],
	["tree_cone", 5.0], ["tree_simple", 5.0], ["tree_tall", 6.2], ["tree_thin", 5.2],
	["tree_pineRoundA", 5.0], ["tree_pineRoundC", 5.0], ["tree_pineTallA", 5.9],
	["tree_pineTallC", 5.9], ["tree_palm", 4.9], ["tree_small", 3.0], ["tree_plateau", 4.6],
]
const TREE_BASE_H: Dictionary = {
	"tree_default": 1.71, "tree_oak": 1.23, "tree_detailed": 1.33, "tree_fat": 1.15,
	"tree_cone": 1.43, "tree_simple": 1.52, "tree_tall": 1.69, "tree_thin": 1.49,
	"tree_pineRoundA": 1.37, "tree_pineRoundC": 1.37, "tree_pineTallA": 1.53,
	"tree_pineTallC": 1.53, "tree_palm": 1.51, "tree_small": 1.11, "tree_plateau": 1.30,
}


## Erzeugt einen zufaellig gestreuten Kenney-Baum (GLB) unter parent.
## seed steuert Auswahl/Rotation/Groesse reproduzierbar. Gibt null zurueck,
## wenn kein Modell laedt (Aufrufer faellt dann auf Primitive zurueck).
static func make_tree(parent: Node, seed: int, small: bool = false) -> Node3D:
	var nature := "res://Assets/Models/Kenney/Nature_Kit_(2.1)/Models/GLTF format/"
	var pool := TREE_POOL
	if small:
		pool = [["tree_small", 3.0], ["tree_cone", 4.2], ["tree_pineSmallA", 3.4], ["tree_simple", 4.4], ["tree_fat", 4.0]]
	var pick: Array = pool[seed % pool.size()]
	var tname := String(pick[0])
	var base_h := float(TREE_BASE_H.get(tname, 1.4))
	if tname == "tree_pineSmallA":
		base_h = 1.0
	var target_h := float(pick[1])
	var jitter := 0.85 + float((seed * 29) % 45) / 100.0  # 0.85 .. 1.29
	var sc := model(nature + tname + ".glb")
	if sc == null:
		return null
	var inst: Node3D = sc.instantiate()
	inst.name = "KenneyTree_" + tname
	inst.scale = Vector3.ONE * (target_h / base_h * jitter)
	inst.rotation.y = float((seed * 47) % 360) * PI / 180.0
	parent.add_child(inst)
	return inst


static func _build_tree(root: ParkwerkPlaceable) -> void:
	# Echtes CC0-Baum-Modell (Kenney Nature Kit GLB, grosse Typenvielfalt)
	_tree_counter += 1
	if make_tree(root, _tree_counter * 7 + 3) != null:
		return
	var trunk := mat(Color(0.4, 0.26, 0.14), 1.0)
	var leaf := mat(Color(0.16, 0.42, 0.18), 1.0)
	var leaf2 := mat(Color(0.22, 0.5, 0.2), 1.0)
	_cyl(root, "Trunk", 0.16, 0.24, 1.6, Vector3(0, 0.8, 0), trunk, 8)
	_sphere(root, "Crown", 1.3, Vector3(0, 2.8, 0), leaf)
	_sphere(root, "Crown2", 0.9, Vector3(0.5, 3.5, 0.2), leaf2)


static func _build_bench(root: ParkwerkPlaceable) -> void:
	# Echte Poly-Haven-Bank (Fotogrammetrie), Fallback: Holz/Eisen-Konstruktion
	if place_model(root, "BenchModel", "res://Assets/Models/PolyHaven/painted_wooden_bench/painted_wooden_bench_1k.gltf", Vector3(0, 0, 0), 1.55) != null:
		return
	var wood := mat(Color(0.45, 0.32, 0.18), 0.9)
	var iron := mat(Color(0.2, 0.2, 0.22), 0.5, 0.5)
	for sx in [-0.8, 0.8]:
		_box(root, "Leg", Vector3(0.1, 0.45, 0.5), Vector3(sx, 0.22, 0), iron)
	_box(root, "SeatBoard", Vector3(1.9, 0.09, 0.52), Vector3(0, 0.47, 0), wood)
	_box(root, "BackBoard", Vector3(1.9, 0.42, 0.08), Vector3(0, 0.82, -0.26), wood, Vector3(-0.15, 0, 0))


static func _build_lamp(root: ParkwerkPlaceable) -> void:
	# Echte Poly-Haven-Strassenlaterne + Leuchtkopf + echtes Licht (abends an,
	# Energie setzt ParkwerkPlaceable._process ueber die Tageszeit).
	var lamp := place_model(root, "LampModel", "res://Assets/Models/PolyHaven/street_lamp_01/street_lamp_01_1k.gltf", Vector3(0, 0, 0), 1.0)
	var head := Vector3(0, 3.35, 0)
	if lamp != null:
		head = Vector3(0.1, 3.68, 0)
	else:
		var pole := mat(Color(0.22, 0.23, 0.26), 0.5, 0.6)
		_cyl(root, "Base", 0.16, 0.2, 0.3, Vector3(0, 0.15, 0), pole, 10)
		_cyl(root, "Pole", 0.055, 0.075, 3.1, Vector3(0, 1.7, 0), pole, 8)
	_sphere(root, "Bulb", 0.17, head, mat(Color(1.0, 0.86, 0.55), 0.35, 0.0, 2.2))
	var omni := OmniLight3D.new()
	omni.name = "LampLight"
	omni.position = head
	omni.light_color = Color(1.0, 0.8, 0.5)
	omni.light_energy = 0.0
	omni.omni_range = 8.5
	omni.shadow_enabled = false
	root.add_child(omni)
	root.anim["lamp_light"] = omni


static func _build_bin(root: ParkwerkPlaceable) -> void:
	var green := mat(Color(0.15, 0.35, 0.2), 0.7)
	_cyl(root, "Bin", 0.3, 0.26, 0.78, Vector3(0, 0.39, 0), green, 12)
	_torus(root, "BinRim", 0.24, 0.33, Vector3(0, 0.78, 0), mat(Color(0.1, 0.22, 0.13), 0.7), Vector3(PI / 2.0, 0, 0))


static func _build_flowers(root: ParkwerkPlaceable) -> void:
	# Pflanzkasten-Modell + echte Kenney-Blumen/Buesche, Fallback: Farb-Kugeln
	var planter := place_model(root, "Planter", "res://Assets/Models/PolyHaven/planter_box_01/planter_box_01_1k.gltf", Vector3(0, 0, 0), 2.9)
	if planter != null:
		var nature := "res://Assets/Models/Kenney/Nature_Kit_(2.1)/Models/GLTF format/"
		var flowers: Array = ["flower_redA", "flower_yellowB", "flower_purpleA", "flower_redC", "flower_yellowA", "flower_purpleC"]
		for i in 6:
			place_model(root, "Flower", nature + flowers[i] + ".glb", Vector3(-1.05 + float(i) * 0.42, 0.34, 0), 1.5, float(i * 40))
		place_model(root, "Bush", nature + "plant_bush.glb", Vector3(1.35, 0, 0.5), 2.2, 0.7)
		place_model(root, "Bush2", nature + "plant_bushSmall.glb", Vector3(-1.4, 0, -0.45), 2.0, 2.2)
		return
	var soil := mat(Color(0.3, 0.2, 0.12), 1.0)
	_box(root, "Soil", Vector3(2.7, 0.2, 2.7), Vector3(0, 0.1, 0), soil)
	var colors: Array = [Color(0.95, 0.3, 0.35), Color(0.98, 0.85, 0.25), Color(0.9, 0.5, 0.85), Color(0.98, 0.6, 0.2), Color(0.95, 0.95, 0.95)]
	var k := 0
	for gx in [-0.85, 0.0, 0.85]:
		for gz in [-0.85, 0.0, 0.85]:
			_sphere(root, "Flower", 0.17, Vector3(gx, 0.32, gz), mat(colors[k % colors.size()], 0.7))
			k += 1


static func _build_fountain(root: ParkwerkPlaceable) -> void:
	var stone := tex_ph("stone_pavers", Color(0.95, 0.95, 0.98), Vector3(3, 1, 3))
	var water_m := mat(Color(0.35, 0.65, 0.95), 0.15, 0.0, 0.0, 0.8)
	_cyl(root, "Basin", 3.0, 3.2, 0.65, Vector3(0, 0.32, 0), stone, 26)
	_torus(root, "BasinRim", 2.7, 3.08, Vector3(0, 0.65, 0), stone, Vector3(PI / 2.0, 0, 0))
	var water := _cyl(root, "Water", 2.7, 2.7, 0.1, Vector3(0, 0.52, 0), water_m, 26)
	_cyl(root, "Pillar", 0.32, 0.42, 1.7, Vector3(0, 1.1, 0), stone, 12)
	_cyl(root, "Bowl", 0.95, 0.55, 0.3, Vector3(0, 2.05, 0), stone, 16)
	_sphere(root, "Finial", 0.22, Vector3(0, 2.45, 0), stone)
	root.anim["water"] = water
