class_name ParkwerkMobileControls
extends CanvasLayer
## Touch-Steuerung fuer PARKWERK (iOS/Android) als eigene Schicht.
##
## Aktiviert sich NUR, wenn ein Touchscreen erkannt wird, das OS mobil
## ist (iOS/Android) oder das Start-Argument --mobile-controls gesetzt
## ist. Auf dem PC bleibt die Schicht komplett inaktiv/unsichtbar und
## die PC-Steuerung (ParkwerkPlayer/ParkwerkMain) wird nicht veraendert.
##
## Funktionsweise: Die Schicht schreibt in dieselben Input-Aktionen wie
## Tastatur/Gamepad (Input.action_press mit Staerke fuer den Joystick,
## InputEventAction fuer Interact/Tablet/Bauen/Drehen/Pause) und setzt
## Bau-Platzierungen ueber einen synthetischen Klick in die
## Bildschirmmitte (Fadenkreuz-Prinzip wie am PC). Der Blick laeuft per
## Wisch-Drag direkt auf den Spieler (gleiche Sensitivitaet/Formel wie
## der Maus-Look in ParkwerkPlayer).

class JoyDraw:
	extends Control
	var knob := Vector2.ZERO  # -1..1
	var base_radius := 108.0

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, base_radius, Color(1, 1, 1, 0.10))
		draw_arc(c, base_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.38), 3.0)
		draw_circle(c + knob * base_radius * 0.55, 46.0, Color(1, 1, 1, 0.30))
		draw_arc(c + knob * base_radius * 0.55, 46.0, 0.0, TAU, 40, Color(1, 1, 1, 0.45), 2.0)


var active: bool = false

var _main: Node = null
var _player: Node3D = null

var _look_area: Control
var _crosshair: Label
var _joystick: JoyDraw
var _interact_btn: Button
var _jump_btn: Button
var _sprint_btn: Button
var _place_btn: Button
var _rotate_btn: Button
var _build_btn: Button
var _tablet_btn: Button
var _pause_btn: Button

var _joy_touch: int = -1
var _joy_mouse: bool = false
var _joy_vector := Vector2.ZERO
var _joy_applied: bool = false
var _swallow_taps: bool = false


func _ready() -> void:
	var forced := OS.get_cmdline_user_args().has("--mobile-controls")
	var is_mobile_os := OS.get_name() == "iOS" or OS.get_name() == "Android"
	if not forced and not is_mobile_os and not DisplayServer.is_touchscreen_available():
		visible = false
		set_process(false)
		set_physics_process(false)
		return
	active = true
	_build_ui()
	_update_visibility()


