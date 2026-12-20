class_name ParkwerkPathNetwork
extends RefCounted
## Wege-Netz des Parks (Graph + A*), passend zum Welt-Layout des
## WorldBuilders: Hauptstrasse x=0 (Sued -> Nord) und vier Querstrassen.
##
## Gaeste laufen von Knoten zu Knoten; Gebaeude-Zugaenge werden auf den
## naechstgelegenen Knoten abgebildet, das letzte Stueck ist eine gerade
## Linie zum Eingangspunkt des Gebaeudes.

var nodes: Dictionary = {}        # id -> Vector3 (y=0)
var edges: Dictionary = {}        # id -> Array[id]
var street_rects: Array = []      # Rect2 (x,z) fuer Bau-Validierung
var plaza_rect: Rect2 = Rect2(-9, 36, 18, 16)

const MAIN_XS: float = 0.0
const CROSS_ZS: Array = [24.0, -8.0, -40.0, -72.0]
const CROSS_XS: Array = [-64.0, -48.0, -32.0, -16.0, 0.0, 16.0, 32.0, 48.0, 64.0]
const MAIN_ZS: Array = [50.0, 44.0, 36.0, 24.0, 8.0, -8.0, -24.0, -40.0, -56.0, -72.0, -84.0]


func _init() -> void:
	_build_graph()
	_build_street_rects()


func _add_node(id: String, pos: Vector3) -> void:
	nodes[id] = pos
	if not edges.has(id):
		edges[id] = []


func _add_edge(a: String, b: String) -> void:
	if not edges[a].has(b):
		edges[a].append(b)
	if not edges[b].has(a):
		edges[b].append(a)


func _build_graph() -> void:
	# Hauptstrasse
	var main_ids: Array = []
	for z in MAIN_ZS:
		var id := "m_%d" % int(z)
		main_ids.append(id)
		_add_node(id, Vector3(MAIN_XS, 0, z))
	for i in range(main_ids.size() - 1):
		_add_edge(main_ids[i], main_ids[i + 1])
	# Querstrassen
	for z in CROSS_ZS:
		var row_ids: Array = []
		for x in CROSS_XS:
			var id := "c_%d_%d" % [int(z), int(x)]
			row_ids.append(id)
			_add_node(id, Vector3(x, 0, z))
		for i in range(row_ids.size() - 1):
			_add_edge(row_ids[i], row_ids[i + 1])
		# Verbindung zur Hauptstrasse (Knoten x=0 existiert in beiden Reihen;
		# wir verknuepfen den Quer-Knoten mit dem Haupt-Knoten gleicher Lage)
		_add_edge("c_%d_0" % int(z), "m_%d" % int(z))


func _build_street_rects() -> void:
	street_rects.clear()
	# Hauptstrasse: x in [-3.5, 3.5], z in [-88, 52]
	street_rects.append(Rect2(-3.5, -88, 7, 140))
	for z in CROSS_ZS:
		street_rects.append(Rect2(-68, z - 3.5, 136, 7))
	street_rects.append(plaza_rect)


## Ist ein Kreis (Mitte x/z, Radius) frei von Strassen/Plaetzen?
func circle_hits_street(center: Vector2, radius: float) -> bool:
	for r in street_rects:
		var closest := Vector2(
			clampf(center.x, r.position.x, r.position.x + r.size.x),
			clampf(center.y, r.position.y, r.position.y + r.size.y))
		if center.distance_to(closest) < radius:
			return true
	return false


func nearest_node_id(pos: Vector3) -> String:
	var best := ""
	var best_d := INF
	for id in nodes.keys():
		var d: float = (nodes[id] as Vector3).distance_squared_to(Vector3(pos.x, 0, pos.z))
		if d < best_d:
			best_d = d
			best = id
	return best


## A* zwischen zwei Knoten. Ergebnis: Liste von Positionen (ohne Startpunkt,
## inklusive Zielknoten), leer wenn kein Weg.
func find_route(from_pos: Vector3, to_pos: Vector3) -> Array:
	var start_id := nearest_node_id(from_pos)
	var goal_id := nearest_node_id(to_pos)
	var route: Array = []
	if start_id == goal_id:
		route.append(Vector3(to_pos.x, 0, to_pos.z))
		return route
	var open_set: Array = [start_id]
	var came_from: Dictionary = {}
	var g_score: Dictionary = {start_id: 0.0}
	var f_score: Dictionary = {start_id: (nodes[start_id] as Vector3).distance_to(nodes[goal_id])}
	var closed: Dictionary = {}
	while not open_set.is_empty():
		# Knoten mit kleinstem f aus der offenen Menge holen (kleiner Graph)
		var current: String = open_set[0]
		for cand in open_set:
			if f_score.get(cand, INF) < f_score.get(current, INF):
				current = cand
		if current == goal_id:
			var ids: Array = [goal_id]
			var step: String = goal_id
			while came_from.has(step):
				step = came_from[step]
				ids.push_front(step)
			for id in ids:
				route.append(nodes[id])
			route.append(Vector3(to_pos.x, 0, to_pos.z))
			return route
		open_set.erase(current)
		closed[current] = true
		for nb in edges.get(current, []):
			if closed.has(nb):
				continue
			var tentative: float = g_score.get(current, INF) + (nodes[current] as Vector3).distance_to(nodes[nb])
			if tentative < g_score.get(nb, INF):
				came_from[nb] = current
				g_score[nb] = tentative
				f_score[nb] = tentative + (nodes[nb] as Vector3).distance_to(nodes[goal_id])
				if not open_set.has(nb):
					open_set.append(nb)
	return route
