class_name ParkwerkGame
extends Node
## Zentrale Spielsteuerung (Bootstrap / Autoload-Kandidat).
##
## Phase 0: nur Geruest. Spaeter: Spielzustand (Tag/Uhrzeit, Park offen/
## geschlossen), Verdrahtung der Systeme (Economy, Guests, Building),
## Speichern/Laden. Wird in Phase 1 als Autoload registriert.

signal day_started(day_index: int)

var current_day: int = 0
var park_open: bool = false


func start_new_day() -> void:
	current_day += 1
	park_open = true
	day_started.emit(current_day)
