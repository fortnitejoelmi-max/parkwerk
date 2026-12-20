class_name ParkwerkGuest
extends Node3D
## Einzelner Test-Gast (Phase 0: einfache Ausfuehrung).
##
## Platzhalter-Figur (Kapsel-Koerper + Kugel-Kopf, Farbvariante pro Gast).
## Verhalten: laeuft auf dem Wege-Graphen des ParkLayouts, waehlt Ziele
## (Attraktionen/Shops/Wanderknoten), stellt sich an der Achterbahn in die
## Warteschlange, faehrt mit, und verlaesst den Park irgendwann ueber den
## Eingang wieder. Die volle Individuen-KI (Archetypen, Beduerfnisse,
## Gruppen) ist Phase 6 laut GDD - hier zaehlen Verteilung und Bewegung.

enum State { FOLLOW_PATH, QUEUE, RIDE, DWELL, DONE }

var system: ParkwerkGuestSystem
var layout: ParkwerkParkLayout

var state: int = State.FOLLOW_PATH
var current_node: StringName = "entrance"
var speed: float = 2.6
var poi_visits: int = 0

var _path: Array = []
var _purpose: String = "wander"  # "poi" | "wander" | "exit"
var _target_poi: Dictionary = {}
var _move_target: Vector3
var _has_move_target: bool = false
var _lane_offset: Vector3 = Vector3.ZERO
var _stand_offset: Vector3 = Vector3.ZERO
var _timer: float = 0.0
var _bob_phase: float = 0.0
var _visual: Node3D
var _rng := RandomNumberGenerator.new()

const SKIN_TONES: Array = [
	Color(0.96, 0.8, 0.66), Color(0.85, 0.62, 0.45),
	Color(0.65, 0.45, 0.3), Color(0.45, 0.3, 0.2),
]


func setup(p_system: ParkwerkGuestSystem, p_layout: ParkwerkParkLayout, rng: RandomNumberGenerator) -> void:
	system = p_system
	layout = p_layout
	_rng = rng
	speed = rng.randf_range(2.0, 3.4)
	_lane_offset = Vector3(rng.randf_range(-0.85, 0.85), 0, rng.randf_range(-0.85, 0.85))
	_bob_phase = rng.randf_range(0.0, TAU)
	_build_visual(rng)
	scale = Vector3.ONE * rng.randf_range(0.9, 1.05)


func _build_visual(rng: RandomNumberGenerator) -> void:
	_visual = Node3D.new()
	_visual.name = "Placeholder_Figure"
	add_child(_visual)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color.from_hsv(rng.randf(), 0.55, 0.85)
	body_mat.roughness = 0.85
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.3
	body_mesh.height = 1.5
	body_mesh.radial_segments = 10
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = body_mesh
	body.material_override = body_mat
	body.position = Vector3(0, 0.82, 0)
	_visual.add_child(body)

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = SKIN_TONES[rng.randi_range(0, SKIN_TONES.size() - 1)]
	head_mat.roughness = 0.7
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	head_mesh.radial_segments = 10
	head_mesh.rings = 6
	var head := MeshInstance3D.new()
	head.name = "Head"
	head.mesh = head_mesh
	head.material_override = head_mat
	head.position = Vector3(0, 1.74, 0)
	_visual.add_child(head)


func _physics_process(delta: float) -> void:
	match state:
		State.FOLLOW_PATH, State.QUEUE:
			if _has_move_target:
				_step_toward(delta)
		State.RIDE, State.DWELL:
			_timer -= delta
			if _timer <= 0.0:
				_on_timer_done()
		State.DONE:
			pass


func _step_toward(delta: float) -> void:
	var to: Vector3 = _move_target - global_position
	to.y = 0.0
	var dist: float = to.length()
	if dist < 0.3:
		_on_waypoint_reached()
		return
	var dir: Vector3 = to / dist
	global_position += dir * speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 10.0 * delta)
	# Leichtes Lauf-Wippen der Platzhalter-Figur
	_visual.position.y = absf(sin(Time.get_ticks_msec() * 0.012 + _bob_phase)) * 0.05


# --- Wegsteuerung -------------------------------------------------------------

