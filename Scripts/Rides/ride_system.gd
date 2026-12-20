class_name ParkwerkRideSystem
extends Node
## Fahrgeschaefte (Phase 4 laut GDD).
##
## Geplant: 18 Fertig-Attraktionen zum Launch, physische Bedienpulte,
## Fahrprogramme, Verschleiss/Wartung/Inspektionen, Ride-POV (F-Taste).
## Phase 9: modularer Coaster-Editor (Stahl/Holz) als Experten-Feature.

var registered_rides: Array = []


func register_ride(ride: Node) -> void:
	if not registered_rides.has(ride):
		registered_rides.append(ride)
