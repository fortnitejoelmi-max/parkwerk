class_name ParkwerkGameGuest
extends Node3D
## Einzelner Gast mit Typ, Geldbeutel, Beduerfnissen und Entscheidungen.
##
## Typen (sichtbar unterschiedliche Kleidung/Farbwelt + Verhalten):
##  0 Adrenalin-Junkie: sucht Thrill, zahlt eher, laeuft schnell.
##  1 Familien-Typ: sanfte Attraktionen, mittleres Budget, mit Kind-Figur.
##  2 Sparfuchs: sehr preissensibel, kleines Budget, meidet teure Preise.
##
## Zustaende: walk (auf Route), queue (Warteschlange), ride (faehrt mit,
## wird von der Attraktion bewegt), dwell (Shop-Besuch/Pause), done.

const TYPE_ADRENALINE := 0
const TYPE_FAMILY := 1
const TYPE_SAVER := 2

const TYPE_NAMES: Array = ["Adrenalin-Junkie", "Familien-Typ", "Sparfuchs"]
const SHIRTS: Array = [Color(0.9, 0.32, 0.14), Color(0.14, 0.55, 0.6), Color(0.82, 0.64, 0.2)]
const SKIN_TONES: Array = [Color(0.96, 0.8, 0.66), Color(0.85, 0.62, 0.45), Color(0.65, 0.45, 0.3), Color(0.45, 0.3, 0.2)]

var main: Node = null
var network: ParkwerkPathNetwork = null
var gtype: int = 0
var wallet: int = 0
var fun: float = 35.0
var hunger: float = 20.0
var thirst: float = 20.0
var energy: float = 100.0
var satisfaction: float = 50.0
var rides_done: int = 0
var purchases: int = 0

var state: String = "walk"
var _waypoints: Array = []
var _plan: Dictionary = {}
var _slot_pos: Vector3 = Vector3.ZERO
var _in_queue: bool = false
var _queue_wait: float = 0.0
var _dwell_timer: float = 0.0
var _decide_cooldown: float = 0.0
var _speed: float = 3.0
var _shop_wait: float = 0.0
var _figure: ParkwerkFigure
var _child_figure: ParkwerkFigure = null
var _rng := RandomNumberGenerator.new()

const PANTS_COLORS: Array = [Color(0.22, 0.24, 0.38), Color(0.35, 0.28, 0.2), Color(0.15, 0.15, 0.18), Color(0.4, 0.42, 0.45), Color(0.5, 0.35, 0.25)]
const HAIR_COLORS: Array = [Color(0.25, 0.16, 0.08), Color(0.1, 0.08, 0.06), Color(0.65, 0.5, 0.3), Color(0.8, 0.75, 0.6), Color(0.55, 0.25, 0.12)]


func setup(p_main: Node, p_network: ParkwerkPathNetwork, p_type: int, rng: RandomNumberGenerator) -> void:
	main = p_main
	network = p_network
	gtype = p_type
	_rng = rng
	match gtype:
		TYPE_ADRENALINE:
			wallet = rng.randi_range(90, 170)
			_speed = rng.randf_range(3.2, 3.7)
		TYPE_FAMILY:
			wallet = rng.randi_range(130, 220)
			_speed = rng.randf_range(2.3, 2.7)
		TYPE_SAVER:
			wallet = rng.randi_range(40, 85)
			_speed = rng.randf_range(2.7, 3.1)
	fun = rng.randf_range(25, 45)
	hunger = rng.randf_range(5, 35)
	thirst = rng.randf_range(5, 35)
	_build_visual(rng)


