class_name Anzeige
extends Control
## Anzeige im Spiel: Stand, Leben, Munition, Fadenkreuz, Treffermarken und Einblendungen.

const HELL := Stil.KNOCHEN
const DUNKEL := Stil.DUNKEL
const ROT := Color("d8412f")

var spieler: Spieler
var duell: Duell
var fernrohr := false
var streuung := 0.0
var sichtfeld := 72.0
var punkte := [0, 0]
var bis := ""
var serie := ""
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


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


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
	draw_string_outline(Stil.fuer(groesse, t), Vector2(x, p.y), t, seite, b, groesse, clampi(groesse / 7, 3, 7), Color(0.08, 0.05, 0.04, 0.6 * farbe.a))
	draw_string(Stil.fuer(groesse, t), Vector2(x, p.y), t, seite, b, groesse, farbe)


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
			draw_rect(Rect2(0, y, size.x, 54), Color(Stil.TINTE, 0.88))
		var titel := Stil.gross(kino)
		var bk := Stil.fett.get_string_size(titel, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 40.0
		draw_rect(Rect2(m.x - bk / 2.0, 36, bk, 38), Stil.WAND)
		draw_rect(Rect2(m.x - bk / 2.0, 36, bk, 38), Stil.TIEF, false, 3.0)
		draw_string(Stil.fett, Vector2(m.x - bk / 2.0, 65), titel, HORIZONTAL_ALIGNMENT_CENTER, bk, 30, HELL)
		_marken(m)
		return
	_tafel_oben(m.x)
	if bilder:
		_schreibe(Vector2(size.x - 16, 26), bilder, 16, Color(HELL, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)

	# Leben
	var u := Vector2(28, size.y - 36)
	var teil := clampf(spieler.leben / Werte.LEBEN, 0.0, 1.0)
	var grenze := spieler.max_leben / Werte.LEBEN
	var knapp_l := clampf(1.4 - teil / grenze * 2.0, 0.0, 1.0)
	var zahl := str(ceili(spieler.leben))
	draw_rect(Rect2(u, Vector2(240, 10)), DUNKEL)
	draw_rect(Rect2(u, Vector2(240 * teil, 10)), HELL.lerp(ROT, knapp_l))
	if grenze < 1.0:  # verlorenes Maximum schraffiert
		draw_rect(Rect2(u + Vector2(240 * grenze, 0), Vector2(240 * (1.0 - grenze), 10)), Stil.TIEF)
		for i in range(ceili(grenze * 30.0), 30):
			draw_line(u + Vector2(i * 8.0, 10), u + Vector2(i * 8.0 + 8.0, 0), Stil.WAND, 3.0)
	_schreibe(u + Vector2(0, -10), zahl, 58, HELL.lerp(ROT, knapp_l), HORIZONTAL_ALIGNMENT_LEFT)
	_schreibe(u + Vector2(_breit(zahl, 58) + 5.0, -10), "/ %d" % int(spieler.max_leben), 24, Color(HELL, 0.85), HORIZONTAL_ALIGNMENT_LEFT)
	# Waffe
	var w := spieler.waffe
	var r := Vector2(size.x - 28, size.y - 72)
	var mun := "…" if spieler.laden > 0.0 else str(spieler.munition)
	var knapp: bool = spieler.laden <= 0.0 and spieler.munition <= int(w["magazin"]) / 5
	var rest := "/ %d" % w["magazin"]
	if w["nahkampf"]:
		mun = ""
		rest = ""
	elif int(w["vorrat"]) > 0:
		rest = "+ %d" % spieler.vorrat
	_schreibe(r, rest, 24, Color(HELL, 0.85), HORIZONTAL_ALIGNMENT_RIGHT)
	_schreibe(r - Vector2(_breit(rest, 24) + 5.0, 0), mun, 58, ROT if knapp else HELL, HORIZONTAL_ALIGNMENT_RIGHT)
	_schreibe(r - Vector2(0, 52 if mun else 0), w["name"], 24, HELL, HORIZONTAL_ALIGNMENT_RIGHT)
	var x := size.x - 28.0
	if spieler.kann_haken() > 0:
		var bereit := spieler.haken_t <= 0.0 and not (spieler.kann_haken() == 1 and spieler.haken_weg)
		x = _zeichen(x, tasten["haken"], bereit, 0, spieler.haken_t / Werte.HAKEN_LADEN if spieler.kann_haken() == 2 else 0.0)
	x = _zeichen(x, tasten["rauch"], spieler.rauch > 0, 3, 0.0)
	if w["nahkampf"]:
		_zeichen(x, tasten["granate"], spieler.messer > 0, 1, 0.0)
	else:
		_zeichen(x, tasten["granate"], spieler.granaten > 0, 2, 0.0)
	if duell and duell.regeln.modus != Regeln.ARENA:
		_stufen(m.x, duell.spieler[spieler.nr], -1.0)
		_stufen(m.x, duell.spieler[1 - spieler.nr], 1.0)
	if duell:
		var liegt := func(art: int) -> bool:
			return duell.geschosse.any(func(g: Geschoss) -> bool: return g.nr == spieler.nr and g.art == art and g.steckt)
		var hinweis := "Geortet" if selbst_geortet else ""
		if spieler.lebt and w["nahkampf"] and spieler.messer == 0 and liegt.call(Werte.MESSER):
			hinweis = "Messer aufheben"
		elif spieler.lebt and int(w["vorrat"]) > 0 and spieler.vorrat == 0 and spieler.munition == 0 and spieler.laden <= 0.0 and liegt.call(Werte.BOLZEN):
			hinweis = "Bolzen aufheben"
		_schreibe(Vector2(m.x, size.y - 96), hinweis, 24, HELL)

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
		_schreibe(m + Vector2(0, -122), Stil.gross(_gross), 78, Color(HELL, a))
		_schreibe(m + Vector2(0, -86), _klein, 28, Color(HELL, a))


## Nur links über einem dunklen Verlauf, damit der Sieger frei steht
func _ehre() -> void:
	var b := size.x * 0.5
	var d := Color(0.2, 0.055, 0.035, 0.85)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(b, 0), Vector2(b, size.y), Vector2(0, size.y)]), PackedColorArray([d, Color(d, 0), Color(d, 0), d]))
	var y := size.y * 0.42
	_schreibe(Vector2(76, y), ehrung[0], 90, HELL, HORIZONTAL_ALIGNMENT_LEFT)
	y += 40.0
	Stil.zweig(self, Vector2(236, y), -160.0, Stil.TON)
	Stil.zweig(self, Vector2(236, y), 160.0, Stil.TON)
	y += 14.0
	for z: Array in ehrung[1]:
		draw_rect(Rect2(76, y, 320, 1), Color(HELL, 0.4))
		y += 36.0
		_schreibe(Vector2(76, y - 9), z[0], 26, Color(HELL, 0.9), HORIZONTAL_ALIGNMENT_LEFT)
		_schreibe(Vector2(396, y - 9), z[1], 26, HELL, HORIZONTAL_ALIGNMENT_RIGHT)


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


