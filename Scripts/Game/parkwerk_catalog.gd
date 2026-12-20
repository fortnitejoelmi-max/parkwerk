class_name ParkwerkCatalog
extends RefCounted
## Bau-Katalog fuer PARKWERK (alle baubaren Objekte mit Kennzahlen).
##
## Felder: id, name, category ("ride"|"shop"|"deco"), cost (Taler),
## radius (Fussabdruck), upkeep (Taler/Tag), price (Standardpreis),
## fun/thrill (0-100, nur Attraktionen), capacity, cycle (Sekunden),
## need ("hunger"|"thirst"|"fun" bei Shops), desc (Kurzbeschreibung).

const ITEMS: Array = [
	# --- Attraktionen -------------------------------------------------------
	{"id": "carousel", "name": "Karussell", "category": "ride", "cost": 6000,
		"radius": 5.5, "upkeep": 50, "price": 0, "fun": 50, "thrill": 10,
		"capacity": 8, "cycle": 16.0, "need": "",
		"desc": "Sanfter Klassiker fuer Familien und Ruhesucher."},
	{"id": "ferris_wheel", "name": "Riesenrad", "category": "ride", "cost": 12000,
		"radius": 7.5, "upkeep": 90, "price": 0, "fun": 55, "thrill": 20,
		"capacity": 16, "cycle": 30.0, "need": "",
		"desc": "Aussicht ueber den ganzen Park, 8 Gondeln."},
	{"id": "bumper_cars", "name": "Autoscooter", "category": "ride", "cost": 9000,
		"radius": 7.0, "upkeep": 70, "price": 0, "fun": 65, "thrill": 40,
		"capacity": 6, "cycle": 18.0, "need": "",
		"desc": "Rempeln erlaubt: 6 Wagen in der Arena."},
	{"id": "drop_tower", "name": "Freifallturm", "category": "ride", "cost": 15000,
		"radius": 4.5, "upkeep": 110, "price": 0, "fun": 70, "thrill": 90,
		"capacity": 8, "cycle": 16.0, "need": "",
		"desc": "24 Meter hoch, freier Fall. Nichts fuer Angst-Hasen."},
	{"id": "coaster", "name": "Achterbahn 'Donnerkeil'", "category": "ride", "cost": 25000,
		"radius": 12.0, "upkeep": 160, "price": 0, "fun": 90, "thrill": 85,
		"capacity": 6, "cycle": 26.0, "need": "",
		"desc": "Fertig-Coaster mit Lifthuegel, Drop und zwei Kurven."},
	# --- Shops ----------------------------------------------------------------
	{"id": "food_stand", "name": "Burger-Stand", "category": "shop", "cost": 3500,
		"radius": 3.0, "upkeep": 30, "price": 8, "fun": 0, "thrill": 0,
		"capacity": 1, "cycle": 0.0, "need": "hunger",
		"desc": "Stellt Hunger. Standardpreis 8 Taler."},
	{"id": "drink_stand", "name": "Getraenke-Stand", "category": "shop", "cost": 3000,
		"radius": 3.0, "upkeep": 25, "price": 5, "fun": 0, "thrill": 0,
		"capacity": 1, "cycle": 0.0, "need": "thirst",
		"desc": "Stellt Durst. Standardpreis 5 Taler."},
	{"id": "souvenir_shop", "name": "Souvenir-Shop", "category": "shop", "cost": 4000,
		"radius": 3.5, "upkeep": 30, "price": 12, "fun": 15, "thrill": 0,
		"capacity": 1, "cycle": 0.0, "need": "fun",
		"desc": "Andenken kaufen macht Gaeste gluecklicher."},
	# --- Deko -------------------------------------------------------------------
	{"id": "tree", "name": "Baum", "category": "deco", "cost": 150,
		"radius": 1.0, "upkeep": 1, "price": 0, "fun": 0, "thrill": 0,
		"capacity": 0, "cycle": 0.0, "need": "", "desc": "Schatten und Gruen."},
	{"id": "bench", "name": "Bank", "category": "deco", "cost": 100,
		"radius": 0.9, "upkeep": 0, "price": 0, "fun": 0, "thrill": 0,
		"capacity": 0, "cycle": 0.0, "need": "", "desc": "Ruheplatz fuer muede Gaeste."},
	{"id": "lamp", "name": "Parklampe", "category": "deco", "cost": 200,
		"radius": 0.7, "upkeep": 1, "price": 0, "fun": 0, "thrill": 0,
		"capacity": 0, "cycle": 0.0, "need": "", "desc": "Leuchtet in der Daemmerung."},
	{"id": "trash_bin", "name": "Muelleimer", "category": "deco", "cost": 80,
		"radius": 0.6, "upkeep": 0, "price": 0, "fun": 0, "thrill": 0,
		"capacity": 0, "cycle": 0.0, "need": "", "desc": "Haelt den Park sauber."},
	{"id": "flower_bed", "name": "Blumenbeet", "category": "deco", "cost": 120,
		"radius": 1.6, "upkeep": 1, "price": 0, "fun": 0, "thrill": 0,
		"capacity": 0, "cycle": 0.0, "need": "", "desc": "Farbklecks am Wegesrand."},
	{"id": "fountain", "name": "Springbrunnen", "category": "deco", "cost": 2500,
		"radius": 3.2, "upkeep": 10, "price": 0, "fun": 0, "thrill": 0,
		"capacity": 0, "cycle": 0.0, "need": "", "desc": "Wahrzeichen fuer Plaetze."},
]

static var _by_id: Dictionary = {}


static func get_item(id: String) -> Dictionary:
	if _by_id.is_empty():
		for it in ITEMS:
			_by_id[it["id"]] = it
	return _by_id.get(id, {})


static func get_by_category(category: String) -> Array:
	var out: Array = []
	for it in ITEMS:
		if it["category"] == category:
			out.append(it)
	return out
