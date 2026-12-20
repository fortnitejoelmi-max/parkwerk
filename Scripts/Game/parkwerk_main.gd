class_name ParkwerkMain
extends Node3D
## Zentrale Spielsteuerung von PARKWERK: Zustaende (Menue/Spielen/Bauen),
## Spieluhr + Tageszyklus, Gaeste-Spawning, Bau-Modus mit Ghost,
## Interaktion, Wirtschaft (ueber ParkwerkEconomy), Speichern/Laden,
## Tagesbilanz mit Rettungs-Kredit statt Spielende bei Insolvenz.

const SAVE_PATH := "user://parkwerk_save.json"
const DAY_START := 480.0    # 08:00
const DAY_END := 1320.0     # 22:00
const MAX_GUESTS := 140
const SPEEDS: Array = [0.0, 1.0, 2.5, 5.0]

var economy: ParkwerkEconomy
var network: ParkwerkPathNetwork
var sound: ParkwerkSoundBank
var ui: ParkwerkGameUI
var world: ParkwerkWorldBuilder

# Personal: Kassierer (einstellbar, Tageslohn als laufende Kosten)
const CASHIER_WAGE := 90
var cashier_count: int = 0

var state: String = "menu"  # menu | play | build | report
var build_phase: String = ""  # choose | place | demolish
var overlay: String = ""      # "" | pause | tablet | price

var day: int = 1
var minutes: float = DAY_START
var entry_fee: int = 15
var speed_index: int = 1
var buildings: Array = []
var guests: Array = []
var ledger: Dictionary = {}
var rating_sum: float = 0.0
var rating_count: int = 0
var guests_today: int = 0
var turned_away: int = 0

var player: ParkwerkPlayer
var sun: DirectionalLight3D
var menu_camera: Camera3D
var world_env: WorldEnvironment

var _rng := RandomNumberGenerator.new()
var _spawn_timer: float = 1.0
var _hud_timer: float = 0.0
var _closing: bool = false
var _close_started_msec: int = 0
var _menu_angle: float = 0.0

var _ghost: ParkwerkPlaceable = null
var _ghost_item: Dictionary = {}
var _ghost_valid: bool = false
var _ghost_rot: float = 0.0
var _price_target: ParkwerkPlaceable = null
var _smoke: bool = false


func _ready() -> void:
	_rng.randomize()
	add_to_group("parkwerk_main")
	network = ParkwerkPathNetwork.new()
	world = ParkwerkWorldBuilder.new()
	world.build(self)
	economy = ParkwerkEconomy.new()
	add_child(economy)
	sound = ParkwerkSoundBank.new()
	add_child(sound)
	player = $Player
	sun = $Sun
	menu_camera = $MenuCamera
	world_env = $WorldEnvironment
	ui = ParkwerkGameUI.new()
	ui.main = self
	add_child(ui)
	_reset_ledger()
	_update_sun()
	ui.show_main_menu(has_save())
	_refresh_input_state()
	_smoke = OS.get_cmdline_user_args().has("--smoke-test")
	if _smoke:
		call_deferred("_run_smoke_test")
	if OS.get_cmdline_user_args().has("--screenshot"):
		call_deferred("_run_screenshot_mode")


func _reset_ledger() -> void:
	ledger = {"entry": 0, "rides": 0, "shops": 0, "build": 0, "demolish": 0, "costs": 0}


# --- Haupt-Schleife ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if state == "menu":
		_menu_angle += delta * 0.045
		var r := 58.0
		menu_camera.global_position = Vector3(sin(_menu_angle) * r, 27.0, cos(_menu_angle) * r - 10.0)
		menu_camera.look_at(Vector3(0, 2, -12), Vector3.UP)
		return
	if state != "play" and state != "build":
		return
	if overlay == "pause":
		return
	if _closing:
		# Gaeste verlassen den Park; danach Bilanz (spaetestens nach 25 s)
		if guests.is_empty() or Time.get_ticks_msec() - _close_started_msec > 25000:
			if not guests.is_empty():
				for g in guests.duplicate():
					guests.erase(g)
					g.queue_free()
			_end_day()
		return
	if overlay == "":
		minutes += delta  # 1 Spielminute pro Echtsekunde bei Speed 1 (delta ist zeitskaliert)
		_update_sun()
		_spawn_logic(delta)
		if minutes >= DAY_END:
			_begin_closing()
	if state == "build" and build_phase == "place":
		_update_ghost()
	if state == "play" and overlay == "":
		_update_interact_prompt()
	_hud_timer -= delta
	if _hud_timer <= 0.0:
		_hud_timer = 0.2
		_refresh_hud()


