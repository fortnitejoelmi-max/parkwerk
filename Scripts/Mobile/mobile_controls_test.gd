extends Node
## Automatisierter Test der Mobile-Steuerung (PARKWERK).
## Laedt die echte Hauptszene, startet ein Spiel und prueft Joystick,
## Blick-Drag und Interact-Event der MobileControls-Schicht.
## Start: godot --headless --path <projekt> res://Scenes/Mobile/MobileControlsTest.tscn -- --mobile-controls
## Exit-Code = Anzahl der Fehlschlaege.

class _Probe:
	extends Node
	var saw_interact := false

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("interact"):
			saw_interact = true


var _failures := 0


func _ready() -> void:
	_run()


func _check(label: String, cond: bool) -> void:
	if cond:
		print("[MOBILE-TEST] PASS: ", label)
	else:
		_failures += 1
		printerr("[MOBILE-TEST] FAIL: ", label)


func _run() -> void:
	var scene: PackedScene = load("res://Scenes/Parkwerk.tscn")
	_check("Hauptszene ladbar", scene != null)
	if scene == null:
		get_tree().quit(1)
		return
	var inst := scene.instantiate()
	add_child(inst)
	await get_tree().process_frame
	await get_tree().process_frame
	var main := get_tree().get_first_node_in_group("parkwerk_main")
	_check("ParkwerkMain gefunden", main != null)
	if main == null:
		get_tree().quit(1)
		return
	main.start_new_game()
	await get_tree().process_frame
	await get_tree().process_frame
	var controls: Node = inst.get_node_or_null("MobileControls")
	_check("MobileControls vorhanden", controls != null)
	_check("MobileControls aktiv (per --mobile-controls erzwungen)", controls != null and bool(controls.get("active")))
	if controls == null:
		get_tree().quit(1)
		return
	var player: Node3D = main.get("player")
	_check("Spieler gefunden", player != null)

	# 1) Joystick nach vorn -> move_forward-Staerke
	controls.debug_set_joystick(Vector2(0, -1))
	controls._physics_process(0.016)
	var vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	_check("Joystick vorn setzt Vorwaerts-Vektor (y=%.2f)" % vec.y, vec.y < -0.9)
	controls.debug_set_joystick(Vector2.ZERO)
	controls._physics_process(0.016)
	vec = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	_check("Joystick losgelassen -> Vektor 0", vec.length() < 0.01)

	# 2) Blick-Drag rotiert den Spieler
	var before: float = player.rotation.y
	controls.debug_apply_look(Vector2(250.0, 0.0))
	_check("Look-Drag rotiert Spieler (delta=%.3f)" % absf(player.rotation.y - before), absf(player.rotation.y - before) > 0.1)

	# 3) Interact-Button erzeugt ein echtes InputEventAction
	var probe := _Probe.new()
	add_child(probe)
	controls.debug_tap_interact()
	await get_tree().process_frame
	await get_tree().process_frame
	_check("Interact-Event erreicht _unhandled_input", probe.saw_interact)

	print("[MOBILE-TEST] Fertig. Fehlschlaege: ", _failures)
	get_tree().quit(_failures)
