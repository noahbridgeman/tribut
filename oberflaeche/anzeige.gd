class_name Anzeige
extends Control
## Anzeige im Spiel: Stand, Leben, Munition, Fadenkreuz, Treffermarken und Einblendungen.

const HELL := Stil.KNOCHEN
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
var _text_seit := 0.0
var _rest_leben := 0.0  # läuft dem Leben hinterher und zeigt so, was gerade verloren ging
var _punkte_alt := [0, 0]
var _punkt_t := [0.0, 0.0]
var _schuss := 0.0
var _munition_alt := 0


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
	_text_seit = 0.0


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
	_text_seit += dt
	_schuss = maxf(0.0, _schuss - dt * 9.0)
	for i in 2:
		if punkte[i] != _punkte_alt[i]:
			_punkt_t[i] = 1.0 if punkte[i] > _punkte_alt[i] else 0.0
			_punkte_alt[i] = punkte[i]
		_punkt_t[i] = maxf(0.0, _punkt_t[i] - dt * 2.0)
	if spieler:
		_rest_leben = maxf(spieler.leben, move_toward(_rest_leben, spieler.leben, dt * 55.0))
		if spieler.munition < _munition_alt:
			_schuss = 1.0
		_munition_alt = spieler.munition
	for p: Array in _pfeile:
		p[1] -= dt
	_pfeile = _pfeile.filter(func(p: Array) -> bool: return p[1] > 0.0)
	queue_redraw()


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
		Zeichen.strich(self, Vector2(m.x, 56), Zeichen.breit(titel, 34) + 44.0, 46, Stil.WAND)
		Zeichen.schrift(self, Vector2(m.x, 67), titel, 34, HELL, HORIZONTAL_ALIGNMENT_CENTER, 0)
		_marken(m)
		return
	_tafel_oben(m.x)
	if bilder:
		draw_string_outline(Stil.halb, Vector2(size.x - 616, 24), bilder, HORIZONTAL_ALIGNMENT_RIGHT, 600, 15, 4, Color(Stil.TINTE, 0.7))
		draw_string(Stil.halb, Vector2(size.x - 616, 24), bilder, HORIZONTAL_ALIGNMENT_RIGHT, 600, 15, HELL)

	_leben()
	_waffe()
	var w := spieler.waffe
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
		Zeichen.schrift(self, Vector2(m.x, size.y - 96), hinweis, 30)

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
		_ansage(m, minf(1.0, _text_t * 5.0))


## Große Ansage auf einem Pinselstrich, der sich kurz aufzieht
func _ansage(m: Vector2, a: float) -> void:
	var auf := 1.0 - pow(1.0 - clampf(_text_seit / 0.16, 0.0, 1.0), 3.0)
	if _gross:
		var t := Stil.gross(_gross)
		Zeichen.strich(self, m + Vector2(0, -150), (Zeichen.breit(t, 74) + 70.0) * auf, 86, Color(Stil.WAND, a))
		Zeichen.schrift(self, m + Vector2(0, -125), t, 74, Color(HELL, a * auf), HORIZONTAL_ALIGNMENT_CENTER, 10)
	Zeichen.schrift(self, m + Vector2(0, -66), _klein, 34, Color(HELL, a * auf))


