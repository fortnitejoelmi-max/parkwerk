class_name ParkwerkPlaceable
extends Node3D
## Ein gebautes Objekt im Park (Attraktion, Shop oder Deko).
##
## Attraktionen: Warteschlange mit Slots, Einsteigen, Fahrzyklus mit
## Animation (je Typ in _animate), Aussteigen am Ausgangspunkt.
## Shops: Verkaufszaehler, die Gaeste bedienen sich selbst (Gast-Skript).
## Deko: nur Optik (Brunnen animiert), kleiner Schoenheits-Bonus.

var item: Dictionary = {}
var price: int = 0
var is_open: bool = true
var main: Node = null  # ParkwerkMain (untypisiert wegen zirkularer Referenz)

var queue: Array = []        # ParkwerkGameGuest, Index 0 = vorne
var riders: Array = []       # aktuell fahrende Gaeste
var state: String = "idle"   # idle | running | cooldown
var total_earned: int = 0
var total_served: int = 0

# Shop-Bedienung: Kassierer-Figur (von Main zugewiesen) + Bedien-Schlange
var cashier: ParkwerkFigure = null
var serve_queue: Array = []
var serving: Node = null

var seats: Array = []        # Node3D-Sitzanker (von der Factory gefuellt)
var anim: Dictionary = {}    # bewegliche Teile (von der Factory gefuellt)

var _wait_timer: float = 0.0
var _state_timer: float = 0.0
var _cycle_t: float = 0.0
var _coaster_progress: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(p_item: Dictionary, p_main: Node) -> void:
	item = p_item
	main = p_main
	price = int(item.get("price", 0))
	_rng.randomize()


func category() -> String:
	return String(item.get("category", "deco"))


func radius() -> float:
	return float(item.get("radius", 1.0))


func display_name() -> String:
	return String(item.get("name", "Objekt"))


## Richtung vom Zentrum zum Eingang (lokale +Z-Seite, rotiert)
func facing_dir() -> Vector3:
	var d := global_transform.basis * Vector3(0, 0, 1)
	d.y = 0
	return d.normalized()


func entrance_pos() -> Vector3:
	return global_position + facing_dir() * (radius() + 1.8)


func exit_pos() -> Vector3:
	var side := facing_dir().cross(Vector3.UP).normalized()
	return entrance_pos() + side * 2.4


func queue_slot_pos(index: int) -> Vector3:
	return entrance_pos() + facing_dir() * (float(index) * 0.95)


func queue_length() -> int:
	return queue.size()


# --- Warteschlange -------------------------------------------------------------

func join_queue(guest: Node) -> bool:
	if not is_open or category() != "ride":
		return false
	if queue.size() >= 12:
		return false
	if queue.has(guest):
		return true
	queue.append(guest)
	return true


func leave_queue(guest: Node) -> void:
	if queue.has(guest):
		queue.erase(guest)
		_refresh_queue_slots()


func _refresh_queue_slots() -> void:
	for i in queue.size():
		queue[i].set_queue_slot(queue_slot_pos(i))


# --- Fahrzyklus ------------------------------------------------------------------

# --- Shop-Bedienung (Kasse) -----------------------------------------------------

## Punkt direkt vor der Theke, an dem der Gast bedient wird.
func service_pos() -> Vector3:
	return global_position + facing_dir() * 2.7


## Warteplatz in der Kassen-Schlange (seitlich entlang der Theke).
func service_slot_pos(guest: Node) -> Vector3:
	if guest == serving:
		return service_pos()
	var idx := serve_queue.find(guest)
	if idx < 0:
		return service_pos()
	var side := facing_dir().cross(Vector3.UP).normalized()
	return service_pos() + side * (0.9 * float(idx + 1))


func request_service(guest: Node) -> bool:
	if category() != "shop":
		return false
	var waiting := serve_queue.size() + (1 if serving != null else 0)
	if waiting >= 4:
		return false
	if serve_queue.has(guest) or serving == guest:
		return true
	serve_queue.append(guest)
	return true


func remove_service(guest: Node) -> void:
	serve_queue.erase(guest)
	if serving == guest:
		serving = null


func end_service(guest: Node) -> void:
	if serving == guest:
		serving = null