func _build_ui() -> void:
	# Blick-Flaeche (unterste Ebene dieser Schicht): Drag = Umschauen.
	_look_area = Control.new()
	_look_area.name = "LookArea"
	_look_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_look_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look_area.gui_input.connect(_on_look_gui_input)
	add_child(_look_area)

	_crosshair = Label.new()
	_crosshair.name = "Crosshair"
	_crosshair.text = "+"
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.add_theme_font_size_override("font_size", 30)
	_crosshair.modulate = Color(1, 1, 1, 0.55)
	add_child(_crosshair)

	# Virtueller Joystick unten links.
	_joystick = JoyDraw.new()
	_joystick.name = "Joystick"
	_place(_joystick, 0, 1, 0, 1, 56, -316, 316, -56)
	_joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	_joystick.gui_input.connect(_on_joy_gui_input)
	add_child(_joystick)

	_interact_btn = _make_button("E", 46)
	_place(_interact_btn, 1, 1, 1, 1, -216, -236, -56, -76)
	_interact_btn.pressed.connect(func() -> void: _tap_action("interact"))
	add_child(_interact_btn)

	_jump_btn = _make_button("Sprung", 22)
	_place(_jump_btn, 1, 1, 1, 1, -356, -206, -236, -86)
	_jump_btn.button_down.connect(func() -> void: Input.action_press("jump"))
	_jump_btn.button_up.connect(func() -> void: Input.action_release("jump"))
	add_child(_jump_btn)

	_sprint_btn = _make_button("Sprint", 22)
	_sprint_btn.toggle_mode = true
	_place(_sprint_btn, 1, 1, 1, 1, -356, -336, -236, -226)
	_sprint_btn.toggled.connect(func(on: bool) -> void:
		if on:
			Input.action_press("sprint", 1.0)
		else:
			Input.action_release("sprint"))
	add_child(_sprint_btn)

	_place_btn = _make_button("Platzieren", 30)
	_place(_place_btn, 1, 1, 1, 1, -376, -236, -56, -76)
	_place_btn.pressed.connect(_tap_center_click)
	add_child(_place_btn)

	_rotate_btn = _make_button("Drehen", 22)
	_place(_rotate_btn, 1, 1, 1, 1, -376, -366, -236, -256)
	_rotate_btn.pressed.connect(func() -> void: _tap_action("rotate_build"))
	add_child(_rotate_btn)

	_tablet_btn = _make_button("Tablet", 24)
	_place(_tablet_btn, 0, 0, 0, 0, 24, 20, 184, 84)
	_tablet_btn.pressed.connect(func() -> void: _tap_action("tablet"))
	add_child(_tablet_btn)

	_build_btn = _make_button("Bauen", 24)
	_place(_build_btn, 0, 0, 0, 0, 200, 20, 360, 84)
	_build_btn.pressed.connect(func() -> void: _tap_action("build_toggle"))
	add_child(_build_btn)

	_pause_btn = _make_button("Pause", 24)
	_place(_pause_btn, 1, 0, 1, 0, -184, 20, -24, 84)
	_pause_btn.pressed.connect(func() -> void: _tap_action("ui_cancel"))
	add_child(_pause_btn)


func _make_button(text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.modulate = Color(1, 1, 1, 0.92)
	return b


func _place(ctrl: Control, al: float, at: float, ar: float, ab: float,
		ol: float, ot: float, orr: float, ob: float) -> void:
	ctrl.anchor_left = al
	ctrl.anchor_top = at
	ctrl.anchor_right = ar
	ctrl.anchor_bottom = ab
	ctrl.offset_left = ol
	ctrl.offset_top = ot
	ctrl.offset_right = orr
	ctrl.offset_bottom = ob


# --- Kontext / Sichtbarkeit -------------------------------------------------

func _resolve_refs() -> void:
	if _main == null:
		_main = get_tree().get_first_node_in_group("parkwerk_main")
	if _main != null and _player == null:
		var p = _main.get("player")
		if p is Node3D:
			_player = p


func _state() -> String:
	return String(_main.get("state")) if _main != null else ""


func _overlay() -> String:
	return String(_main.get("overlay")) if _main != null else ""


func _build_phase() -> String:
	return String(_main.get("build_phase")) if _main != null else ""


func _is_roam() -> bool:
	if _main == null:
		return false
	var st := _state()
	if _overlay() != "":
		return false
	if st == "play":
		return true
	if st == "build" and (_build_phase() == "place" or _build_phase() == "demolish"):
		return true
	return false


func _process(_delta: float) -> void:
	if not active:
		return
	_resolve_refs()
	_update_visibility()


func _update_visibility() -> void:
	if _look_area == null:
		return
	var st := _state()
	var ov := _overlay()
	var roam := _is_roam()
	_swallow_taps = st == "build" and (_build_phase() == "place" or _build_phase() == "demolish")
	_look_area.visible = roam
	_look_area.mouse_filter = Control.MOUSE_FILTER_STOP if roam else Control.MOUSE_FILTER_IGNORE
	_crosshair.visible = roam
	_joystick.visible = roam
	_interact_btn.visible = st == "play" and ov == ""
	_jump_btn.visible = roam
	_sprint_btn.visible = roam
	_place_btn.visible = _swallow_taps
	_place_btn.text = "Abreissen" if _build_phase() == "demolish" else "Platzieren"
	_rotate_btn.visible = st == "build" and _build_phase() == "place"
	var top_visible := (st == "play" or st == "build") and ov == ""
	_tablet_btn.visible = top_visible
	_build_btn.visible = top_visible
	_build_btn.text = "Schliessen" if st == "build" else "Bauen"
	_pause_btn.visible = top_visible
	if not roam and _joy_applied:
		_apply_joy(Vector2.ZERO)


# --- Blick (Wisch-Drag) -------------------------------------------------------

func _on_look_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_apply_look(event.relative)
		_look_area.accept_event()
	elif event is InputEventMouseMotion:
		# Emulierte Mausbewegung eines Touch-Drags schlucken, damit der
		# Spieler nicht doppelt (Emulation + ScreenDrag) rotiert.
		_look_area.accept_event()
	elif event is InputEventMouseButton and _swallow_taps:
		# Im Bau-Modus zaehlen nur Klicks ueber den Platzieren-Button
		# (synthetisch, exakt in der Bildschirmmitte) - alles andere wird
		# geschluckt, damit ein Wisch-Anfang nichts versehentlich baut.
		var center := get_viewport().get_visible_rect().size * 0.5
		if event.position.distance_to(center) > 2.0:
			_look_area.accept_event()


func _apply_look(relative: Vector2) -> void:
	if _player == null:
		return
	if bool(_player.get("controls_locked")):
		return
	var sens := float(_player.get("mouse_sensitivity"))
	_player.rotate_y(-relative.x * sens)
	var head := _player.get_node_or_null("Head") as Node3D
	if head != null:
		head.rotate_x(-relative.y * sens)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))