## Setzt ein neues Ziel ueber den Graphen. purpose: "poi" | "wander" | "exit"
func go_to(target_node: StringName, purpose: String, poi: Dictionary = {}) -> void:
	var path: Array = layout.find_path(current_node, target_node)
	if path.is_empty():
		_decide_next()
		return
	_path = path
	_purpose = purpose
	_target_poi = poi
	state = State.FOLLOW_PATH
	_advance_waypoint()


func _advance_waypoint() -> void:
	if _path.size() <= 1:
		_on_path_finished()
		return
	_path.pop_front()
	var node_id: StringName = _path[0]
	var pos: Vector3 = layout.get_node_pos(node_id)
	if _path.size() == 1 and _purpose == "poi":
		pos += _stand_offset
	elif _purpose != "exit":
		pos += _lane_offset
	_move_target = pos
	_has_move_target = true


func _on_waypoint_reached() -> void:
	_has_move_target = false
	if state == State.QUEUE:
		# Slot erreicht: einfach stehen bleiben, bis das System vorrueckt.
		return
	if _path.size() > 1:
		current_node = _path[0]
		_advance_waypoint()
	else:
		current_node = _path[0]
		_on_path_finished()


func _on_path_finished() -> void:
	match _purpose:
		"exit":
			state = State.DONE
			system.on_guest_reached_exit(self)
		"poi":
			poi_visits += 1
			var kind: String = _target_poi.get("kind", "")
			if kind == "ride_queue":
				if not system.request_coaster_queue(self):
					# Schlange voll -> kurz verweilen, dann neu entscheiden
					_start_dwell(2.0)
			else:
				_start_dwell(_rng.randf_range(2.5, 5.0))
		_:
			_decide_next()


# --- Warteschlange / Fahrt / Verweilen ----------------------------------------

func enter_queue(slot_pos: Vector3) -> void:
	state = State.QUEUE
	_move_target = slot_pos
	_has_move_target = true


func set_queue_slot(slot_pos: Vector3) -> void:
	if state == State.QUEUE:
		_move_target = slot_pos
		_has_move_target = true


func start_ride(ride_pos: Vector3, duration: float) -> void:
	state = State.RIDE
	_move_target = ride_pos
	_has_move_target = false
	global_position = ride_pos  # Platzhalter: Gast "steigt ein" (Teleport an den Fahrpunkt)
	_timer = duration


func _start_dwell(duration: float) -> void:
	state = State.DWELL
	_timer = duration


func _on_timer_done() -> void:
	if state == State.RIDE:
		system.on_ride_finished(self)
	_decide_next()


# --- Entscheidungen (Phase-0-einfach, Phase 6 baut die echte KI) --------------

func decide_first_target() -> void:
	_decide_next()


func _decide_next() -> void:
	# Nach mind. 2 POI-Besuchen steigt die Geh-Wahrscheinlichkeit.
	var leave_chance: float = 0.35 if poi_visits >= 2 else 0.0
	var roll: float = _rng.randf()
	if roll < leave_chance:
		go_to("entrance", "exit")
		return
	if roll < 0.85:
		var pois: Array = layout.get_pois()
		var poi: Dictionary = pois[_rng.randi_range(0, pois.size() - 1)]
		var node_id: StringName = poi["node"]
		# Stand-Offset am POI (Ring um den Punkt), nicht fuer die Queue.
		if poi["kind"] == "ride_queue":
			_stand_offset = Vector3.ZERO
		else:
			var ang: float = _rng.randf_range(0.0, TAU)
			var rad: float = _rng.randf_range(1.2, 2.1)
			_stand_offset = Vector3(cos(ang) * rad, 0, sin(ang) * rad)
		if node_id == current_node:
			_start_dwell(1.5)
			return
		go_to(node_id, "poi", poi)
	else:
		# Wandern: zufaelliger anderer Graph-Knoten
		var keys: Array = layout.nodes.keys()
		var target: StringName = keys[_rng.randi_range(0, keys.size() - 1)]
		if target == current_node or target == "coaster_ride":
			target = "plaza_center"
		_stand_offset = Vector3.ZERO
		go_to(target, "wander")
