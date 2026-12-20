class_name ParkwerkGameUI
extends CanvasLayer
## Komplette Benutzeroberflaeche von PARKWERK (per Code aufgebaut):
## Hauptmenue, HUD, Bau-Menue, Preis-Panel, Tablet-Uebersicht,
## Pausenmenue und Tagesbilanz. Ruft Methoden auf ParkwerkMain.

var main: Node = null

var _hud: PanelContainer
var _lbl_money: Label
var _lbl_time: Label
var _lbl_guests: Label
var _lbl_rating: Label
var _warn: Label
var _build_bar: PanelContainer
var _build_items: HBoxContainer
var _build_hint: Label
var _prompt: Label
var _toast: Label
var _main_menu: CenterContainer
var _btn_continue: Button
var _pause_menu: CenterContainer
var _price_panel: PanelContainer
var _price_name: Label
var _price_value: Label
var _price_info: Label
var _price_open_btn: Button
var _price_placeable: ParkwerkPlaceable = null
var _tablet: PanelContainer
var _tablet_rows: VBoxContainer
var _tablet_stats: Label
var _fee_value: Label
var _staff_value: Label
var _report: PanelContainer
var _report_text: Label
var _toast_timer: float = 0.0

const ACCENT := Color(0.25, 0.85, 0.7)
const PANEL_BG := Color(0.05, 0.07, 0.11, 0.88)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_build_bar()
	_build_main_menu()
	_build_pause_menu()
	_build_price_panel()
	_build_tablet()
	_build_report()
	_prompt = _make_label("", 20)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-300, -120)
	_prompt.size = Vector2(600, 30)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_prompt)
	_toast = _make_label("", 22)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-350, 64)
	_toast.size = Vector2(700, 34)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	add_child(_toast)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast.text = ""


# --- Bau-Helfer -----------------------------------------------------------------

func _panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL_BG
	s.corner_radius_top_left = 10
	s.corner_radius_top_right = 10
	s.corner_radius_bottom_left = 10
	s.corner_radius_bottom_right = 10
	s.border_color = ACCENT
	s.set_border_width_all(1)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _make_label(text: String, size: int = 18) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l


func _make_button(text: String, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _full_rect_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_theme_stylebox_override("panel", _panel_style())
	return p


# --- HUD ---------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = PanelContainer.new()
	_hud.add_theme_stylebox_override("panel", _panel_style())
	_hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud.offset_left = 10
	_hud.offset_top = 8
	_hud.offset_right = -10
	_hud.offset_bottom = 58
	add_child(_hud)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_hud.add_child(row)
	_lbl_money = _make_label("75.000 T", 22)
	row.add_child(_lbl_money)
	_lbl_time = _make_label("Tag 1 · 08:00", 20)
	row.add_child(_lbl_time)
	_lbl_guests = _make_label("Gaeste: 0", 20)
	row.add_child(_lbl_guests)
	_lbl_rating = _make_label("Bewertung: -", 20)
	row.add_child(_lbl_rating)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var btn_build := _make_button("Bauen (B)")
	btn_build.pressed.connect(func() -> void: main.open_build_menu())
	row.add_child(btn_build)
	var btn_tablet := _make_button("Tablet (Tab)")
	btn_tablet.pressed.connect(func() -> void: main.toggle_tablet())
	row.add_child(btn_tablet)
	var speeds: Array = [["II", 0], ["▶", 1], ["▶▶", 2], ["▶▶▶", 3]]
	for s in speeds:
		var b := _make_button(s[0])
		var idx: int = s[1]
		b.pressed.connect(func() -> void: main.set_speed(idx))
		row.add_child(b)
	_warn = _make_label("", 18)
	_warn.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	_warn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_warn.position = Vector2(-300, 66)
	_warn.size = Vector2(600, 26)
	_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_warn)
	_hud.visible = false


func set_hud(money: int, day: int, minutes: float, guest_count: int, rating: float, rating_known: bool) -> void:
	_lbl_money.text = "%s T" % _fmt(money)
	_lbl_money.add_theme_color_override("font_color", Color(1, 0.4, 0.35) if money < 0 else Color(1, 1, 1))
	_lbl_time.text = "Tag %d · %02d:%02d" % [day, int(minutes) / 60, int(minutes) % 60]
	_lbl_guests.text = "Gaeste: %d" % guest_count
	_lbl_rating.text = "Bewertung: %s" % (("%.0f %%" % rating) if rating_known else "–")
	_warn.text = "⚠ Konto im Minus: %s T" % _fmt(money) if money < 0 else ""


