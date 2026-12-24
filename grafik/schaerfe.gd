class_name Schaerfe
extends Node
## Hält die Bildrate, indem bei Bedarf die Auflösung der 3D-Welt sinkt. Menüs und Anzeige bleiben immer scharf.
## Ziel ist die Bildrate des Bildschirms. Reicht die Grafikkraft dafür nicht, sind es feste 60.

const STUFEN: Array[float] = [1.0, 0.85, 0.75, 0.67, 0.59, 0.5]
const KLEINSTE_FUER_120 := 4  # darunter lieber 60 Bilder mit besserem Bild
const FENSTER := 0.4  # so lange wird gemessen, bevor etwas geschieht

var stufe := 0
var ziel := 60.0
var im_kampf := false  # im Kampf wird nur gesenkt, nie erhöht
var fest := false  # für Messungen
var gpu := 0.0  # Rechenzeit der Grafik je Bild in ms, gemittelt
var _bild: Viewport
var _t := 0.0
var _bilder := 0
var _gpu_summe := 0.0
var _ruhig := 0.0
var _hz := 60.0
var _gebremst := 0
var _warte := 1.0


func _ready() -> void:
	_bild = get_viewport()
	RenderingServer.viewport_set_measure_render_time(_bild.get_viewport_rid(), true)
	_bild.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if RenderingServer.get_current_rendering_driver_name() == "metal" else Viewport.SCALING_3D_MODE_FSR
	neu()


## Nach Kartenwechsel, neuer Fenstergröße oder anderem Bildschirm neu ansetzen. Die Stufe bleibt.
func neu() -> void:
	if not is_inside_tree():  # ohne Bild
		return
	_hz = DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	_hz = clampf(_hz if _hz > 0.0 else 60.0, 60.0, 120.0)
	ziel = _hz
	_gebremst = 0
	_leere(1.0)


func _leere(pause: float) -> void:
	_warte = pause
	_t = 0.0
	_bilder = 0
	_gpu_summe = 0.0


func setze(s: int) -> void:
	s = clampi(s, 0, STUFEN.size() - 1)
	if s != stufe:
		stufe = s
		_bild.scaling_3d_scale = STUFEN[s]
	_ruhig = 0.0
	_leere(0.3)


func _process(dt: float) -> void:
	if fest or dt > 0.25:  # Laden zählt nicht
		_leere(0.3)
		return
	if _warte > 0.0:
		_warte -= dt
		return
	_t += dt
	_bilder += 1
	_gpu_summe += RenderingServer.viewport_get_measured_render_time_gpu(_bild.get_viewport_rid())
	if _t < FENSTER:
		return
	gpu = _gpu_summe / _bilder
	bewerte(1000.0 * _t / _bilder, gpu)
	_t = 0.0
	_bilder = 0
	_gpu_summe = 0.0


## je = Zeit je Bild, g = davon Grafik, beides in ms
func bewerte(je: float, g: float) -> void:
	var platz := 1000.0 / ziel
	if je > platz * 1.12:
		_ruhig = 0.0
		if g > platz * 0.75:
			if ziel > 60.0 and stufe >= KLEINSTE_FUER_120:
				ziel = 60.0
				setze(0 if not im_kampf else stufe)
			else:
				setze(stufe + 1)
		elif ziel > 60.0:  # Der Bildschirm selbst zeigt weniger, etwa im Stromsparmodus
			_gebremst += 1
			if _gebremst >= 3:
				ziel = 60.0
		return
	_gebremst = 0
	if stufe > 0 and not im_kampf:
		var mehr := pow(STUFEN[stufe - 1] / STUFEN[stufe], 2.0)
		_ruhig = _ruhig + FENSTER if g * mehr < platz * 0.7 else 0.0
		if _ruhig > 2.0:
			setze(stufe - 1)
