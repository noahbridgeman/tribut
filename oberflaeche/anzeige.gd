class_name Anzeige
extends Control
## Anzeige im Spiel: Stand, Leben, Munition, Fadenkreuz, Treffermarken und Einblendungen.

const HELL := Color("fbf6ea")
const DUNKEL := Color(0.09, 0.07, 0.05, 0.62)
const ROT := Color("d8412f")

var spieler: Spieler
var duell: Duell
var fernrohr := false
var streuung := 0.0
var sichtfeld := 72.0
var stand := "0 : 0"
var bis := ""
var uhr := ""
var bilder := ""
var selbst_geortet := false
var ortung := Vector2.INF  # wo der geortete Gegner im Bild ist
var nebel := 0.0  # 1 = mitten im Rauch
## Siegerehrung: [Name, [[Beschriftung, Wert], …]], sonst leer
var ehrung := []
var tasten := {"haken": "E", "rauch": "F", "granate": "G"}
var kino := ""  # Titel der Killcam, sonst leer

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
	if ehrung:
		_ehre()
		return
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
	if nebel > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.77, 0.79, 0.8, nebel * 0.97))
	if fernrohr:
		_rohr(m)
	if kino:
		for y: float in [0.0, size.y - 54.0]:
			draw_rect(Rect2(0, y, size.x, 54), Color(0.05, 0.04, 0.03, 0.82))
		_schreibe(Vector2(m.x, 37), kino, 26)
		_marken(m)
		return
	_schreibe(Vector2(m.x, 46), stand, 34)
	_schreibe(Vector2(m.x, 68), bis, 15, Color(HELL, 0.8))
	_schreibe(Vector2(m.x, 90), uhr, 15, Color(HELL, 0.7))
	if bilder:
		_schreibe(Vector2(size.x - 16, 26), bilder, 13, Color(HELL, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)

	# Leben
	var u := Vector2(34, size.y - 40)
	var teil := clampf(spieler.leben / Werte.LEBEN, 0.0, 1.0)
	var grenze := spieler.max_leben / Werte.LEBEN
	draw_rect(Rect2(u - Vector2(2, 2), Vector2(224, 14)), DUNKEL)
	draw_rect(Rect2(u, Vector2(220 * teil, 10)), HELL.lerp(ROT, clampf(1.4 - teil / grenze * 2.0, 0.0, 1.0)))
	if grenze < 1.0:  # verlorenes Maximum schraffiert
		draw_rect(Rect2(u + Vector2(220 * grenze, 0), Vector2(220 * (1.0 - grenze), 10)), Color(ROT, 0.28))
		for i in range(ceili(grenze * 27.5), 28):
			var x := i * 8.0
			draw_line(u + Vector2(x, 10), u + Vector2(minf(x + 6, 220), 0), Color(ROT, 0.8), 1.5)
	_schreibe(u + Vector2(0, -12), "%d / %d" % [ceili(spieler.leben), int(spieler.max_leben)], 22, HELL, HORIZONTAL_ALIGNMENT_LEFT)
	# Waffe
	var w := spieler.waffe
	var r := Vector2(size.x - 34, size.y - 30)
	var mun := "…" if spieler.laden > 0.0 else str(spieler.munition)
	var knapp: bool = spieler.laden <= 0.0 and spieler.munition <= int(w["magazin"]) / 5
	var zeile := "%s / %d" % [mun, w["magazin"]]
	if w["nahkampf"]:
		zeile = "–"
		knapp = false
	elif int(w["vorrat"]) > 0:
		zeile = "%s + %d" % [mun, spieler.vorrat]
	_schreibe(r, zeile, 28, ROT if knapp else HELL, HORIZONTAL_ALIGNMENT_RIGHT)
	_schreibe(r - Vector2(0, 34), w["name"], 18, Color(HELL, 0.85), HORIZONTAL_ALIGNMENT_RIGHT)
	var x := size.x - 210.0
	if spieler.kann_haken() > 0:
		var bereit := spieler.haken_t <= 0.0 and not (spieler.kann_haken() == 1 and spieler.haken_weg)
		_zeichen(Vector2(x, size.y - 46), tasten["haken"], bereit, 0, spieler.haken_t / Werte.HAKEN_LADEN if spieler.kann_haken() == 2 else 0.0)
		x -= 62.0
	_zeichen(Vector2(x, size.y - 46), tasten["rauch"], spieler.rauch > 0, 3, 0.0)
	x -= 62.0
	if w["nahkampf"]:
		_zeichen(Vector2(x, size.y - 46), tasten["granate"], spieler.messer > 0, 1, 0.0)
	else:
		_zeichen(Vector2(x, size.y - 46), tasten["granate"], spieler.granaten > 0, 2, 0.0)
	if duell and duell.regeln.modus != Regeln.ARENA:
		_stufen(Vector2(m.x - 78, 24), duell.spieler[spieler.nr], -1.0)
		_stufen(Vector2(m.x + 78, 24), duell.spieler[1 - spieler.nr], 1.0)
	if duell:
		var liegt := func(art: int) -> bool:
			return duell.geschosse.any(func(g: Geschoss) -> bool: return g.nr == spieler.nr and g.art == art and g.steckt)
		var hinweis := "Geortet" if selbst_geortet else ""
		if spieler.lebt and w["nahkampf"] and spieler.messer == 0 and liegt.call(Werte.MESSER):
			hinweis = "Messer aufheben"
		elif spieler.lebt and int(w["vorrat"]) > 0 and spieler.vorrat == 0 and spieler.munition == 0 and spieler.laden <= 0.0 and liegt.call(Werte.BOLZEN):
			hinweis = "Bolzen aufheben"
		_schreibe(Vector2(m.x, size.y - 96), hinweis, 18, Color(HELL, 0.85))

	if ortung.is_finite() and spieler.lebt:  # Raute über dem georteten Gegner, auch durch Wände
		var puls := 9.0 + 2.0 * sin(Time.get_ticks_msec() / 160.0)
		var form := PackedVector2Array([ortung + Vector2(0, -puls), ortung + Vector2(puls, 0), ortung + Vector2(0, puls), ortung + Vector2(-puls, 0), ortung + Vector2(0, -puls)])
		draw_polyline(form, Color(0, 0, 0, 0.5), 5.0, true)
		draw_polyline(form, ROT, 2.5, true)

	# Fadenkreuz: Die Striche zeigen die echte Streuung
	if spieler.lebt:
		var weg := tan(streuung) / tan(deg_to_rad(sichtfeld) / 2.0) * m.y
		var a := (1.0 - spieler.anlegen) * (0.35 if spieler.sprintet else 0.95)
		if w["nahkampf"]:
			draw_circle(m, 3.6, Color(0, 0, 0, 0.45))
			draw_circle(m, 2.2, Color.WHITE)
		elif a > 0.02:
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var p := m + d * (4.0 + weg)
				draw_line(p, p + d * 8.0, Color(0, 0, 0, 0.45 * a), 4.0)
				draw_line(p, p + d * 8.0, Color(1, 1, 1, a), 2.0)
			draw_circle(m, 1.5, Color(1, 1, 1, a))
	_marken(m)
	for p: Array in _pfeile:
		var v: Vector3 = p[0]
		var ri := atan2(v.x, -v.z) + spieler.yaw - PI / 2.0
		draw_arc(m, 120.0, ri - 0.3, ri + 0.3, 16, Color(ROT, minf(1.0, p[1] * 1.6)), 7.0, true)
	if _text_t > 0.0:
		var a := minf(1.0, _text_t * 4.0)
		_schreibe(m + Vector2(0, -118), _gross, 58, Color(HELL, a))
		_schreibe(m + Vector2(0, -84), _klein, 20, Color(HELL, a * 0.9))


## Nur links über einem dunklen Verlauf, damit der Sieger frei steht
func _ehre() -> void:
	var b := size.x * 0.46
	var d := Color(0.06, 0.04, 0.03, 0.78)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(b, 0), Vector2(b, size.y), Vector2(0, size.y)]), PackedColorArray([d, Color(d, 0), Color(d, 0), d]))
	var y := size.y * 0.42
	_schreibe(Vector2(64, y), ehrung[0], 60, HELL, HORIZONTAL_ALIGNMENT_LEFT)
	for z: Array in ehrung[1]:
		y += 36.0
		_schreibe(Vector2(66, y), z[0], 19, Color(HELL, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
		_schreibe(Vector2(236, y), z[1], 19, HELL, HORIZONTAL_ALIGNMENT_LEFT)


## Treffer- und Killmarke
func _marken(m: Vector2) -> void:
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


## Drei Reihen mit je fünf Punkten: gefüllt = noch übrig. seite -1 = links vom Stand, 1 = rechts
func _stufen(p: Vector2, s: Spieler, seite: float) -> void:
	for r in 3:
		var y := p.y + r * 19.0
		var a := 0.95
		if duell.phase == Duell.ENTHUELLT and duell.opfer == s.nr and duell.reihe == r:
			a = 0.35 + 0.65 * absf(sin(Time.get_ticks_msec() / 90.0))
		for i in Werte.TIEFSTE:
			var q := Vector2(p.x + seite * i * 13.0, y)
			draw_circle(q, 5.2, DUNKEL)
			if i < Werte.TIEFSTE - s.stufen[r]:
				draw_circle(q, 3.8, Color(HELL, a))
		_schreibe(Vector2(p.x + seite * 74.0, y + 5), Werte.REIHEN[r], 13, Color(HELL, 0.75), HORIZONTAL_ALIGNMENT_LEFT if seite > 0.0 else HORIZONTAL_ALIGNMENT_RIGHT)


## Zeichen für Haken (0), Messer (1), Granate (2) oder Rauch (3) mit Taste, grau wenn verbraucht. rest: Abklingzeit von 1 bis 0
func _zeichen(p: Vector2, taste: String, bereit: bool, was: int, rest: float) -> void:
	var f := HELL if bereit else Color(HELL, 0.32)
	draw_circle(p, 21.0, DUNKEL)
	if rest > 0.0:
		draw_arc(p, 19.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - clampf(rest, 0.0, 1.0)), 32, Color(HELL, 0.8), 3.0, true)
	if was >= 2:
		draw_line(p + Vector2(-9, 11), p + Vector2(1, 0), f, 3.5, true)
		draw_line(p + Vector2(0, 1), p + Vector2(9, -9), f, 10.0, true)
		if was == 3:  # Band und Schwaden
			draw_line(p + Vector2(2, -7), p + Vector2(8, -1), DUNKEL, 2.5, true)
			draw_arc(p + Vector2(-7, -8), 4.0, 0.4, 5.4, 12, f, 2.0, true)
	elif was == 1:
		draw_colored_polygon(PackedVector2Array([p + Vector2(12, -13), p + Vector2(1, 5), p + Vector2(-4, 1)]), f)
		draw_line(p + Vector2(-7, -2), p + Vector2(4, 8), f, 3.0, true)
		draw_line(p + Vector2(-2, 3), p + Vector2(-10, 12), f, 5.0, true)
	else:
		draw_line(p + Vector2(0, -13), p + Vector2(0, 10), f, 3.0, true)
		draw_arc(p + Vector2(0, 2), 9.0, 0.1, PI - 0.1, 16, f, 3.0, true)
		draw_circle(p + Vector2(0, -13), 3.0, f)
	_schreibe(p + Vector2(19, 22), taste, 14, f)


## Blick durch das Zielfernrohr: schwarz mit rundem Ausschnitt und Fadenkreuz
func _rohr(m: Vector2) -> void:
	var r := size.y * 0.44
	var dick := size.x
	draw_arc(m, r + dick / 2.0, 0, TAU, 96, Color(0.02, 0.02, 0.02), dick)
	draw_arc(m, r, 0, TAU, 96, Color(0, 0, 0, 0.6), 7.0, true)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(m + d * 5.0, m + d * r, Color(0, 0, 0, 0.9), 1.4)
		draw_line(m + d * r * 0.42, m + d * r, Color(0, 0, 0, 0.95), 5.0)
	draw_circle(m, 1.6, ROT)