func _process_shop(delta: float) -> void:
	# Kassierer: Arbeits-Pose beim Kassieren, sonst ruhig stehen.
	if cashier != null:
		cashier.set_pose("work" if serving != null else "stand")
		cashier.animate(delta, 0.0)
	# Vordersten Gast an die Kasse rufen, sobald die Kasse besetzt ist.
	if serving == null and not serve_queue.is_empty():
		if main != null and main.has_method("is_shop_staffed") and main.is_shop_staffed(self):
			serving = serve_queue.pop_front()
			serving.begin_service()


func _process(delta: float) -> void:
	if category() == "deco":
		if item.get("id") == "fountain" and anim.has("water"):
			var w: MeshInstance3D = anim["water"]
			w.rotation.y += delta * 0.4
			var s := 1.0 + sin(Time.get_ticks_msec() * 0.002) * 0.03
			w.scale = Vector3(s, 1, s)
		if item.get("id") == "lamp" and anim.has("lamp_light") and main != null:
			# Lampenlicht folgt der Tageszeit (an ab Daemmerung, wie Platzlichter)
			var mins: float = main.get("minutes") if main.get("minutes") != null else 720.0
			var dusk := smoothstep(1020.0, 1200.0, mins)
			(anim["lamp_light"] as OmniLight3D).light_energy = dusk * 0.9
		return
	if category() == "shop":
		_process_shop(delta)
		return
	if category() != "ride":
		return
	_animate(delta)
	# Fahrende Gaeste auf ihre Sitze kleben
	for i in riders.size():
		if i < seats.size():
			var seat: Node3D = seats[i]
			riders[i].global_position = seat.global_position
			riders[i].rotation.y = seat.global_rotation.y
	match state:
		"idle":
			if is_open and not queue.is_empty():
				_wait_timer += delta
				var enough: bool = queue.size() >= mini_batch()
				if enough or _wait_timer > 6.0:
					_board()
			else:
				_wait_timer = 0.0
		"running":
			_cycle_t += delta
			if _cycle_t >= cycle_duration():
				_finish_cycle()
		"cooldown":
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = "idle"
				_wait_timer = 0.0


func mini_batch() -> int:
	return 2 if int(item.get("capacity", 1)) >= 4 else 1


func cycle_duration() -> float:
	return float(item.get("cycle", 15.0))


func _board() -> void:
	var cap := int(item.get("capacity", 1))
	var n := mini(cap, queue.size())
	riders.clear()
	for i in n:
		var g = queue.pop_front()
		riders.append(g)
		g.on_board(self, seats[i] if i < seats.size() else null)
	_refresh_queue_slots()
	state = "running"
	_cycle_t = 0.0
	_coaster_progress = 0.0
	if main != null and main.has_method("on_ride_started"):
		main.on_ride_started(self)


func _finish_cycle() -> void:
	for g in riders:
		g.on_ride_finished(self)
	riders.clear()
	state = "cooldown"
	_state_timer = 1.5


## Wird vom Gast beim Einsteigen bezahlt (Fahrpreis), vom Shop beim Kauf.
func record_payment(amount: int, guest: Node) -> void:
	total_earned += amount
	total_served += 1
	if main != null and main.has_method("on_placeable_payment"):
		main.on_placeable_payment(self, amount, guest)


func set_price(p: int) -> void:
	price = maxi(0, p)
	_update_sign()


func set_open(open: bool) -> void:
	is_open = open
	if not open:
		# Schlange aufloesen
		for g in queue.duplicate():
			g.cancel_current_plan()
		queue.clear()
	_update_sign()


func _update_sign() -> void:
	if anim.has("sign"):
		var lbl: Label3D = anim["sign"]
		var suffix := ""
		if category() == "ride":
			suffix = "  ·  %s" % ("inkl." if price == 0 else "%d T" % price)
			if not is_open:
				suffix += "  ·  GESCHLOSSEN"
		elif category() == "shop":
			suffix = "  ·  %d T" % price
		lbl.text = display_name() + suffix


# --- Animationen je Attraktionstyp ----------------------------------------------