func _spawn_logic(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = _spawn_interval()
	if minutes >= 20.5 * 60.0:
		return
	if guests.size() >= MAX_GUESTS:
		return
	_spawn_guest()


func _spawn_interval() -> float:
	var rating_factor := 0.55
	if rating_count > 0:
		rating_factor = clampf(current_rating() / 100.0, 0.15, 1.0)
	var phase_factor := 1.0
	var h := minutes / 60.0
	if h < 10.0:
		phase_factor = 1.35
	elif h < 16.0:
		phase_factor = 0.8
	elif h >= 18.0:
		phase_factor = 1.5
	return 2.6 * (1.35 - rating_factor * 0.7) * phase_factor


func _spawn_guest() -> void:
	var roll := _rng.randf()
	var gtype := 1
	if roll < 0.30:
		gtype = 0
	elif roll < 0.70:
		gtype = 1
	else:
		gtype = 2
	var guest := ParkwerkGameGuest.new()
	guest.name = "Guest"
	add_child(guest)
	guest.setup(self, network, gtype, _rng)
	if guest.wallet < entry_fee + 12:
		# Zu teuer: Gast dreht am Tor um.
		turned_away += 1
		guest.queue_free()
		return
	guest.global_position = Vector3(_rng.randf_range(-1.5, 1.5), 0, 54)
	guests.append(guest)
	guests_today += 1
	economy.earn(entry_fee)
	ledger["entry"] += entry_fee
	guest.start_visit()


# --- Gaeste-/Objekt-Ereignisse --------------------------------------------------------------

func on_guest_left(guest: ParkwerkGameGuest) -> void:
	rating_sum += guest.personal_rating()
	rating_count += 1
	guests.erase(guest)
	guest.queue_free()


func on_guest_purchase(guest: ParkwerkGameGuest, shop: ParkwerkPlaceable) -> void:
	sound.play_at(sound.sfx_coin, shop.global_position, -10.0)


func on_ride_started(ride: ParkwerkPlaceable) -> void:
	sound.play_at(sound.sfx_pop, ride.global_position, -12.0)


func on_placeable_payment(p: ParkwerkPlaceable, amount: int, _guest: Node) -> void:
	economy.earn(amount)
	if p.category() == "ride":
		ledger["rides"] += amount
	elif p.category() == "shop":
		ledger["shops"] += amount


func get_rides() -> Array:
	var out: Array = []
	for b in buildings:
		if b.category() == "ride":
			out.append(b)
	return out


func get_shops() -> Array:
	var out: Array = []
	for b in buildings:
		if b.category() == "shop":
			out.append(b)
	return out


# --- Personal: Kassierer ---------------------------------------------------------------------

## Ein Shop verkauft nur mit besetzter Kasse: entweder steht ein
## eingestellter Kassierer am Stand oder der Spieler kassiert selbst
## (steht in der Naehe der Theke).
func is_shop_staffed(shop: ParkwerkPlaceable) -> bool:
	if shop.cashier != null:
		return true
	if player == null or not is_instance_valid(player):
		return false
	return player.global_position.distance_to(shop.global_position) < 7.5


func hire_cashier() -> void:
	cashier_count += 1
	_refresh_cashiers()
	sound.play(sound.sfx_click)
	ui.show_toast("Kassierer eingestellt (Lohn %d T/Tag). Gesamt: %d" % [CASHIER_WAGE, cashier_count])
	if overlay == "tablet":
		ui.show_tablet(entry_fee, get_tablet_stats(), buildings)


func fire_cashier() -> void:
	if cashier_count <= 0:
		return
	cashier_count -= 1
	_refresh_cashiers()
	sound.play(sound.sfx_click)
	ui.show_toast("Kassierer entlassen. Gesamt: %d" % cashier_count)
	if overlay == "tablet":
		ui.show_tablet(entry_fee, get_tablet_stats(), buildings)


func cashier_info() -> String:
	var unstaffed := 0
	for s in get_shops():
		if not is_shop_staffed(s):
			unstaffed += 1
	return "Kassierer: %d (Lohn %d T/Tag)%s" % [cashier_count, CASHIER_WAGE,
		" · Shops ohne besetzte Kasse: %d" % unstaffed if unstaffed > 0 else ""]


func _refresh_cashiers() -> void:
	var shops := get_shops()
	for i in shops.size():
		var s: ParkwerkPlaceable = shops[i]
		var want := i < cashier_count
		if want and s.cashier == null:
			var fig := ParkwerkFigure.new()
			fig.name = "Cashier"
			s.add_child(fig)
			fig.position = Vector3(0, 0, 2.15)
			fig.build_figure({
				"shirt": Color(0.1, 0.5, 0.5),
				"pants": Color(0.16, 0.16, 0.2),
				"skin": ParkwerkGameGuest.SKIN_TONES[i % ParkwerkGameGuest.SKIN_TONES.size()],
				"hair": ParkwerkGameGuest.HAIR_COLORS[i % ParkwerkGameGuest.HAIR_COLORS.size()],
				"cap": true,
				"scale": 1.0,
			})
			s.cashier = fig
		elif not want and s.cashier != null:
			s.cashier.queue_free()
			s.cashier = null


func is_closing() -> bool:
	return _closing


func current_rating() -> float:
	var beauty := 0.0
	for b in buildings:
		if b.category() == "deco":
			beauty += 0.9
	beauty = minf(beauty, 10.0)
	if rating_count == 0:
		return clampf(52.0 + beauty, 0.0, 100.0)
	return clampf(0.92 * (rating_sum / float(rating_count)) + beauty, 0.0, 100.0)


# --- Tageszyklus --------------------------------------------------------------------------------

func _update_sun() -> void:
	# Sonnenhoehe: 08:00 -> 19 Grad (tief & warm), 13:00 -> 58, 20:00 -> 7, 22:00 -> -6
	var elev := 0.0
	if minutes < 780.0:
		elev = lerpf(19.0, 58.0, (minutes - 480.0) / 300.0)
	elif minutes < 1200.0:
		elev = lerpf(58.0, 7.0, (minutes - 780.0) / 420.0)
	else:
		elev = lerpf(7.0, -6.0, (minutes - 1200.0) / 120.0)
	sun.rotation_degrees = Vector3(-elev, -38.0, 0.0)
	var day_f := clampf(sin(deg_to_rad(elev)), 0.06, 1.0)
	sun.light_energy = 0.3 + day_f * 0.95
	# Golden-Hour-Faerbung: tiefe Sonne = deutlich waermeres Licht
	sun.light_color = Color(1.0, lerpf(0.62, 0.94, day_f), lerpf(0.38, 0.82, day_f))
	var dusk := smoothstep(1020.0, 1200.0, minutes)
	for l in world.dusk_lights:
		(l as OmniLight3D).light_energy = dusk * 1.0


func _begin_closing() -> void:
	_closing = true
	_close_started_msec = Time.get_ticks_msec()
	for g in guests.duplicate():
		g.force_leave()
	ui.show_toast("22:00 Uhr - der Park schliesst. Gaeste verlassen den Park ...")
	sound.play(sound.sfx_jingle)


func _end_day() -> void:
	_closing = false
	# Laufende Kosten: Unterhalt je Objekt + Kassierer-Loehne
	var upkeep := 0
	for b in buildings:
		upkeep += int(b.item.get("upkeep", 0))
	var staff := cashier_count * CASHIER_WAGE
	var costs := upkeep + staff
	ledger["costs"] = costs
	economy.earn(-costs)
	var revenue: int = ledger["entry"] + ledger["rides"] + ledger["shops"]
	var profit := revenue - costs
	var bailout := ""
	if economy.balance < -3000:
		economy.earn(10000)
		bailout = "\n\nDie Bank gewaehrt einen Notkredit von 10.000 T (Rettung statt Pleite)."
	var text := "Tag %d ist vorbei.\n\n" % day
	text += "Gaeste heute: %d   (abgewiesen am Tor: %d)\n" % [guests_today, turned_away]
	text += "Bewertung: %.0f %%\n\n" % current_rating()
	text += "Einnahmen Eintritt:  %s T\n" % ui._fmt(ledger["entry"])
	text += "Einnahmen Fahrten:   %s T\n" % ui._fmt(ledger["rides"])
	text += "Einnahmen Shops:     %s T\n" % ui._fmt(ledger["shops"])
	text += "Kosten (Unterhalt + Personal):  -%s T\n" % ui._fmt(costs)
	text += "------------------------------\n"
	text += "Tagesergebnis: %s%s T\n" % ["+" if profit >= 0 else "", ui._fmt(profit)]
	text += "Kontostand: %s T%s" % [ui._fmt(economy.balance), bailout]
	state = "report"
	get_tree().paused = true
	ui.show_report(text)
	_refresh_input_state()


func next_day() -> void:
	day += 1
	minutes = DAY_START
	guests_today = 0
	turned_away = 0
	_reset_ledger()
	_update_sun()
	ui.hide_report()
	get_tree().paused = false
	state = "play"
	save_game()
	_refresh_input_state()
	sound.play(sound.sfx_jingle)


# --- Spiel starten / Menue ---------------------------------------------------------------------------

func start_new_game() -> void:
	_clear_world_objects()
	economy.balance = 75000
	economy.money_changed.emit(economy.balance)
	day = 1
	minutes = DAY_START
	entry_fee = 15
	rating_sum = 0.0
	rating_count = 0
	guests_today = 0
	turned_away = 0
	_closing = false
	cashier_count = 0
	_reset_ledger()
	_begin_play()


func continue_game() -> void:
	if not load_game():
		return
	_begin_play()


func _begin_play() -> void:
	ui.hide_main_menu()
	state = "play"
	set_speed(1)
	_update_sun()
	_refresh_hud()
	_refresh_input_state()
	sound.start_ambience()
	ui.show_toast("Willkommen in deinem Park! Baue mit (B) deine erste Attraktion.")


func to_main_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	close_price_panel()
	ui.hide_tablet()
	ui.show_pause(false)
	overlay = ""
	if state == "build":
		_exit_build_mode()
	state = "menu"
	ui.show_main_menu(has_save())
	_refresh_input_state()


func quit_game() -> void:
	get_tree().quit()


func _clear_world_objects() -> void:
	for b in buildings.duplicate():
		b.queue_free()
	buildings.clear()
	for g in guests.duplicate():
		g.queue_free()
	guests.clear()


# --- Geschwindigkeit / Pause --------------------------------------------------------------------------------

func set_speed(idx: int) -> void:
	speed_index = idx
	if state != "play" and state != "build":
		return
	if SPEEDS[idx] == 0.0:
		get_tree().paused = true
	else:
		get_tree().paused = false
		Engine.time_scale = SPEEDS[idx]
	if overlay == "pause":
		overlay = ""
		ui.show_pause(false)
		_refresh_input_state()


func open_pause_menu() -> void:
	if state != "play" and state != "build":
		return
	overlay = "pause"
	get_tree().paused = true
	ui.show_pause(true)
	_refresh_input_state()


func close_pause_menu() -> void:
	overlay = ""
	ui.show_pause(false)
	get_tree().paused = false
	_refresh_input_state()


# --- Bau-Modus -------------------------------------------------------------------------------------------------

func open_build_menu() -> void:
	if state != "play":
		return
	state = "build"
	build_phase = "choose"
	ui.set_build_bar_visible(true)
	ui.set_build_hint("")
	_refresh_input_state()
	sound.play(sound.sfx_click)


func close_build_menu() -> void:
	if state != "build":
		return
	_exit_build_mode()
	state = "play"
	_refresh_input_state()


func _exit_build_mode() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	build_phase = ""
	ui.set_build_bar_visible(false)
	ui.set_build_hint("")
	ui.set_interact_prompt("")


func select_build_item(id: String) -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_ghost_item = ParkwerkCatalog.get_item(id)
	if _ghost_item.is_empty():
		return
	_ghost = ParkwerkFactory.create(_ghost_item, true)
	add_child(_ghost)
	build_phase = "place"
	ui.set_build_hint("Linksklick: Bauen · R: Drehen · Rechtsklick/Esc: Zurueck · Kosten: %s T" % ui._fmt(int(_ghost_item["cost"])))
	_refresh_input_state()
	sound.play(sound.sfx_click)


func enter_demolish() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	build_phase = "demolish"
	ui.set_build_hint("Linksklick: Objekt abreissen (70 % Kosten zurueck) · Rechtsklick/Esc: Zurueck")
	_refresh_input_state()


func _ghost_position() -> Vector3:
	var cam := player.get_node("Head/Camera3D") as Camera3D
	var from := cam.global_position
	var to := from + (-cam.global_transform.basis.z) * 70.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return Vector3.ZERO
	var p: Vector3 = hit["position"]
	return Vector3(round(p.x), 0.0, round(p.z))


func _placement_valid(pos: Vector3, item: Dictionary) -> bool:
	var r := float(item.get("radius", 1.0))
	if absf(pos.x) > 97.0 - r or pos.z > 49.0 - r or pos.z < -97.0 + r:
		return false
	if network.circle_hits_street(Vector2(pos.x, pos.z), r + 0.3):
		return false
	for b in buildings:
		var d := Vector2(pos.x - b.global_position.x, pos.z - b.global_position.z).length()
		if d < r + b.radius() + 0.3:
			return false
	return true


func _update_ghost() -> void:
	if _ghost == null:
		return
	var pos := _ghost_position()
	_ghost.global_position = pos
	_ghost.rotation.y = _ghost_rot
	_ghost_valid = _placement_valid(pos, _ghost_item) and economy.can_afford(int(_ghost_item["cost"]))
	ParkwerkFactory.set_ghost_valid(_ghost, _ghost_valid)


func place_building(item: Dictionary, pos: Vector3, rot_y: float, charge: bool = true) -> ParkwerkPlaceable:
	if charge:
		if not economy.spend(int(item["cost"])):
			return null
		ledger["build"] += int(item["cost"])
	var p := ParkwerkFactory.create(item)
	add_child(p)
	p.global_position = pos
	p.rotation.y = rot_y
	p.setup(item, self)
	buildings.append(p)
	p._update_sign()
	_refresh_cashiers()
	return p


func _try_place_ghost() -> void:
	if _ghost == null or not _ghost_valid:
		sound.play(sound.sfx_error)
		if not economy.can_afford(int(_ghost_item["cost"])):
			ui.show_toast("Nicht genug Geld!")
		else:
			ui.show_toast("Hier kann nicht gebaut werden.")
		return
	var p := place_building(_ghost_item, _ghost.global_position, _ghost_rot)
	if p != null:
		sound.play_at(sound.sfx_build, p.global_position)
		ui.show_toast("Gebaut: %s" % p.display_name())


func demolish_placeable(p: ParkwerkPlaceable) -> void:
	if p == null or not is_instance_valid(p):
		return
	# Fahrende Gaeste nicht mitten aus der Fahrt reissen
	if not p.riders.is_empty():
		ui.show_toast("Laeuft gerade - Abriss nicht moeglich.")
		return
	for g in p.queue.duplicate():
		g.cancel_current_plan()
	for g in p.serve_queue.duplicate():
		g.cancel_current_plan()
	if p.serving != null and is_instance_valid(p.serving):
		p.serving.cancel_current_plan()
	var refund := int(float(int(p.item.get("cost", 0))) * 0.7)
	economy.earn(refund)
	ledger["demolish"] += refund
	buildings.erase(p)
	_refresh_cashiers()
	sound.play_at(sound.sfx_build, p.global_position)
	ui.show_toast("Abgerissen: %s (+%s T)" % [p.display_name(), ui._fmt(refund)])
	p.queue_free()


func demolish_from_panel(p: ParkwerkPlaceable) -> void:
	close_price_panel()
	demolish_placeable(p)


# --- Interaktion / Preise -------------------------------------------------------------------------------------------

func _raycast_placeable() -> ParkwerkPlaceable:
	var cam := player.get_node("Head/Camera3D") as Camera3D
	var from := cam.global_position
	var to := from + (-cam.global_transform.basis.z) * 8.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider: Object = hit["collider"]
	if collider is Node and (collider as Node).get_parent() is ParkwerkPlaceable:
		return (collider as Node).get_parent() as ParkwerkPlaceable
	return null


func _update_interact_prompt() -> void:
	var p := _raycast_placeable()
	if p != null and p.category() != "deco":
		ui.set_interact_prompt("E – Preis & Verwaltung: %s" % p.display_name())
	else:
		ui.set_interact_prompt("")


func _open_price_panel(p: ParkwerkPlaceable) -> void:
	_price_target = p
	overlay = "price"
	ui.show_price_panel(p)
	_refresh_input_state()
	sound.play(sound.sfx_click)


func close_price_panel() -> void:
	if overlay != "price":
		return
	overlay = ""
	_price_target = null
	ui.hide_price_panel()
	_refresh_input_state()


func adjust_price(p: ParkwerkPlaceable, delta_price: int) -> void:
	if p == null or not is_instance_valid(p):
		return
	var step := 1
	if p.category() == "ride" and p.price >= 10:
		step = 2
	p.set_price(p.price + delta_price * step)
	ui.refresh_price_panel()
	sound.play(sound.sfx_click)


func toggle_placeable_open(p: ParkwerkPlaceable) -> void:
	if p == null or not is_instance_valid(p):
		return
	p.set_open(not p.is_open)
	ui.refresh_price_panel()
	ui.show_toast("%s ist jetzt %s." % [p.display_name(), "geoeffnet" if p.is_open else "geschlossen"])


func adjust_entry_fee(delta_fee: int) -> void:
	entry_fee = clampi(entry_fee + delta_fee, 0, 60)
	ui.show_tablet(entry_fee, get_tablet_stats(), buildings)
	sound.play(sound.sfx_click)


func toggle_tablet() -> void:
	if state != "play" and state != "build":
		return
	if overlay == "tablet":
		overlay = ""
		ui.hide_tablet()
	else:
		if overlay == "price":
			close_price_panel()
		overlay = "tablet"
		ui.show_tablet(entry_fee, get_tablet_stats(), buildings)
	_refresh_input_state()


func get_tablet_stats() -> String:
	var revenue: int = ledger["entry"] + ledger["rides"] + ledger["shops"]
	var upkeep := 0
	for b in buildings:
		upkeep += int(b.item.get("upkeep", 0))
	var staff := cashier_count * CASHIER_WAGE
	return "Tag %d · %02d:%02d · Gaeste im Park: %d · Bewertung: %.0f %%\nHeute: Einnahmen %s T · erwartete Tageskosten %s T · Gebaut fuer %s T" % [
		day, int(minutes) / 60, int(minutes) % 60, guests.size(), current_rating(),
		ui._fmt(revenue), ui._fmt(upkeep + staff), ui._fmt(ledger["build"])]


# --- Eingabe -------------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_cancel()
		return
	if state == "play" or state == "build":
		if event.is_action_pressed("tablet"):
			toggle_tablet()
			return
		if event.is_action_pressed("build_toggle"):
			if state == "play":
				open_build_menu()
			else:
				close_build_menu()
			return
	if state == "build" and build_phase == "place" and event.is_action_pressed("rotate_build"):
		_ghost_rot += PI / 4.0
		return
	if state == "build" and (build_phase == "place" or build_phase == "demolish"):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if build_phase == "place":
					_try_place_ghost()
				else:
					var p := _raycast_placeable()
					if p != null:
						demolish_placeable(p)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				build_phase = "choose"
				if _ghost != null:
					_ghost.queue_free()
					_ghost = null
				ui.set_build_hint("")
				_refresh_input_state()
		return
	if state == "play" and overlay == "" and event.is_action_pressed("interact"):
		var p := _raycast_placeable()
		if p != null and p.category() != "deco":
			_open_price_panel(p)


func _handle_cancel() -> void:
	if overlay == "price":
		close_price_panel()
	elif overlay == "tablet":
		toggle_tablet()
	elif overlay == "pause":
		close_pause_menu()
	elif state == "build":
		if build_phase == "place" or build_phase == "demolish":
			build_phase = "choose"
			if _ghost != null:
				_ghost.queue_free()
				_ghost = null
			ui.set_build_hint("")
			_refresh_input_state()
		else:
			close_build_menu()
	elif state == "play":
		open_pause_menu()


func _refresh_input_state() -> void:
	if player == null:
		return
	var locked := false
	var mouse_visible := false
	if state == "menu" or state == "report":
		locked = true
		mouse_visible = true
	elif overlay != "":
		locked = true
		mouse_visible = true
	elif state == "build" and build_phase == "choose":
		locked = true
		mouse_visible = true
	player.controls_locked = locked
	player.visible = state != "menu"
	if state != "menu":
		menu_camera.current = false
		(player.get_node("Head/Camera3D") as Camera3D).make_current()
	else:
		menu_camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if mouse_visible else Input.MOUSE_MODE_CAPTURED


func _refresh_hud() -> void:
	ui.set_hud(economy.balance, day, minutes, guests.size(), current_rating(), rating_count > 0)
	sound.set_crowd_level(guests.size())


# --- Speichern / Laden -----------------------------------------------------------------------------------------------------

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data := {
		"version": 1,
		"money": economy.balance,
		"day": day,
		"entry_fee": entry_fee,
		"rating_sum": rating_sum,
		"rating_count": rating_count,
		"cashiers": cashier_count,
		"buildings": [],
	}
	for b in buildings:
		data["buildings"].append({
			"id": String(b.item.get("id", "")),
			"x": b.global_position.x,
			"z": b.global_position.z,
			"rot": b.rotation.y,
			"price": b.price,
			"open": b.is_open,
			"served": b.total_served,
			"earned": b.total_earned,
		})
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_clear_world_objects()
	day = int(parsed.get("day", 1))
	minutes = DAY_START
	entry_fee = int(parsed.get("entry_fee", 15))
	rating_sum = float(parsed.get("rating_sum", 0.0))
	rating_count = int(parsed.get("rating_count", 0))
	cashier_count = int(parsed.get("cashiers", 0))
	guests_today = 0
	turned_away = 0
	_closing = false
	_reset_ledger()
	economy.balance = int(parsed.get("money", 75000))
	economy.money_changed.emit(economy.balance)
	for bd in parsed.get("buildings", []):
		var item := ParkwerkCatalog.get_item(String(bd.get("id", "")))
		if item.is_empty():
			continue
		var p := place_building(item, Vector3(float(bd["x"]), 0, float(bd["z"])), float(bd.get("rot", 0.0)), false)
		if p != null:
			p.set_price(int(bd.get("price", p.price)))
			p.total_served = int(bd.get("served", 0))
			p.total_earned = int(bd.get("earned", 0))
			if not bool(bd.get("open", true)):
				p.set_open(false)
	_refresh_cashiers()
	return true


# --- Rauchtest (Entwickler): startet ein Spiel, baut, simuliert, berichtet -------------------------------------------------

func _demo_spots() -> Array:
	return [
		["carousel", Vector3(-14, 0, -18), 0.0],
		["ferris_wheel", Vector3(30, 0, 36), PI],
		["coaster", Vector3(-32, 0, -24), 0.0],
		["bumper_cars", Vector3(32, 0, -20), PI],
		["drop_tower", Vector3(-14, 0, 14), 0.0],
		["food_stand", Vector3(10, 0, -16), PI],
		["drink_stand", Vector3(12, 0, 16), PI],
		["souvenir_shop", Vector3(-12, 0, 33), 0.0],
		["fountain", Vector3(14, 0, -56), 0.0],
		["tree", Vector3(-8, 0, 30), 0.0],
		["bench", Vector3(6, 0, -22), 0.0],
		["lamp", Vector3(-6, 0, -34), 0.0],
	]


func _run_smoke_test() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	print("[SMOKE] Start")
	start_new_game()
	var spots: Array = _demo_spots()
	var start_balance := economy.balance
	for s in spots:
		var item := ParkwerkCatalog.get_item(s[0])
		var ok := _placement_valid(s[1], item)
		var p := place_building(item, s[1], s[2])
		print("[SMOKE] Bau %s an %s: gueltig=%s gebaut=%s" % [s[0], str(s[1]), str(ok), str(p != null)])
	print("[SMOKE] Kontostand nach Bau: %d (Start %d)" % [economy.balance, start_balance])
	# Personal: 2 Kassierer einstellen (3 Shops -> Souvenir bleibt unbesetzt)
	hire_cashier()
	hire_cashier()
	for s in get_shops():
		print("[SMOKE] Shop %s: Kassierer=%s besetzt=%s" % [s.display_name(), str(s.cashier != null), str(is_shop_staffed(s))])
	# Gaeste einlassen und simulieren (Speed 3 = 5x)
	set_speed(3)
	for i in 40:
		_spawn_guest()
	print("[SMOKE] Gaeste aktiv: %d" % guests.size())
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 45000:
		await get_tree().process_frame
	print("[SMOKE] Nach Sim: Gaeste aktiv=%d, bedient gesamt=%d, Ledger=%s, Kontostand=%d" % [
		guests.size(), rating_count, str(ledger), economy.balance])
	var served_rides := 0
	for b in buildings:
		served_rides += b.total_served
		print("[SMOKE]   %s: bedient=%d eingenommen=%d Schlange=%d" % [b.display_name(), b.total_served, b.total_earned, b.queue_length()])
	print("[SMOKE] Objekt-Bedienungen gesamt: %d" % served_rides)
	# Gaeste zum Ausgang schicken -> Bewertungs-Aggregation pruefen
	for g in guests.duplicate():
		g.force_leave()
	var t2 := Time.get_ticks_msec()
	while rating_count == 0 and Time.get_ticks_msec() - t2 < 12000:
		await get_tree().process_frame
	print("[SMOKE] Bewertungen nach Ausgang: count=%d rating=%.0f" % [rating_count, current_rating()])
	# Speichern + Laden pruefen
	save_game()
	var ok_load := load_game()
	print("[SMOKE] Save/Load ok=%s, Gebaeude nach Load=%d" % [str(ok_load), buildings.size()])
	# Tagesende erzwingen
	minutes = DAY_END - 1.0
	_begin_closing()
	var t1 := Time.get_ticks_msec()
	while state != "report" and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
	print("[SMOKE] Tagesende erreicht: state=%s Kontostand=%d" % [state, economy.balance])
	print("[SMOKE] Fertig")
	get_tree().quit()


# --- Screenshot-Modus (Entwickler): Demo-Park aufbauen und echte Bilder sichern --------

func _wait_real(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await get_tree().process_frame


func _snap(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("[SHOT] ", path, " err=", err, " size=", img.get_size())


func _run_screenshot_mode() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	start_new_game()
	for s in _demo_spots():
		var item := ParkwerkCatalog.get_item(s[0])
		place_building(item, s[1], s[2])
	hire_cashier()
	hire_cashier()
	set_speed(2)
	for i in 55:
		_spawn_guest()
	# Blick 1: vom Eingang Richtung Parkmitte (Karussell, Turm, Riesenrad)
	# Godot-Blickrichtung ist -Z: yaw = atan2(-dx, -dz) fuer Zielrichtung (dx, dz)
	player.global_position = Vector3(10, 0.4, 34)
	player.rotation.y = atan2(20.0, 50.0)
	(player.get_node("Head") as Node3D).rotation.x = -0.10
	await _wait_real(7.0)
	await _snap("/home/hatch/workspace/tycoon-game/builds/screenshot_eingang.png")
	# Blick 2: zur Achterbahn und zum Autoscooter
	player.global_position = Vector3(18, 0.4, -6)
	player.rotation.y = atan2(50.0, 18.0)
	await _wait_real(3.0)
	await _snap("/home/hatch/workspace/tycoon-game/builds/screenshot_achterbahn.png")
	# Blick 3: Hauptmenue-Ansicht (Orbit-Kamera)
	to_main_menu()
	await _wait_real(2.0)
	await _snap("/home/hatch/workspace/tycoon-game/builds/screenshot_menue.png")
	print("[SHOT] Fertig")
	get_tree().quit()