func _build_visual(rng: RandomNumberGenerator) -> void:
	# Vollstaendige Figur (Kopf mit Gesicht, Arme, Beine, Geh-Animation)
	# aus der gemeinsamen Figuren-Werkstatt; Varianten bei Kleidung,
	# Haarfarbe, Hautton und Groesse.
	_figure = ParkwerkFigure.new()
	_figure.name = "Figure"
	add_child(_figure)
	var shirt := SHIRTS[gtype] as Color
	shirt = shirt.lightened(rng.randf_range(-0.06, 0.1))
	_figure.build_figure({
		"shirt": shirt,
		"pants": PANTS_COLORS[rng.randi_range(0, PANTS_COLORS.size() - 1)],
		"skin": SKIN_TONES[rng.randi_range(0, SKIN_TONES.size() - 1)],
		"hair": HAIR_COLORS[rng.randi_range(0, HAIR_COLORS.size() - 1)],
		"cap": gtype == TYPE_SAVER,
		"scale": rng.randf_range(0.93, 1.07),
	})
	if gtype == TYPE_FAMILY:
		# Kind-Figur an der Hand (eigenes kleines Figuren-Modell, laeuft mit)
		_child_figure = ParkwerkFigure.new()
		_child_figure.name = "ChildFigure"
		_child_figure.position = Vector3(0.55, 0, 0.3)
		add_child(_child_figure)
		_child_figure.build_figure({
			"shirt": Color(0.95, 0.75, 0.25),
			"pants": Color(0.3, 0.45, 0.8),
			"skin": SKIN_TONES[rng.randi_range(0, SKIN_TONES.size() - 1)],
			"hair": HAIR_COLORS[rng.randi_range(0, HAIR_COLORS.size() - 1)],
			"cap": false,
			"scale": 0.58,
		})


# --- Bewegung -------------------------------------------------------------------

func _process(delta: float) -> void:
	# Beduerfnisse entwickeln sich mit der Zeit
	fun = maxf(0.0, fun - delta * 0.22)
	hunger = minf(100.0, hunger + delta * 0.55)
	thirst = minf(100.0, thirst + delta * 0.7)
	energy = maxf(0.0, energy - delta * 0.30)
	var moving := 0.0
	match state:
		"walk":
			if not _waypoints.is_empty():
				moving = _speed
			_follow_waypoints(delta)
		"queue":
			_queue_wait += delta
			if not _move_toward(_slot_pos, delta):
				moving = _speed
		"shop_queue":
			var shop: ParkwerkPlaceable = _plan.get("target")
			if shop == null or not is_instance_valid(shop):
				_decide()
			else:
				if not _move_toward(shop.service_slot_pos(self), delta):
					moving = _speed
				# Warten auf besetzte Kasse ist ok, auf unbesetzte nicht ewig
				if main != null and main.has_method("is_shop_staffed") and not main.is_shop_staffed(shop):
					_shop_wait += delta
					if _shop_wait > 14.0:
						shop.remove_service(self)
						satisfaction -= 4.0
						_plan = {}
						_decide()
		"shop_serve":
			var shop2: ParkwerkPlaceable = _plan.get("target")
			if shop2 == null or not is_instance_valid(shop2):
				_decide()
			elif _move_toward(shop2.service_pos(), delta):
				state = "dwell"
				_dwell_timer = 1.6
			else:
				moving = _speed
		"dwell":
			_dwell_timer -= delta
			if _dwell_timer <= 0.0:
				_on_dwell_done()
		"ride", "done":
			pass
	# Figuren-Animation: Laufen schwingt Arme/Beine, Stehen ist ruhig,
	# auf Attraktionen gilt die gesetzte Pose (sitzen / jubeln).
	if state != "ride" and _figure != null:
		_figure.animate(delta, moving)
		if _child_figure != null:
			_child_figure.animate(delta, moving)
	elif _figure != null:
		_figure.animate(delta, 0.0)
		if _child_figure != null:
			_child_figure.animate(delta, 0.0)
	if _decide_cooldown > 0.0:
		_decide_cooldown -= delta


func _move_toward(target: Vector3, delta: float) -> bool:
	var to := target - global_position
	to.y = 0
	var dist := to.length()
	if dist < 0.3:
		return true
	var dir := to / dist
	global_position += dir * _speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 10.0 * delta)
	return false


func _follow_waypoints(delta: float) -> void:
	if _waypoints.is_empty():
		_on_route_finished()
		return
	if _move_toward(_waypoints[0], delta):
		_waypoints.pop_front()
		if _waypoints.is_empty():
			_on_route_finished()


func _route_to(target_pos: Vector3) -> void:
	_waypoints = network.find_route(global_position, target_pos)
	state = "walk"


# --- Ablaufsteuerung ---------------------------------------------------------------

func start_visit() -> void:
	# Vom Aussentor durchs Tor in den Park laufen, dann entscheiden.
	_plan = {"kind": "enter"}
	_route_to(Vector3(0, 0, 38))