func _animate(delta: float) -> void:
	var running := state == "running"
	match String(item.get("id", "")):
		"carousel":
			if running and anim.has("platform"):
				anim["platform"].rotation.y += delta * 1.1
				var t := Time.get_ticks_msec() * 0.004
				for i in seats.size():
					var base_y: float = anim["seat_base_y"][i]
					seats[i].position.y = base_y + sin(t + float(i) * 1.3) * 0.16
		"ferris_wheel":
			if anim.has("pivot"):
				if running:
					anim["pivot"].rotation.z += delta * TAU * 2.0 / cycle_duration()
				for h in anim["hangers"]:
					h.rotation.z = -anim["pivot"].rotation.z
		"bumper_cars":
			if running:
				_update_bumper_cars(delta)
		"drop_tower":
			if anim.has("ring"):
				var target := 1.2
				if running:
					target = _tower_height(_cycle_t / cycle_duration())
				var ring: Node3D = anim["ring"]
				ring.position.y = move_toward(ring.position.y, target, delta * (26.0 if running and target < ring.position.y else 7.0))
		"coaster":
			_update_coaster(delta, running)


func _tower_height(t: float) -> float:
	# Profil: Aufstieg, Halten, Fall, zweiter Aufstieg, Fall, Auspendeln
	if t < 0.32:
		return lerpf(1.2, 20.0, t / 0.32)
	if t < 0.44:
		return 20.0
	if t < 0.54:
		return lerpf(20.0, 2.6, (t - 0.44) / 0.10)
	if t < 0.70:
		return lerpf(2.6, 13.0, (t - 0.54) / 0.16)
	if t < 0.80:
		return lerpf(13.0, 1.4, (t - 0.70) / 0.10)
	return 1.2


func _update_bumper_cars(delta: float) -> void:
	var cars: Array = anim["cars"]
	var states: Array = anim["car_states"]
	for i in cars.size():
		var car: Node3D = cars[i]
		var st: Dictionary = states[i]
		var heading: float = st["heading"] + _rng.randf_range(-1.6, 1.6) * delta
		var vel := Vector3(sin(heading), 0, cos(heading)) * 3.2
		var pos := car.position + vel * delta
		# Bande: Fahrtrichtung an der Radialen spiegeln (sichtbares Abprallen)
		var radial := Vector2(pos.x, pos.z)
		if radial.length() > 4.7:
			var nrm := radial.normalized()
			var v2 := Vector2(vel.x, vel.z).bounce(nrm)
			heading = atan2(v2.x, v2.y) + _rng.randf_range(-0.35, 0.35)
			pos = car.position + Vector3(v2.x, 0, v2.y).normalized() * 3.2 * delta
			st["bump"] = 0.18
		# Wagen-Wagen: bei Kontakt gegenseitig abprallen (Richtungs-Impuls)
		for j in cars.size():
			if j != i and pos.distance_to(cars[j].position) < 1.55:
				var away := (pos - cars[j].position)
				away.y = 0
				if away.length() > 0.01:
					heading = atan2(away.x, away.z) + _rng.randf_range(-0.4, 0.4)
					pos = car.position + away.normalized() * 1.2 * delta
					st["bump"] = 0.18
		car.position = pos
		car.rotation.y = heading
		# Ruckeln kurz nach einem Stoss (verkauft den Aufprall optisch)
		var bump: float = float(st.get("bump", 0.0))
		if bump > 0.0:
			bump = maxf(0.0, bump - delta)
			car.rotation.z = sin(Time.get_ticks_msec() * 0.09) * 0.05 * (bump / 0.18)
			st["bump"] = bump
		else:
			car.rotation.z = 0.0
		st["heading"] = heading
		states[i] = st


func _update_coaster(delta: float, running: bool) -> void:
	if not anim.has("car1"):
		return
	var curve: Curve3D = anim["curve"]
	var length := curve.get_baked_length()
	if running:
		var car1: PathFollow3D = anim["car1"]
		var h := car1.global_position.y
		var v := clampf(sqrt(2.0 * 9.8 * maxf(0.4, 13.2 - h)) * 1.30, 3.2, 19.0)
		_coaster_progress += v * delta
		if _coaster_progress >= length:
			_coaster_progress = length
	else:
		_coaster_progress = 0.0
	anim["car1"].progress = _coaster_progress
	anim["car2"].progress = maxf(0.0, _coaster_progress - 3.4)