func _fmt(v: int) -> String:
	var neg := v < 0
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if neg else "") + s + out


func show_toast(text: String) -> void:
	_toast.text = text
	_toast_timer = 3.2


func set_interact_prompt(text: String) -> void:
	_prompt.text = text


# --- Bau-Menue -------------------------------------------------------------------------

func _build_build_bar() -> void:
	_build_bar = PanelContainer.new()
	_build_bar.add_theme_stylebox_override("panel", _panel_style())
	_build_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_build_bar.offset_left = 10
	_build_bar.offset_right = -10
	_build_bar.offset_top = -118
	_build_bar.offset_bottom = -10
	add_child(_build_bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_build_bar.add_child(v)
	var cats := HBoxContainer.new()
	cats.add_theme_constant_override("separation", 10)
	v.add_child(cats)
	for c in [["Attraktionen", "ride"], ["Shops", "shop"], ["Deko", "deco"]]:
		var b := _make_button(c[0])
		var cat: String = c[1]
		b.pressed.connect(func() -> void: show_build_category(cat))
		cats.add_child(b)
	var btn_demolish := _make_button("Abriss (70 % zurueck)")
	btn_demolish.pressed.connect(func() -> void: main.enter_demolish())
	cats.add_child(btn_demolish)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cats.add_child(spacer)
	var btn_close := _make_button("Schliessen (Esc)")
	btn_close.pressed.connect(func() -> void: main.close_build_menu())
	cats.add_child(btn_close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 52)
	v.add_child(scroll)
	_build_items = HBoxContainer.new()
	_build_items.add_theme_constant_override("separation", 8)
	scroll.add_child(_build_items)
	_build_hint = _make_label("", 16)
	_build_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_build_hint.position = Vector2(-420, -160)
	_build_hint.size = Vector2(840, 26)
	_build_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_build_hint)
	_build_hint.visible = false
	_build_bar.visible = false


func show_build_category(category: String) -> void:
	for c in _build_items.get_children():
		c.queue_free()
	for item in ParkwerkCatalog.get_by_category(category):
		var b := _make_button("%s\n%s T" % [item["name"], _fmt(int(item["cost"]))], 16)
		b.custom_minimum_size = Vector2(170, 50)
		var id: String = item["id"]
		b.pressed.connect(func() -> void: main.select_build_item(id))
		_build_items.add_child(b)


func set_build_bar_visible(v: bool) -> void:
	_build_bar.visible = v
	if v:
		show_build_category("ride")


func set_build_hint(text: String) -> void:
	_build_hint.text = text
	_build_hint.visible = text != ""


# --- Hauptmenue ---------------------------------------------------------------------------

func _build_main_menu() -> void:
	_main_menu = CenterContainer.new()
	_main_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_main_menu)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	_main_menu.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var title := _make_label("PARKWERK", 72)
	title.add_theme_color_override("font_color", ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := _make_label("Dein Freizeitpark. Zu Fuss gebaut, von dir betrieben.", 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var btn_new := _make_button("Neues Spiel", 24)
	btn_new.pressed.connect(func() -> void: main.start_new_game())
	v.add_child(btn_new)
	_btn_continue = _make_button("Fortsetzen", 24)
	_btn_continue.pressed.connect(func() -> void: main.continue_game())
	v.add_child(_btn_continue)
	var btn_quit := _make_button("Beenden", 24)
	btn_quit.pressed.connect(func() -> void: main.quit_game())
	v.add_child(btn_quit)
	var ver := _make_label("Test-Build · in Entwicklung", 14)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ver)


func show_main_menu(can_continue: bool) -> void:
	_main_menu.visible = true
	_btn_continue.disabled = not can_continue
	_hud.visible = false


func hide_main_menu() -> void:
	_main_menu.visible = false
	_hud.visible = true


# --- Pausenmenue ------------------------------------------------------------------------------

func _build_pause_menu() -> void:
	_pause_menu = CenterContainer.new()
	_pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_menu)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	_pause_menu.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	v.add_child(_make_label("Pause", 36))
	var btn_resume := _make_button("Fortsetzen", 22)
	btn_resume.pressed.connect(func() -> void: main.close_pause_menu())
	v.add_child(btn_resume)
	var btn_save := _make_button("Speichern", 22)
	btn_save.pressed.connect(func() -> void: main.save_game(); show_toast("Gespeichert."))
	v.add_child(btn_save)
	var btn_menu := _make_button("Zum Hauptmenue", 22)
	btn_menu.pressed.connect(func() -> void: main.to_main_menu())
	v.add_child(btn_menu)
	var btn_quit := _make_button("Beenden", 22)
	btn_quit.pressed.connect(func() -> void: main.quit_game())
	v.add_child(btn_quit)
	_pause_menu.visible = false