## Unten links: Amphore, Zahl und eine Klinge, die mit dem Leben kürzer wird
func _leben() -> void:
	var teil := clampf(spieler.leben / Werte.LEBEN, 0.0, 1.0)
	var grenze := spieler.max_leben / Werte.LEBEN
	var knapp := clampf(1.4 - teil / grenze * 2.0, 0.0, 1.0)
	var puls := 1.0 + 0.06 * sin(Time.get_ticks_msec() / 110.0) * knapp
	var farbe := HELL.lerp(Color("ff5a45"), knapp)
	Zeichen.amphore(self, Vector2(54, size.y - 62), teil, HELL, ROT, 0.74 * puls, 4.0)
	Zeichen.schrift(self, Vector2(92, size.y - 47), str(ceili(spieler.leben)), 70, farbe, HORIZONTAL_ALIGNMENT_LEFT)
	var u := Vector2(94, size.y - 35)
	Zeichen.flaeche(self, _klinge(u, 0.0, 1.0), Color("3d1d16"), 3.5)
	if grenze < 1.0:  # verlorenes Maximum: leer und durchgestrichen
		for i in range(ceili(grenze * 20.0), 19):
			draw_line(u + Vector2(i * 12.0 + 1.0, 11), u + Vector2(i * 12.0 + 9.0, 3), Color(Stil.WAND, 0.9), 2.5, true)
	var rest := minf(_rest_leben / Werte.LEBEN, 1.0)
	if rest > teil + 0.005:
		Zeichen.flaeche(self, _klinge(u, 0.0, rest), Stil.TON)
	if teil > 0.0:
		Zeichen.flaeche(self, _klinge(u, 0.0, teil), farbe)


## Stück einer Klinge von 240 × 14, die rechts spitz zuläuft
func _klinge(u: Vector2, von: float, bis: float) -> PackedVector2Array:
	var spitz := 214.0
	var x0 := von * 240.0
	var x1 := bis * 240.0
	if x1 <= spitz:
		return PackedVector2Array([u + Vector2(x0, 0), u + Vector2(x1 + 4.0, 0), u + Vector2(maxf(x1 - 4.0, x0), 14), u + Vector2(x0, 14)])
	var y := (x1 - spitz) / 26.0 * 13.0
	return PackedVector2Array([u + Vector2(x0, 0), u + Vector2(spitz, 0), u + Vector2(x1, y), u + Vector2(x1, y + 1.0), u + Vector2(spitz - 6.0 + y * 0.4, 14), u + Vector2(x0, 14)])


## Unten rechts: Name, Zahl und jede Patrone einzeln, links daneben Granate, Rauch und Haken auf Rundschilden
func _waffe() -> void:
	var w := spieler.waffe
	var r := Vector2(size.x - 28, size.y - 47)
	var laedt := spieler.laden > 0.0
	var magazin := int(w["magazin"])
	var knapp: bool = not laedt and spieler.munition * 5 <= magazin
	var farbe := Color("ff5a45") if knapp else HELL
	var links := r.x
	if w["nahkampf"]:
		Zeichen.schrift(self, r + Vector2(0, 22), w["name"], 46, HELL, HORIZONTAL_ALIGNMENT_RIGHT)
		links -= Zeichen.breit(w["name"], 46)
	else:
		var rest := "+%d" % spieler.vorrat if int(w["vorrat"]) > 0 else "/%d" % magazin
		var zahl := "…" if laedt else str(spieler.munition)
		Zeichen.schrift(self, r, rest, 32, HELL, HORIZONTAL_ALIGNMENT_RIGHT)
		var x := r.x - Zeichen.breit(rest, 32) - 5.0
		Zeichen.schrift(self, Vector2(x, r.y), zahl, 70 + roundi(_schuss * 5.0), farbe, HORIZONTAL_ALIGNMENT_RIGHT)
		Zeichen.schrift(self, r - Vector2(0, 60), w["name"], 30, HELL, HORIZONTAL_ALIGNMENT_RIGHT)
		var weit := minf(16.0, 210.0 / magazin)
		var dick := minf(9.0, weit * 0.66)
		var da := roundi(magazin * (1.0 - clampf(spieler.laden / float(w["nachladen"]), 0.0, 1.0))) if laedt else spieler.munition
		for i in magazin:
			_patrone(Vector2(r.x - dick / 2.0 - i * weit, size.y - 35), dick, farbe if i < da else Color("3d1d16"))
		links = minf(x - 130.0, r.x - 214.0)
	links -= 40.0
	if spieler.kann_haken() > 0:
		var bereit := spieler.haken_t <= 0.0 and not (spieler.kann_haken() == 1 and spieler.haken_weg)
		_schild(links, tasten["haken"], bereit, 0, spieler.haken_t / Werte.HAKEN_LADEN if spieler.kann_haken() == 2 else 0.0)
		links -= 58.0
	_schild(links, tasten["rauch"], spieler.rauch > 0, 3, 0.0)
	if w["nahkampf"]:
		_schild(links - 58.0, tasten["granate"], spieler.messer > 0, 1, 0.0)
	else:
		_schild(links - 58.0, tasten["granate"], spieler.granaten > 0, 2, 0.0)