func _on_route_finished() -> void:
	var kind := String(_plan.get("kind", ""))
	match kind:
		"enter":
			_decide()
		"ride":
			var ride: ParkwerkPlaceable = _plan["target"]
			if ride == null or not is_instance_valid(ride) or not ride.is_open:
				_decide()
				return
			if ride.join_queue(self):
				_in_queue = true
				_queue_wait = 0.0
				state = "queue"
				_slot_pos = ride.queue_slot_pos(ride.queue_length() - 1)
			else:
				satisfaction -= 3.0
				_decide()
		"shop":
			var shop: ParkwerkPlaceable = _plan["target"]
			if shop == null or not is_instance_valid(shop):
				_decide()
				return
			_shop_wait = 0.0
			if shop.request_service(self):
				state = "shop_queue"
			else:
				satisfaction -= 2.0
				_decide()
		"wander":
			state = "dwell"
			_dwell_timer = _rng.randf_range(1.0, 3.0)
		"exit":
			state = "done"
			if main != null and main.has_method("on_guest_left"):
				main.on_guest_left(self)


func _on_dwell_done() -> void:
	var kind := String(_plan.get("kind", ""))
	if kind == "shop":
		var shop: ParkwerkPlaceable = _plan["target"]
		if shop != null and is_instance_valid(shop):
			_complete_purchase(shop)
			shop.end_service(self)
	_decide()


## Vom Shop gerufen, wenn der Gast vorne an der Kasse dran ist.
func begin_service() -> void:
	if state == "shop_queue":
		state = "shop_serve"


func _complete_purchase(shop: ParkwerkPlaceable) -> void:
	var price := shop.price
	if wallet < price:
		satisfaction -= 5.0
		return
	wallet -= price
	purchases += 1
	shop.record_payment(price, self)
	match String(shop.item.get("need", "")):
		"hunger":
			hunger = 5.0
			satisfaction += 7.0
		"thirst":
			thirst = 5.0
			satisfaction += 7.0
		"fun":
			fun = minf(100.0, fun + 18.0)
			satisfaction += 6.0
	satisfaction -= float(price) * _price_sensitivity() * 0.35
	if main != null and main.has_method("on_guest_purchase"):
		main.on_guest_purchase(self, shop)


# --- Attraktions-Schnittstelle (wird vom Placeable gerufen) --------------------------

func set_queue_slot(pos: Vector3) -> void:
	_slot_pos = pos


func on_board(ride: ParkwerkPlaceable, _seat: Node3D) -> void:
	_in_queue = false
	state = "ride"
	if _figure != null:
		# Adrenalin-Junkies jubeln mit erhobenen Armen, alle anderen sitzen.
		_figure.set_pose("cheer" if gtype == TYPE_ADRENALINE else "seated")
		if _child_figure != null:
			_child_figure.set_pose("seated")
	var pay := mini(ride.price, wallet)
	if pay > 0:
		wallet -= pay
	# Immer melden (auch Fahrpreis 0 = "im Eintritt enthalten"), damit die
	# Attraktion ihre Bedien-Zahl und Statistik korrekt fuehrt.
	ride.record_payment(pay, self)
	if _queue_wait > 75.0:
		satisfaction -= 5.0


func on_ride_finished(ride: ParkwerkPlaceable) -> void:
	rides_done += 1
	var fun_gain := float(ride.item.get("fun", 40)) * _rng.randf_range(0.75, 1.1)
	fun = minf(100.0, fun + fun_gain)
	hunger = minf(100.0, hunger + 5.0)
	thirst = minf(100.0, thirst + 6.0)
	satisfaction += clampf(fun_gain * 0.35, 4.0, 26.0)
	satisfaction -= float(ride.price) * _price_sensitivity() * 0.7
	global_position = ride.exit_pos()
	if _figure != null:
		_figure.set_pose("stand")
		if _child_figure != null:
			_child_figure.set_pose("stand")
	_plan = {}
	_decide()


func cancel_current_plan() -> void:
	# Attraktion/Shop wurde geschlossen/abgerissen: Plan verwerfen.
	if _in_queue:
		_in_queue = false
	if state == "queue" or state == "walk" or state == "shop_queue" or state == "shop_serve":
		_plan = {}
		_waypoints.clear()
		state = "walk"
		_decide()


