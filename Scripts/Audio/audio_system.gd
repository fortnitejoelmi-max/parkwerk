class_name ParkwerkAudioSystem
extends Node
## Sound-System (eigene Phase 11 laut GDD).
##
## Verbindliche Regel des Nutzers: KEINE Einheits-Loops. Alle wiederholten
## Geraeusche laufen ueber Varianten-Pools mit Shuffle-Bag (kein Clip
## zweimal direkt hintereinander) plus begrenzter Zufalls-Pitch/-Lautstaerke.
## Umsetzung spaeter ueber AudioStreamPlayer3D-Pools + Randomisierung,
## Distanzdaempfung und feste Voice-Budgets (Mobile Standard: max. 24
## gleichzeitige Stimmen).

var max_simultaneous_voices: int = 24  # Mobile Standard; PC hoeher.


func pick_variant(pool: Array, last_index: int) -> int:
	## Shuffle-Bag-Prinzip: nie denselben Index zweimal in Folge.
	if pool.size() <= 1:
		return 0
	var idx: int = randi() % pool.size()
	if idx == last_index:
		idx = (idx + 1) % pool.size()
	return idx
