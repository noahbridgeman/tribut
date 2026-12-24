class_name Schaerfe
extends Node
## Automatisch: Hält die Bildrate, indem bei Bedarf die Auflösung der 3D-Welt sinkt. Menüs und Anzeige bleiben scharf.
## Fester Wert: Das ganze Bild samt Schrift und Menüs wird in dieser Größe gerechnet und dann auf das Fenster gestreckt.
## Ziel ist die Bildrate des Bildschirms. Reicht die Grafikkraft dafür nicht, sind es feste 60.

const STUFEN: Array[float] = [1.0, 0.85, 0.75, 0.67, 0.59, 0.5]
## Auswahl in den Einstellungen: Zeilen des ganzen Bildes. 0 = so viele, wie das Fenster hat, -1 = automatisch
const WAHL := {-1: "Automatisch", 0: "Voll", 1440: "WQHD", 1080: "Full HD", 720: "HD"}
const LAYOUT := Vector2i(1280, 720)  # dafür sind Menüs und Anzeige gezeichnet
const FENSTER := 0.4  # so lange wird gemessen, bevor etwas geschieht

var stufe := 0
var ziel := 60.0
var im_kampf := false  # im Kampf wird nur gesenkt, nie erhöht
var fest := false  # Auflösung von Hand gewählt oder für Messungen
var _zeilen := -1
var _hoechstens_60 := false
var gpu := 0.0  # Rechenzeit der Grafik je Bild in ms, gemittelt
var _bild: Viewport
var _t := 0.0
var _bilder := 0
var _gpu_summe := 0.0
var _ruhig := 0.0
var _hz := 60.0
var _gebremst := 0
var _schlecht := 0
var _warte := 1.0


func _ready() -> void:
	_bild = get_viewport()
	RenderingServer.viewport_set_measure_render_time(_bild.get_viewport_rid(), true)
	_bild.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if RenderingServer.get_current_rendering_driver_name() == "metal" else Viewport.SCALING_3D_MODE_FSR
	neu()


## Übernimmt die Einstellungen. Ein fester Wert schaltet die Automatik ab.
func stelle(zeilen: int, hoechstens_60: bool) -> void:
	if zeilen == _zeilen and hoechstens_60 == _hoechstens_60:
		return
	_zeilen = zeilen
	_hoechstens_60 = hoechstens_60
	fest = zeilen >= 0
	stufe = 0
	if _bild:
		_bild.scaling_3d_scale = 1.0
	neu()


## So groß wird gerade gerechnet: bei festem Wert das ganze Bild, sonst die 3D-Welt
func groesse() -> Vector2i:
	if _bild == null:
		return Vector2i.ZERO
	var w := get_window()
	if w.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT:
		return w.content_scale_size
	return Vector2i(Vector2(w.size) * _bild.scaling_3d_scale)


func _ganzes_bild() -> void:
	var w := get_window()
	var art := Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var rand := Window.CONTENT_SCALE_ASPECT_EXPAND
	var gross := LAYOUT
	if _zeilen > 0 and _zeilen < w.size.y:
		art = Window.CONTENT_SCALE_MODE_VIEWPORT
		rand = Window.CONTENT_SCALE_ASPECT_IGNORE
		gross = Vector2i(roundi(float(w.size.x) * _zeilen / w.size.y), _zeilen)
	if w.content_scale_mode != art:
		w.content_scale_mode = art
	if w.content_scale_aspect != rand:
		w.content_scale_aspect = rand
	if w.content_scale_size != gross:
		w.content_scale_size = gross


## Nach Kartenwechsel, neuer Fenstergröße oder anderem Bildschirm neu ansetzen. Die Stufe bleibt.
func neu() -> void:
	if not is_inside_tree():  # ohne Bild
		return
	_hz = DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	_hz = clampf(_hz if _hz > 0.0 else 60.0, 60.0, 120.0)
	_ziele(60.0 if _hoechstens_60 else _hz)
	_ganzes_bild()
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
		# Kantenglättung nie mitten im Spiel wechseln: Das übersetzt alle Shader neu und steht kurz still.
	_ruhig = 0.0
	_schlecht = 0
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
	if je > platz * 1.1:
		_ruhig = 0.0
		if g > platz * 0.75:
			_schlecht += 1
			if stufe < STUFEN.size() - 1:
				if _schlecht >= 2 or je > platz * 1.4:
					_senke(g, platz)
			elif ziel > 60.0 and _schlecht >= 4:  # auch klein nicht zu schaffen: lieber ein besseres Bild mit ruhigen 60
				_ziele(60.0)
				if not im_kampf:
					setze(0)
		elif ziel > 60.0:  # Der Bildschirm selbst zeigt weniger, etwa im Stromsparmodus
			_gebremst += 1
			if _gebremst >= 3:
				_ziele(60.0)
		return
	_gebremst = 0
	_schlecht = 0
	if stufe > 0 and not im_kampf:
		_ruhig = _ruhig + FENSTER if _schaetze(g, stufe - 1) < platz * 0.72 else 0.0
		if _ruhig > 2.0:
			setze(stufe - 1)


## Springt gleich auf die Stufe, die reichen dürfte, statt sich in vielen Schritten heranzutasten.
func _senke(g: float, platz: float) -> void:
	var s := stufe + 1
	while s < STUFEN.size() - 1 and _schaetze(g, s) > platz * 0.85:
		s += 1
	setze(s)


## Etwa ein Fünftel der Zeit hängt nicht an der Auflösung
func _schaetze(g: float, s: int) -> float:
	return g * (0.2 + 0.8 * pow(STUFEN[s] / STUFEN[stufe], 2.0))


## Bei 60 auf einem schnelleren Bildschirm fest takten, sonst wechseln sich kurze und lange Bilder ab.
func _ziele(hz: float) -> void:
	ziel = hz
	_schlecht = 0
	Engine.max_fps = 60 if hz < _hz else 0
