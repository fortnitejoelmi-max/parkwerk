class_name ParkwerkEconomy
extends Node
## Wirtschafts-System (Phase 3 laut GDD).
##
## Geplant: Startkapital 75.000 Taler, Eintritt + optionale Fahrpreise,
## Shop-Umsaetze, Lieferanten mit Preisschwankungen und Vertraegen,
## laufende Kosten (Personal, Wartung, Strom), Kredite und ein
## Rettungsszenario statt Spielstand-Verlust bei Insolvenz.

signal money_changed(new_balance: int)

var balance: int = 75000


func earn(amount: int) -> void:
	if amount == 0:
		return
	balance += amount
	money_changed.emit(balance)


func can_afford(amount: int) -> bool:
	return balance >= amount


func spend(amount: int) -> bool:
	if not can_afford(amount):
		return false
	balance -= amount
	money_changed.emit(balance)
	return true
