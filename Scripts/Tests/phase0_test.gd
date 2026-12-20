extends Node
## Phase-0-Test-Harness. Bleibt im normalen Spielbetrieb inaktiv.
##
## Aktivierung ueber User-Args (nach "--"):
##   --phase0-test                 Headless-Messlauf mit Statistik + Auto-Quit
##   --phase0-frames=N             Laeenge des Messlaufs (Default 900)
##   --phase0-screenshot           Screenshot-Modus (Lauf mit Display/Xvfb):
##                                 speichert nach 150 Frames ein echtes
##                                 Viewport-Bild und beendet sich.
##   --phase0-shot-path=<pfad>     Zielpfad des Screenshots (absolut)
##
## Ehrlichkeits-Hinweis: Im Headless-Betrieb rendert Godot mit dem
## Dummy-Treiber. Die gemessenen Frame-Zeiten sind dort CPU-Simulations-
## zeiten (Physik + Skripte), KEINE GPU-FPS. Sie werden im Bericht
## ausdruecklich so benannt.

var _test_mode: bool = false
var _screenshot_mode: bool = false
var _max_frames: int = 900
var _shot_path: String = ""
var _shot_frame: int = 150

var _frames: int = 0
var _time_sum: float = 0.0
var _time_max: float = 0.0
var _shot_done: bool = false
var _guest_system: ParkwerkGuestSystem
var _start_ticks: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a in args:
		if a == "--phase0-test":
			_test_mode = true
		elif a == "--phase0-screenshot":
			_screenshot_mode = true
		elif a.begins_with("--phase0-frames="):
			_max_frames = int(a.trim_prefix("--phase0-frames="))
		elif a.begins_with("--phase0-shot-path="):
			_shot_path = a.trim_prefix("--phase0-shot-path=")
	if not _test_mode and not _screenshot_mode:
		set_process(false)
		return
	_guest_system = get_node("../GuestSystem") as ParkwerkGuestSystem
	_start_ticks = Time.get_ticks_msec()
	if _test_mode:
		# Messlauf: Spielzeit beschleunigen und Spawn-Intervall verkuerzen,
		# damit in begrenzter Framezahl ein voller Parkbetrieb (50 Gaeste,
		# Warteschlange, Fahrten) beobachtet werden kann. Die reale CPU-
		# Framezeit wird getrennt per Wanduhr gemessen (siehe _print_stats).
		Engine.time_scale = 3.0
		if _guest_system != null:
			_guest_system.spawn_interval = 0.05
	if _screenshot_mode and _guest_system != null:
		# Fuer den Beleg-Screenshot den Park schnell befuellen.
		_guest_system.spawn_interval = 0.08
	print("[PHASE0] Harness aktiv. test=%s screenshot=%s max_frames=%d" % [_test_mode, _screenshot_mode, _max_frames])


func _process(delta: float) -> void:
	_frames += 1
	_time_sum += delta
	_time_max = maxf(_time_max, delta)
	if _screenshot_mode and not _shot_done and _frames >= _shot_frame:
		_shot_done = true
		_take_screenshot()
	if _frames % 300 == 0:
		_print_stats("Zwischenstand")
	# Im Screenshot-Modus kurz nach der Aufnahme beenden (Software-Rendering
	# unter Xvfb ist langsam; kein Grund, bis max_frames weiterzulaufen).
	if _screenshot_mode and _shot_done and _frames >= _shot_frame + 10:
		get_tree().quit()
		return
	if _frames >= _max_frames:
		_print_stats("ENDSTAND")
		get_tree().quit()


func _print_stats(tag: String) -> void:
	# Reale CPU-Framezeit per Wanduhr (Time-Ticks) - unabhaengig von
	# Engine.time_scale. _time_sum ist dagegen die simulierte Spielzeit.
	var real_elapsed: float = float(Time.get_ticks_msec() - _start_ticks) / 1000.0
	var real_avg_ms: float = 0.0
	var real_fps: float = 0.0
	if _frames > 0 and real_elapsed > 0.0:
		real_avg_ms = real_elapsed / float(_frames) * 1000.0
		real_fps = float(_frames) / real_elapsed
	var stats: Dictionary = _guest_system.get_stats() if _guest_system != null else {}
	print("[PHASE0] %s Frame=%d cpu_frame_avg=%.2f ms (Wanduhr, headless ohne GPU) cpu_fps=%.1f spielzeit=%.1f s Gaeste=%s" % [
		tag, _frames, real_avg_ms, real_fps, _time_sum, str(stats)
	])


func _take_screenshot() -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("[PHASE0] SCREENSHOT FEHLGESCHLAGEN: Viewport-Bild leer.")
		return
	var path: String = _shot_path
	if path.is_empty():
		var base: String = ProjectSettings.globalize_path("res://")
		path = base.path_join("../build/evidence/phase00_testpark-pc_2026-12-20.png").simplify_path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = img.save_png(path)
	print("[PHASE0] Screenshot gespeichert: %s (%dx%d, Fehlercode %d)" % [path, img.get_width(), img.get_height(), err])