func _patrone(p: Vector2, dick: float, farbe: Color) -> void:
	var h := dick / 2.0
	Zeichen.flaeche(self, PackedVector2Array([p + Vector2(-h, 16), p + Vector2(-h, 5), p + Vector2(0, 0), p + Vector2(h, 5), p + Vector2(h, 16)]), farbe, 1.8)


## Nur links über einem dunklen Verlauf, damit der Sieger frei steht
func _ehre() -> void:
	var b := size.x * 0.5
	var d := Color(0.2, 0.055, 0.035, 0.85)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(b, 0), Vector2(b, size.y), Vector2(0, size.y)]), PackedColorArray([d, Color(d, 0), Color(d, 0), d]))
	var y := size.y * 0.42
	Zeichen.schrift(self, Vector2(76, y), ehrung[0], 90, HELL, HORIZONTAL_ALIGNMENT_LEFT)
	y += 40.0
	Stil.zweig(self, Vector2(236, y), -160.0, Stil.TON)
	Stil.zweig(self, Vector2(236, y), 160.0, Stil.TON)
	y += 14.0
	for z: Array in ehrung[1]:
		draw_rect(Rect2(76, y, 320, 1), Color(HELL, 0.4))
		y += 36.0
		Zeichen.schrift(self, Vector2(76, y - 9), z[0], 29, HELL, HORIZONTAL_ALIGNMENT_LEFT)
		Zeichen.schrift(self, Vector2(396, y - 9), z[1], 29, HELL, HORIZONTAL_ALIGNMENT_RIGHT)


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


## Stand auf zwei Feldzeichen: meins knochenweiß, das des Gegners orange, dazwischen Uhr und Ziel
func _tafel_oben(x: float) -> void:
	Zeichen.flaeche(self, PackedVector2Array([Vector2(x - 56, -8), Vector2(x + 56, -8), Vector2(x + 50, 36), Vector2(x - 50, 36)]), Stil.WAND, 4.0)
	Zeichen.schrift(self, Vector2(x, 27), uhr, 28 if uhr.length() < 6 else 23, HELL, HORIZONTAL_ALIGNMENT_CENTER, 0)
	Zeichen.schrift(self, Vector2(x, 59), bis, 20)
	if serie:
		for i in serie.get_slice_count("\n"):
			Zeichen.schrift(self, Vector2(x, 82 + i * 21), serie.get_slice("\n", i), 19)
	for i in 2:
		var bx := x + (i * 2 - 1) * 84.0
		var stoss: float = sin(_punkt_t[i] * PI) * 10.0
		Zeichen.banner(self, bx, 58, 72.0 + stoss, Stil.GEGNER if i else HELL, Stil.TIEF if i else Stil.WAND)
		Zeichen.schrift(self, Vector2(bx, 46 + stoss), str(punkte[i]), 50 if punkte[i] < 10 else 40, Stil.TINTE, HORIZONTAL_ALIGNMENT_CENTER, 0)