func show_pause(v: bool) -> void:
	_pause_menu.visible = v


# --- Preis-Panel ----------------------------------------------------------------------------------

func _build_price_panel() -> void:
	_price_panel = PanelContainer.new()
	_price_panel.add_theme_stylebox_override("panel", _panel_style())
	_price_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_price_panel.position = Vector2(-330, -130)
	_price_panel.size = Vector2(310, 260)
	add_child(_price_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_price_panel.add_child(v)
	_price_name = _make_label("Objekt", 22)
	v.add_child(_price_name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	row.add_child(_make_label("Preis:", 20))
	var btn_minus := _make_button("−")
	btn_minus.pressed.connect(func() -> void: main.adjust_price(_price_placeable, -1))
	row.add_child(btn_minus)
	_price_value = _make_label("0 T", 22)
	row.add_child(_price_value)
	var btn_plus := _make_button("+")
	btn_plus.pressed.connect(func() -> void: main.adjust_price(_price_placeable, 1))
	row.add_child(btn_plus)
	_price_info = _make_label("", 16)
	v.add_child(_price_info)
	_price_open_btn = _make_button("Schliessen")
	_price_open_btn.pressed.connect(func() -> void: main.toggle_placeable_open(_price_placeable))
	v.add_child(_price_open_btn)
	var btn_demolish := _make_button("Abreissen (70 % zurueck)")
	btn_demolish.pressed.connect(func() -> void: main.demolish_from_panel(_price_placeable))
	v.add_child(btn_demolish)
	var btn_close := _make_button("Fertig (Esc)")
	btn_close.pressed.connect(func() -> void: main.close_price_panel())
	v.add_child(btn_close)
	_price_panel.visible = false


func show_price_panel(p: ParkwerkPlaceable) -> void:
	_price_placeable = p
	_price_panel.visible = true
	refresh_price_panel()


func refresh_price_panel() -> void:
	var p := _price_placeable
	if p == null or not is_instance_valid(p):
		_price_panel.visible = false
		return
	_price_name.text = p.display_name()
	_price_value.text = "%d T" % p.price
	_price_info.text = "Bedient: %d · Einnahmen: %s T" % [p.total_served, _fmt(p.total_earned)]
	_price_open_btn.text = "Attraktion schliessen" if p.is_open else "Attraktion oeffnen"
	_price_open_btn.visible = p.category() == "ride"


func hide_price_panel() -> void:
	_price_panel.visible = false
	_price_placeable = null


# --- Tablet ------------------------------------------------------------------------------------------

func _build_tablet() -> void:
	_tablet = PanelContainer.new()
	_tablet.add_theme_stylebox_override("panel", _panel_style())
	_tablet.set_anchors_preset(Control.PRESET_CENTER)
	_tablet.position = Vector2(-430, -300)
	_tablet.size = Vector2(860, 600)
	add_child(_tablet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_tablet.add_child(v)
	v.add_child(_make_label("Park-Tablet", 28))
	var fee_row := HBoxContainer.new()
	fee_row.add_theme_constant_override("separation", 10)
	v.add_child(fee_row)
	fee_row.add_child(_make_label("Eintrittspreis:", 20))
	var fm := _make_button("−")
	fm.pressed.connect(func() -> void: main.adjust_entry_fee(-1))
	fee_row.add_child(fm)
	_fee_value = _make_label("15 T", 22)
	fee_row.add_child(_fee_value)
	var fp := _make_button("+")
	fp.pressed.connect(func() -> void: main.adjust_entry_fee(1))
	fee_row.add_child(fp)
	# Personal: Kassierer einstellen/entlassen
	var staff_row := HBoxContainer.new()
	staff_row.add_theme_constant_override("separation", 10)
	v.add_child(staff_row)
	_staff_value = _make_label("Kassierer: 0", 19)
	staff_row.add_child(_staff_value)
	var btn_hire := _make_button("Kassierer einstellen")
	btn_hire.pressed.connect(func() -> void: main.hire_cashier())
	staff_row.add_child(btn_hire)
	var btn_fire := _make_button("Entlassen")
	btn_fire.pressed.connect(func() -> void: main.fire_cashier())
	staff_row.add_child(btn_fire)
	_tablet_stats = _make_label("", 17)
	v.add_child(_tablet_stats)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 380)
	v.add_child(scroll)
	_tablet_rows = VBoxContainer.new()
	_tablet_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tablet_rows.add_theme_constant_override("separation", 6)
	scroll.add_child(_tablet_rows)
	var btn_close := _make_button("Schliessen (Tab / Esc)")
	btn_close.pressed.connect(func() -> void: main.toggle_tablet())
	v.add_child(btn_close)
	_tablet.visible = false


func show_tablet(entry_fee: int, stats_text: String, buildings: Array) -> void:
	_fee_value.text = "%d T" % entry_fee
	if main != null and main.has_method("cashier_info"):
		_staff_value.text = main.cashier_info()
	_tablet_stats.text = stats_text
	for c in _tablet_rows.get_children():
		c.queue_free()
	if buildings.is_empty():
		_tablet_rows.add_child(_make_label("Noch nichts gebaut. Oeffne das Bau-Menue (B) und stelle deine erste Attraktion auf.", 17))
	for p in buildings:
		if p.category() == "deco":
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var suffix := "" if p.is_open else " (geschlossen)"
		if p.category() == "shop" and main != null and main.has_method("is_shop_staffed"):
			suffix += " · Kasse: " + ("besetzt" if main.is_shop_staffed(p) else "UNBESETZT")
		var name_l := _make_label("%s%s" % [p.display_name(), suffix], 17)
		name_l.custom_minimum_size = Vector2(300, 0)
		row.add_child(name_l)
		var bm := _make_button("−")
		var placeable_ref: ParkwerkPlaceable = p
		bm.pressed.connect(func() -> void: main.adjust_price(placeable_ref, -1); show_tablet(main.entry_fee, main.get_tablet_stats(), main.buildings))
		row.add_child(bm)
		var val := _make_label("%d T" % p.price, 17)
		val.custom_minimum_size = Vector2(60, 0)
		row.add_child(val)
		var bp := _make_button("+")
		bp.pressed.connect(func() -> void: main.adjust_price(placeable_ref, 1); show_tablet(main.entry_fee, main.get_tablet_stats(), main.buildings))
		row.add_child(bp)
		var info := _make_label("Bedient: %d · %s T" % [p.total_served, _fmt(p.total_earned)], 15)
		row.add_child(info)
		_tablet_rows.add_child(row)
	_tablet.visible = true


func hide_tablet() -> void:
	_tablet.visible = false


# --- Tagesbilanz ----------------------------------------------------------------------------------------

func _build_report() -> void:
	_report = PanelContainer.new()
	_report.add_theme_stylebox_override("panel", _panel_style())
	_report.set_anchors_preset(Control.PRESET_CENTER)
	_report.position = Vector2(-300, -260)
	_report.size = Vector2(600, 520)
	add_child(_report)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_report.add_child(v)
	v.add_child(_make_label("Tagesbilanz", 32))
	_report_text = _make_label("", 19)
	_report_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_report_text)
	var btn := _make_button("Naechster Tag", 24)
	btn.pressed.connect(func() -> void: main.next_day())
	v.add_child(btn)
	_report.visible = false


func show_report(text: String) -> void:
	_report_text.text = text
	_report.visible = true


func hide_report() -> void:
	_report.visible = false
