class_name ParkwerkBuildingSystem
extends Node3D
## Bau-System (Phase 2 laut GDD).
##
## Geplant: Ghost-Platzierung in Ego-Sicht (Vorschau gruen/rot),
## Snap-Optionen (45-Grad-Drehung, Raster), Undo/Redo (100 Aktionen),
## Wege ziehen, Deko-Ensembles. Eintrittspunkt wird der Build-Modus
## des Spielers (Hotbar-Werkzeug "Bau-Tablet").

signal object_placed(node: Node3D)
signal object_removed(node: Node3D)

var build_mode_active: bool = false


func set_build_mode(active: bool) -> void:
	build_mode_active = active