## Tempo, Leben und Waffe als Sinnbilder, darunter je fünf Steine: gefüllt = noch übrig. seite -1 = links vom Stand, 1 = rechts
func _stufen(mitte: float, s: Spieler, seite: float) -> void:
	var farbe := Stil.GEGNER if seite > 0.0 else HELL
	for r in 3:
		var p := Vector2(mitte + seite * (160.0 + r * 70.0), 28)
		var a := 1.0
		if duell.phase == Duell.ENTHUELLT and duell.opfer == s.nr and duell.reihe == r:
			a = 0.3 + 0.7 * absf(sin(Time.get_ticks_msec() / 90.0))
		var tot := s.stufen[r] >= Werte.TIEFSTE
		var f := Color(farbe if not tot else farbe.darkened(0.55), a)
		match r:
			Werte.TEMPO: Zeichen.sandale(self, p, f, f, 0.34, 3.0)
			Werte.LEBENSPUNKTE: Zeichen.amphore(self, p, 0.0, f, f, 0.36, 3.0)
			Werte.WAFFE: Zeichen.gewehr(self, p, f, 0.48, 3.0)
		for i in Werte.TIEFSTE:
			var k := i if seite > 0.0 else Werte.TIEFSTE - 1 - i
			Zeichen.stein(self, p + Vector2((k - 2) * 11.5, 30), Vector2(7.5, 10), Color(farbe, a) if i < Werte.TIEFSTE - s.stufen[r] else Color("3d1d16"))


## Rundschild mit Haken (0), Messer (1), Granate (2) oder Rauch (3), darunter die Taste. Dunkel, wenn verbraucht.
## rest: Abklingzeit von 1 bis 0, füllt den Schild wieder auf
func _schild(x: float, taste: String, bereit: bool, was: int, rest: float) -> void:
	var m := Vector2(x, size.y - 62.0)
	draw_circle(m, 26.0, Stil.TINTE, true, -1.0, true)
	draw_circle(m, 22.5, Stil.WAND if bereit else Color("3d1d16"), true, -1.0, true)
	if rest > 0.0:
		var bis := TAU * (1.0 - clampf(rest, 0.0, 1.0))
		var ecken := PackedVector2Array([m])
		for i in 25:
			ecken.append(m + Vector2.from_angle(-PI / 2.0 + bis * i / 24.0) * 22.0)
		if bis > 0.05:
			draw_colored_polygon(ecken, Color(Stil.WAND, 0.75))
	var f := HELL if bereit else Color(HELL, 0.38)
	draw_arc(m, 19.5, 0, TAU, 48, f, 2.0, true)
	var formen: Array = [
		[[4, 20, 14, 10], [14, 10, 15.5, 4.5], [14, 10, 19.5, 8.5], [11.5, 4.5, 15.5, 4.5], [19.5, 12.5, 19.5, 8.5], [7, 20, 4, 20, 4, 17]],
		[[20, 3, 13, 6.5, 8, 13, 11, 16, 17, 11, 20, 3], [6.5, 14.5, 9.5, 17.5], [8.2, 16.3, 4, 21]],
		[[4, 20, 12.5, 11.5], [10.5, 9.5, 15.5, 4.5, 19.5, 8.5, 14.5, 13.5, 10.5, 9.5], [13, 7, 17, 11]],
		[[7, 17, 17, 17, 20, 15.6, 21, 13, 20, 10.4, 17.6, 9.1, 16, 5.8, 12.5, 4, 9, 5, 7, 7.6, 3.8, 9, 2.3, 12.3, 3.8, 15.8, 7, 17], [5, 20.5, 12, 20.5], [15, 20.5, 19, 20.5]]][was]
	for zug: Array in formen:
		var l := PackedVector2Array()
		for i in range(0, zug.size(), 2):
			l.append(m + Vector2(zug[i] - 12.0, zug[i + 1] - 12.3) * 1.28)
		draw_polyline(l, f, 3.2, true)
	# Tasten schlicht, das E der Zierschrift sieht aus wie ein Eurozeichen
	draw_string_outline(Stil.halb, Vector2(x - 40, size.y - 17), taste, HORIZONTAL_ALIGNMENT_CENTER, 80, 20, 8, Stil.TINTE)
	draw_string(Stil.halb, Vector2(x - 40, size.y - 17), taste, HORIZONTAL_ALIGNMENT_CENTER, 80, 20, HELL if bereit else Color("a99c8c"))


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