func force_leave() -> void:
	if state == "ride" or state == "done":
		return
	if _in_queue and _plan.has("target"):
		var ride = _plan["target"]
		if ride != null and is_instance_valid(ride):
			ride.leave_queue(self)
		_in_queue = false
	if (state == "shop_queue" or state == "shop_serve") and _plan.has("target"):
		var shop = _plan["target"]
		if shop != null and is_instance_valid(shop):
			shop.remove_service(self)
	_plan = {"kind": "exit"}
	_route_to(Vector3(0, 0, 54))


func personal_rating() -> float:
	return clampf(satisfaction, 5.0, 100.0)


# --- Entscheidungen ---------------------------------------------------------------------

func _price_sensitivity() -> float:
	match gtype:
		TYPE_ADRENALINE:
			return 0.6
		TYPE_FAMILY:
			return 1.0
		_:
			return 2.4


func _decide() -> void:
	if state == "done" or state == "ride":
		return
	_plan = {}
	# Parkschluss oder erschoepft -> Ausgang
	if main != null and main.has_method("is_closing") and main.is_closing():
		force_leave()
		return
	if energy < 12.0 or wallet < 4:
		force_leave()
		return
	# Kritische Beduerfnisse zuerst
	if thirst >= 62.0:
		if _go_need_shop("thirst"):
			return
		satisfaction -= 2.0
	if hunger >= 62.0:
		if _go_need_shop("hunger"):
			return
		satisfaction -= 2.0
	# Attraktion waehlen
	var rides: Array = main.get_rides()
	var best: ParkwerkPlaceable = null
	var best_score := 10.0
	for r in rides:
		if not r.is_open:
			continue
		if wallet < r.price:
			continue
		var fun_v := float(r.item.get("fun", 40))
		var thrill_v := float(r.item.get("thrill", 20))
		var score := 0.0
		match gtype:
			TYPE_ADRENALINE:
				score = thrill_v * 1.25 + fun_v * 0.3
				if thrill_v < 30.0:
					score *= 0.35
			TYPE_FAMILY:
				score = fun_v * 1.0 + (100.0 - thrill_v) * 0.15
				if thrill_v > 65.0:
					score *= 0.3
			_:
				score = fun_v * 0.85 + thrill_v * 0.2
		score -= float(r.price) * _price_sensitivity() * 2.0
		score -= float(r.queue_length()) * 2.5
		score -= global_position.distance_to(r.entrance_pos()) * 0.03
		score += _rng.randf_range(0.0, 8.0)
		# Wer schon viel Spass hat, wird anspruchsloser
		score -= maxf(0.0, fun - 70.0) * 0.4
		if score > best_score:
			best_score = score
			best = r
	if best != null:
		_plan = {"kind": "ride", "target": best}
		_route_to(best.entrance_pos())
		return
	# Souvenir als kleine Freude, wenn Geld da ist
	if wallet >= 30 and _rng.randf() < 0.4:
		if _go_need_shop("fun"):
			return
	# Wandern oder gehen
	if rides_done == 0 and purchases == 0 and wallet < 25:
		force_leave()
		return
	if _rng.randf() < 0.3:
		force_leave()
		return
	var wander_targets: Array = [Vector3(0, 0, 8), Vector3(0, 0, -18), Vector3(-16, 0, -40), Vector3(16, 0, -40), Vector3(0, 0, -56), Vector3(-16, 0, 24), Vector3(16, 0, 24)]
	var target: Vector3 = wander_targets[_rng.randi_range(0, wander_targets.size() - 1)]
	_plan = {"kind": "wander"}
	_route_to(target + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-2.5, 2.5)))


func _go_need_shop(need: String) -> bool:
	var shops: Array = main.get_shops()
	var best: ParkwerkPlaceable = null
	var best_d := INF
	for s in shops:
		if String(s.item.get("need", "")) != need:
			continue
		if wallet < s.price:
			continue
		# Unbesetzte Kasse verkauft nichts: nur Shops ansteuern, an denen
		# ein Kassierer steht oder der Spieler selbst kassiert.
		if main.has_method("is_shop_staffed") and not main.is_shop_staffed(s):
			continue
		var d := global_position.distance_squared_to(s.entrance_pos())
		if d < best_d:
			best_d = d
			best = s
	if best == null:
		return false
	_plan = {"kind": "shop", "target": best}
	_route_to(best.service_pos())
	return true
