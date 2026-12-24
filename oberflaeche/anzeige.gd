class_name Anzeige
extends Control
## Anzeige im Spiel: Stand, Leben, Munition, Fadenkreuz, Treffermarken und Einblendungen.

const HELL := Color("fbf6ea")
const DUNKEL := Color(0.09, 0.07, 0.05, 0.62)
const ROT := Color("d8412f")

var spieler: Spieler
var streuung := 0.0
var sichtfeld := 72.0
var stand := "0 : 0"
var bis := ""
var uhr := ""
var bilder := ""

var _marke := 0.0
var _marke_kopf := false
var _kill := 0.0
var _kill_kopf := false
var _wunde := 0.0
var _pfeile := []
var _gross := ""
var _klein := ""
var _text_t := 0.0
var _fett: Font


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fett = schrift(0.9)


static func schrift(dicke: float) -> Font:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = dicke
	return f


func getroffen_marke(kopf: bool) -> void:
	_marke = 1.0
	_marke_kopf = kopf


func kill_marke(kopf: bool) -> void:
	_kill = 1.0
	_kill_kopf = kopf


## woher: Richtung zum Schützen in der Welt
func wunde(staerke: float, woher: Vector3) -> void:
	_wunde = minf(1.0, _wunde + staerke / 45.0)
	_pfeile.append([woher, 1.1])
	if _pfeile.size() > 6:
		_pfeile.pop_front()


func text(gross: String, klein := "", dauer := 1.2) -> void:
	_gross = gross
	_klein = klein
	_text_t = dauer


func leere() -> void:
	_pfeile.clear()
	_wunde = 0.0
	_marke = 0.0
	_kill = 0.0


func _process(dt: float) -> void:
	_marke = maxf(0.0, _marke - dt * 5.0)
	_kill = maxf(0.0, _kill - dt / 0.8)
	_wunde = maxf(0.0, _wunde - dt * 1.3)
	_text_t -= dt
	for p: Array in _pfeile:
		p[1] -= dt
	_pfeile = _pfeile.filter(func(p: Array) -> bool: return p[1] > 0.0)
	queue_redraw()


func _schreibe(p: Vector2, t: String, groesse: int, farbe := HELL, seite := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var b := 600.0
	var x := p.x - (b / 2.0 if seite == HORIZONTAL_ALIGNMENT_CENTER else (b if seite == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	draw_string_outline(_fett, Vector2(x, p.y), t, seite, b, groesse, maxi(3, groesse / 7), Color(0.09, 0.07, 0.05, 0.55 * farbe.a))
	draw_string(_fett, Vector2(x, p.y), t, seite, b, groesse, farbe)


func _draw() -> void:
	if spieler == null:
		return
	var m := size / 2.0
	if _wunde > 0.0:
		var a := _wunde * 0.55
		for q: Array in [[Vector2.ZERO, Vector2(size.x, 0), Vector2(0, 1), size.y * 0.24], [Vector2(0, size.y), Vector2(size.x, size.y), Vector2(0, -1), size.y * 0.24],
				[Vector2.ZERO, Vector2(0, size.y), Vector2(1, 0), size.x * 0.16], [Vector2(size.x, 0), size, Vector2(-1, 0), size.x * 0.16]]:
			var d: Vector2 = q[2] * float(q[3])
			var rand := Color(0.72, 0.06, 0.03, a)
			var weg := Color(0.72, 0.06, 0.03, 0)
			draw_polygon(PackedVector2Array([q[0], q[1], q[1] + d, q[0] + d]), PackedColorArray([rand, rand, weg, weg]))
	_schreibe(Vector2(m.x, 46), stand, 34)
	_schreibe(Vector2(m.x, 68), bis, 15, Color(HELL, 0.8))
	_schreibe(Vector2(m.x, 90), uhr, 15, Color(HELL, 0.7))
	if bilder:
		_schreibe(Vector2(size.x - 16, 26), bilder, 13, Color(HELL, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)

	# Leben
	var u := Vector2(34, size.y - 40)
	var teil := clampf(spieler.leben / Werte.LEBEN, 0.0, 1.0)
	draw_rect(Rect2(u - Vector2(2, 2), Vector2(224, 14)), DUNKEL)
	draw_rect(Rect2(u, Vector2(220 * teil, 10)), HELL.lerp(ROT, clampf(1.4 - teil * 2.0, 0.0, 1.0)))
	_schreibe(u + Vector2(0, -12), "%d / %d" % [ceili(spieler.leben), int(Werte.LEBEN)], 22, HELL, HORIZONTAL_ALIGNMENT_LEFT)
	# Waffe
	var r := Vector2(size.x - 34, size.y - 30)
	var mun := "…" if spieler.laden > 0.0 else str(spieler.munition)
	_schreibe(r, "%s / %d" % [mun, Werte.WOLF["magazin"]], 28, ROT if spieler.munition <= 6 and spieler.laden <= 0.0 else HELL, HORIZONTAL_ALIGNMENT_RIGHT)
	_schreibe(r - Vector2(0, 34), Werte.WOLF["name"], 18, Color(HELL, 0.85), HORIZONTAL_ALIGNMENT_RIGHT)

	# Fadenkreuz: Die Striche zeigen die echte Streuung
	if spieler.lebt:
		var weg := tan(streuung) / tan(deg_to_rad(sichtfeld) / 2.0) * m.y
		var a := (1.0 - spieler.anlegen) * (0.35 if spieler.sprintet else 0.95)
		if a > 0.02:
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var p := m + d * (4.0 + weg)
				draw_line(p, p + d * 8.0, Color(0, 0, 0, 0.45 * a), 4.0)
				draw_line(p, p + d * 8.0, Color(1, 1, 1, a), 2.0)
			draw_circle(m, 1.5, Color(1, 1, 1, a))
	if _marke > 0.0:
		var f := Color("ffd84a") if _marke_kopf else Color.WHITE
		var o := 7.0 + (1.0 - _marke) * 5.0
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(m + d * o, m + d * (o + 7.0), Color(f, _marke), 2.4, true)
	if _kill > 0.0:
		var zeit := 1.0 - _kill
		var g := 30.0 * (1.0 + 1.1 * exp(-zeit * 16.0) * cos(zeit * 26.0))
		var a := minf(1.0, _kill * 3.0)
		for d: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
			draw_line(m - d * g, m + d * g, Color(0.1, 0.05, 0.04, a * 0.8), 13.0, true)
			draw_line(m - d * g, m + d * g, Color(Color("ffd84a") if _kill_kopf else Color.WHITE, a), 8.0, true)
			draw_line(m - d * g * 0.9, m + d * g * 0.9, Color(ROT, a), 2.4, true)
		draw_arc(m, 44.0 + zeit * 40.0, 0, TAU, 48, Color(1, 1, 1, a * 0.4 * _kill), 2.0, true)
	for p: Array in _pfeile:
		var v: Vector3 = p[0]
		var w := atan2(v.x, -v.z) + spieler.yaw - PI / 2.0
		draw_arc(m, 120.0, w - 0.3, w + 0.3, 16, Color(ROT, minf(1.0, p[1] * 1.6)), 7.0, true)
	if _text_t > 0.0:
		var a := minf(1.0, _text_t * 4.0)
		_schreibe(m + Vector2(0, -118), _gross, 58, Color(HELL, a))
		_schreibe(m + Vector2(0, -84), _klein, 20, Color(HELL, a * 0.9))
