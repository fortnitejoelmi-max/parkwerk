class_name ParkwerkShopSystem
extends Node
## Shop-System (Phase 5 laut GDD, Vertikal-Slice zuerst).
##
## Geplant: physische Ware (Kisten tragen, Regale fuellen), Lager,
## Preisschilder direkt am Objekt + Bulk-Preise per Tablet, Kassenarbeit
## als Minispiel, Haltbarkeit, attraktionsspezifisches Merchandise.

var registered_shops: Array = []


func register_shop(shop: Node) -> void:
	if not registered_shops.has(shop):
		registered_shops.append(shop)
