class_name ParkwerkGuestSystem
extends Node
## Gaeste-System.
##
## Phase 0 (funktional): Spawning am Eingang, Zielwahl und Bewegung laufen
## ueber den Wege-Graphen des ParkLayouts (siehe park_layout.gd / guest.gd),
## Warteschlange an der Achterbahn mit Slot-Vorruecken und Fahrt-Takt,
## Despawn am Eingang mit Nachschub, bis die Zielzahl gehalten wird.
##
## Phase 6 laut GDD baut darauf die echte Besucher-KI: Archetypen
## (Adrenalin-Junkie, Angst-Hase, Sparfuchs, Feinschmecker, Familie ...),
## 6 Beduerfnisse (Spass, Hunger, Durst, Toilette, Energie, Komfort),
## Utility-Entscheidungen, Gruppen mit Tagesplaenen, LOD + gestaffelte
## Ticks. Gaeste-Caps je Plattform: Mobile 100-150, PC Hoch 300,
## FULL MAX 600 (siehe Docs/DEVICE-PROFILES.md).

signal guest_spawned(guest: ParkwerkGuest)
signal guest_left(guest: ParkwerkGuest)

@export var target_guests: int = 50
@export var spawn_interval: float = 0.25
@export var queue_advance_interval: float = 3.0
@export var ride_duration: float = 4.0

var layout: ParkwerkParkLayout
var active_guests: Array = []
var total_spawned: int = 0
var total_left: int = 0
var total_rides: int = 0

var _spawn_timer: float = 0.0
var _queue: Array = []  # Achterbahn-Warteschlange, vorne = Index 0
var _rider: ParkwerkGuest = null
var _queue_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	layout = get_tree().get_first_node_in_group("park_layout") as ParkwerkParkLayout
	if layout == null:
		push_error("ParkwerkGuestSystem: kein ParkLayout in Gruppe 'park_layout' gefunden.")


func _process(delta: float) -> void:
	if layout == null:
		return
	# Nachschub: Zielzahl halten, dosiert spawnen.
	if active_guests.size() < target_guests:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = spawn_interval
			_spawn_guest()
	# Warteschlangen-Takt: vorderster Gast faehrt, Rest rueckt nach.
	if _rider == null and not _queue.is_empty():
		_queue_timer -= delta
		if _queue_timer <= 0.0:
			_queue_timer = queue_advance_interval
			_advance_queue()


func _spawn_guest() -> void:
	var guest := ParkwerkGuest.new()
	guest.name = "Guest_%03d" % (total_spawned + 1)
	add_child(guest)
	guest.setup(self, layout, _rng)
	var entrance_pos: Vector3 = layout.get_node_pos("entrance")
	guest.global_position = entrance_pos + Vector3(_rng.randf_range(-1.5, 1.5), 0, _rng.randf_range(0.0, 1.0))
	guest.current_node = "entrance"
	active_guests.append(guest)
	total_spawned += 1
	guest_spawned.emit(guest)
	guest.decide_first_target()


# --- Warteschlange (Achterbahn) -------------------------------------------------

## Gast will sich anstellen. Rueckgabe false = Schlange voll.
func request_coaster_queue(guest: ParkwerkGuest) -> bool:
	if _queue.size() >= ParkwerkParkLayout.QUEUE_CAPACITY:
		return false
	_queue.append(guest)
	guest.enter_queue(layout.get_queue_slot_pos(_queue.size() - 1))
	return true


func _advance_queue() -> void:
	var next: ParkwerkGuest = _queue.pop_front()
	_rider = next
	next.start_ride(layout.get_ride_pos(), ride_duration)
	# Alle verbleibenden Gaeste einen Slot nach vorne schicken.
	for i in _queue.size():
		_queue[i].set_queue_slot(layout.get_queue_slot_pos(i))


func on_ride_finished(guest: ParkwerkGuest) -> void:
	if _rider == guest:
		_rider = null
	total_rides += 1


# --- Ausgang ---------------------------------------------------------------------

func on_guest_reached_exit(guest: ParkwerkGuest) -> void:
	active_guests.erase(guest)
	total_left += 1
	guest_left.emit(guest)
	guest.queue_free()


# --- Auswertung --------------------------------------------------------------------

func get_guest_count() -> int:
	return active_guests.size()


func get_stats() -> Dictionary:
	return {
		"active": active_guests.size(),
		"total_spawned": total_spawned,
		"total_left": total_left,
		"total_rides": total_rides,
		"queue_length": _queue.size(),
		"riding": 1 if _rider != null else 0,
	}