func _breit(t: String, g: int) -> float:
	return Stil.fuer(g, t).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x


## Stand: ich knochenweiß, der Gegner orange, dazwischen Uhr und Ziel
func _tafel_oben(x: float) -> void:
	for i in 2:
		var f := Rect2(x - 92.0 + i * 130.0, 8, 54, 48)
		draw_rect(f, Stil.GEGNER if i else HELL)
		draw_string(Stil.halb, Vector2(f.position.x, 46), str(punkte[i]), HORIZONTAL_ALIGNMENT_CENTER, 54, 42, Stil.TINTE)
	draw_rect(Rect2(x - 38, 8, 76, 48), Color(Stil.TINTE, 0.82))
	draw_string(Stil.halb, Vector2(x - 38, 29), uhr, HORIZONTAL_ALIGNMENT_CENTER, 76, 19, HELL)
	draw_string(Stil.halb, Vector2(x - 38, 48), bis, HORIZONTAL_ALIGNMENT_CENTER, 76, 16, Color(HELL, 0.8))
	if serie:
		for i in serie.get_slice_count("\n"):  # schmal genug für die Lücke zwischen den Stufen
			_schreibe(Vector2(x, 78 + i * 21), serie.get_slice("\n", i), 16, HELL)


## Drei Reihen mit je fünf Steinen: gefüllt = noch übrig. seite -1 = links vom Stand, 1 = rechts
func _stufen(mitte: float, s: Spieler, seite: float) -> void:
	for r in 3:
		var f := Rect2(mitte + 40.0 if seite > 0.0 else mitte - 164.0, 61 + r * 23.0, 124, 20)
		draw_rect(f, DUNKEL)
		draw_string(Stil.halb, f.position + Vector2(6, 15), Werte.REIHEN[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, HELL)
		var a := 1.0
		if duell.phase == Duell.ENTHUELLT and duell.opfer == s.nr and duell.reihe == r:
			a = 0.3 + 0.7 * absf(sin(Time.get_ticks_msec() / 90.0))
		for i in Werte.TIEFSTE:
			var da := i < Werte.TIEFSTE - s.stufen[r]
			draw_rect(Rect2(f.position + Vector2(50 + i * 14.0, 5), Vector2(10, 10)), Color(Stil.GEGNER if seite > 0.0 else HELL, a) if da else Color(1, 1, 1, 0.2))


## Zeichen für Haken (0), Messer (1), Granate (2) oder Rauch (3) mit Taste, blass wenn verbraucht. rest: Abklingzeit von 1 bis 0.
## rechts = rechter Rand, zurück kommt der Rand für das nächste Zeichen.
func _zeichen(rechts: float, taste: String, bereit: bool, was: int, rest: float) -> float:
	var f := HELL if bereit else Color(HELL, 0.35)
	var y := size.y - 28.0
	_schreibe(Vector2(rechts, y), taste, 22, f, HORIZONTAL_ALIGNMENT_RIGHT)
	var p := Vector2(rechts - _breit(taste, 22) - 32.0, y - 22.0)  # Ecke eines Feldes von 28 × 28
	var formen: Array = [
		[[4, 20, 14, 10], [14, 10, 15.5, 4.5], [14, 10, 19.5, 8.5], [11.5, 4.5, 15.5, 4.5], [19.5, 12.5, 19.5, 8.5], [7, 20, 4, 20, 4, 17]],
		[[20, 3, 13, 6.5, 8, 13, 11, 16, 17, 11, 20, 3], [6.5, 14.5, 9.5, 17.5], [8.2, 16.3, 4, 21]],
		[[4, 20, 12.5, 11.5], [10.5, 9.5, 15.5, 4.5, 19.5, 8.5, 14.5, 13.5, 10.5, 9.5], [13, 7, 17, 11]],
		[[7, 18, 17, 18, 20, 16.6, 21, 14, 20, 11.4, 17.6, 10.1, 16, 6.8, 12.5, 5, 9, 6, 7, 8.6, 3.8, 10, 2.3, 13.3, 3.8, 16.8, 7, 18], [5, 21.5, 12, 21.5], [15, 21.5, 19, 21.5]]][was]
	for breite: float in [5.0, 2.6]:
		for zug: Array in formen:
			var l := PackedVector2Array()
			for i in range(0, zug.size(), 2):
				l.append(p + Vector2(zug[i], zug[i + 1]) * 1.15)
			draw_polyline(l, Color(Stil.TINTE, 0.35 * f.a) if breite > 3.0 else f, breite, true)
	if rest > 0.0:
		draw_rect(Rect2(p.x, y + 7.0, rechts - p.x, 4), DUNKEL)
		draw_rect(Rect2(p.x, y + 7.0, (rechts - p.x) * (1.0 - clampf(rest, 0.0, 1.0)), 4), HELL)
	return p.x - 16.0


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