# --- Joystick -------------------------------------------------------------------

func _on_joy_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _joy_touch == -1:
			_joy_touch = event.index
			_update_joy(event.position)
			_joystick.accept_event()
		elif not event.pressed and event.index == _joy_touch:
			_joy_touch = -1
			_set_joy(Vector2.ZERO)
			_joystick.accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _joy_touch:
			_update_joy(event.position)
			_joystick.accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_joy_mouse = true
			_update_joy(event.position)
			_joystick.accept_event()
		else:
			_joy_mouse = false
			_set_joy(Vector2.ZERO)
			_joystick.accept_event()
	elif event is InputEventMouseMotion and _joy_mouse:
		_update_joy(event.position)
		_joystick.accept_event()


func _update_joy(local_pos: Vector2) -> void:
	var c := _joystick.size * 0.5
	var v := (local_pos - c) / maxf(c.x - 6.0, 1.0)
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < 0.14:
		v = Vector2.ZERO
	_set_joy(v)


func _set_joy(v: Vector2) -> void:
	_joy_vector = v
	if _joystick != null:
		_joystick.knob = v
		_joystick.queue_redraw()


func _physics_process(_delta: float) -> void:
	if not active:
		return
	var want := _joy_vector if _is_roam() else Vector2.ZERO
	if want == Vector2.ZERO and not _joy_applied:
		return
	_apply_joy(want)


func _apply_joy(v: Vector2) -> void:
	_set_strength("move_right", maxf(v.x, 0.0))
	_set_strength("move_left", maxf(-v.x, 0.0))
	_set_strength("move_back", maxf(v.y, 0.0))
	_set_strength("move_forward", maxf(-v.y, 0.0))
	_joy_applied = v != Vector2.ZERO


func _set_strength(action: String, s: float) -> void:
	if s > 0.001:
		Input.action_press(action, s)
	else:
		Input.action_release(action)


# --- Aktionen ---------------------------------------------------------------------

func _tap_action(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


## Synthetischer Linksklick exakt in der Bildschirmmitte: ParkwerkMain
## platziert/reisst im Bau-Modus per Kamera-Raycast (Fadenkreuz) ab.
func _tap_center_click() -> void:
	var center := get_viewport().get_visible_rect().size * 0.5
	for is_pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = is_pressed
		ev.position = center
		ev.global_position = center
		Input.parse_input_event(ev)


# --- Test-Hooks (nur fuer den automatisierten Mobile-Test) -------------------------

func debug_set_joystick(v: Vector2) -> void:
	_set_joy(v)
	_apply_joy(v if _is_roam() else Vector2.ZERO)


func debug_apply_look(relative: Vector2) -> void:
	_resolve_refs()
	_apply_look(relative)


func debug_tap_interact() -> void:
	_tap_action("interact")
