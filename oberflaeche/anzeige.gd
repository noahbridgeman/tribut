class_name Anzeige
extends Control
## Anzeige im Spiel: Stand, Leben, Munition, Fadenkreuz, Treffermarken und Einblendungen.

const HELL := Stil.KNOCHEN
const ROT := Color("d8412f")
const GOLD := Color("ffc93c")
const FREUND := Color("9cc8ff")
const KRANZ_ZEIT := 0.65  # so lange steht der Lorbeerkranz nach einem Kill
const BALKEN := 150.0  # Breite von Leben und Magazin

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
var geworfen := Vector2.INF  # wo das eigene geworfene Messer oder die Pfanne im Bild liegt
var ortungen: Array[Vector2] = []  # wo geortete Gegner im Bild sind
var namen := []  # Name je Spieler, nur zu viert gezeigt
var zuschau := ""  # wem man nach dem eigenen Tod zuschaut
var flagge := Vector3.INF  # ihr Fuß in der Welt, INF = keine
var flaggen_hoch := 1.0  # unter Decken ist sie kleiner
var flaggen_wem := 0  # wie in grafik/flagge.gd
var flaggen_anteil := 0.0
var flaggen_lage := ""  # wer sie gerade erobert
var kamera: Camera3D
var zeichen := {}  # Nummer des Spielers: [Ort, Restzeit], je Spieler nur das letzte
var nebel := 0.0  # 1 = mitten im Rauch
var _unterlage := StyleBoxFlat.new()
var tasten := {"haken": "E", "rauch": "F", "granate": "G"}
var verdeckt := false  # die Übersicht liegt darüber: keine Ansage, kein Fadenkreuz
var kino := ""  # Titel der Killcam, sonst leer

var _marke := 0.0
var _marke_kopf := false
var _abgewehrt := 0.0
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
var _granaten := {}  # Geschoss: wie deutlich die Warnung gerade steht, 0 bis 1


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_unterlage.bg_color = Color(Stil.TINTE, 0.34)
	_unterlage.set_corner_radius_all(9)


func getroffen_marke(kopf: bool) -> void:
	_marke = 1.0
	_marke_kopf = kopf


## Der eigene Schuss ist an Pfanne oder Schild abgeprallt
func abgewehrt_marke() -> void:
	_abgewehrt = 1.0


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
	if _text_t <= 0.0 or gross != _gross or klein != _klein:  # derselbe Text bleibt einfach stehen, statt neu einzublenden
		_text_seit = 0.0
	_gross = gross
	_klein = klein
	_text_t = dauer


## Jemand hat eine Stelle markiert. Jeder hat nur ein Zeichen: Sein neues löst sein altes ab.
func markiere(nr: int, ort: Vector3) -> void:
	zeichen[nr] = [ort, Werte.ZEICHEN_DAUER]


func leere() -> void:
	zeichen.clear()
	_pfeile.clear()
	_wunde = 0.0
	_marke = 0.0
	_abgewehrt = 0.0
	_kill = 0.0
	_granaten.clear()


func _process(dt: float) -> void:
	_marke = maxf(0.0, _marke - dt * 5.0)
	_abgewehrt = maxf(0.0, _abgewehrt - dt * 2.5)
	_kill = maxf(0.0, _kill - dt / KRANZ_ZEIT)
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
		_rest_leben = clampf(move_toward(_rest_leben, spieler.leben, dt * 0.55 * _balken_hp()), spieler.leben, maxf(spieler.leben, spieler.max_leben))
		if spieler.munition < _munition_alt:
			_schuss = 1.0
		_munition_alt = spieler.munition
	var nah: Array[Geschoss] = []
	if spieler and duell:
		nah = duell.nahe_granaten(spieler)
	for g in nah:
		_granaten[g] = minf(1.0, _granaten.get(g, 0.0) + dt * 10.0)
	for g: Geschoss in _granaten.keys():
		if g not in nah:
			_granaten[g] -= dt * 6.0
			if _granaten[g] <= 0.0 or g not in duell.geschosse:
				_granaten.erase(g)
	for nr: int in zeichen.keys():
		zeichen[nr][1] -= dt
		if zeichen[nr][1] <= 0.0:
			zeichen.erase(nr)
	for p: Array in _pfeile:
		p[1] -= dt
	_pfeile = _pfeile.filter(func(p: Array) -> bool: return p[1] > 0.0)
	queue_redraw()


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
	_grund()
	_tafel_oben(m.x)
	if bilder:
		draw_string_outline(Stil.halb, Vector2(size.x - 616, 24), bilder, HORIZONTAL_ALIGNMENT_RIGHT, 600, 12, 3, Color(Stil.TINTE, 0.35))
		draw_string(Stil.halb, Vector2(size.x - 616, 24), bilder, HORIZONTAL_ALIGNMENT_RIGHT, 600, 12, HELL)

	_leben()
	_waffe()
	var w := spieler.waffe
	if duell and duell.regeln.modus == Regeln.GUNGAME:  # statt der Stufen: wer gerade welche Waffe hat
		for i in 2:
			var nr := spieler.nr if i == 0 else 1 - spieler.nr % 2
			Zeichen.schrift(self, Vector2(m.x + (i * 2 - 1) * 96.0, 28), Werte.waffe(duell.leiter_waffe(nr))["name"], 20, Stil.GEGNER if i else HELL, HORIZONTAL_ALIGNMENT_LEFT if i else HORIZONTAL_ALIGNMENT_RIGHT)
	elif duell and duell.belagerung():
		_stufen(m.x, duell.spieler[spieler.nr], -1.0)
		Zeichen.schrift(self, Vector2(m.x - 60.0, 74), "Welle", 15)
		Zeichen.schrift(self, Vector2(m.x + 60.0, 74), "übrig", 15, Stil.GEGNER)
		_boss(m.x)
	elif duell and duell.regeln.modus != Regeln.ARENA:
		_stufen(m.x, duell.spieler[spieler.nr], -1.0)
		_stufen(m.x, duell.spieler[1 - spieler.nr % 2], 1.0)
	if duell and duell.zu_viert() and not (duell.belagerung() and duell.freund(spieler.nr) == null):
		_teams(m.x)
		_freund()
		if zuschau:
			Zeichen.schrift(self, Vector2(m.x, size.y - 120), "Du schaust %s zu" % zuschau, 24)
	if duell:
		var liegt := func(art: int) -> bool:
			return duell.geschosse.any(func(g: Geschoss) -> bool: return g.nr == spieler.nr and g.art == art and g.steckt)
		var hinweis := "Geortet" if selbst_geortet else ""
		if spieler.lebt and w["nahkampf"] and spieler.messer == 0 and liegt.call(Werte.MESSER):
			hinweis = "Messer aufheben"
		elif spieler.lebt and spieler.nur_faeuste() and liegt.call(Werte.PFANNE):
			hinweis = "Pfanne aufheben"
		elif spieler.lebt and int(w["vorrat"]) > 0 and spieler.vorrat == 0 and spieler.munition == 0 and spieler.laden <= 0.0 and liegt.call(Werte.BOLZEN):
			hinweis = "Bolzen aufheben"
		Zeichen.schrift(self, Vector2(m.x, size.y - 84), hinweis, 22)

	if flagge.is_finite():
		_flagge(m)
	if kamera:
		for nr: int in zeichen:
			var z: Array = zeichen[nr]
			Wegzeichen.zeichne(self, kamera, size, z[0], Werte.ZEICHEN_DAUER - float(z[1]), z[1])
	if geworfen.is_finite() and spieler.lebt:
		Zeichen.bild(self, Zeichen.PFANNE if w["id"] == "karpfen" else Zeichen.MESSER, geworfen, 26.0, HELL)
	for ortung in ortungen if spieler.lebt else [] as Array[Vector2]:  # Raute über georteten Gegnern, auch durch Wände
		var puls := 9.0 + 2.0 * sin(Time.get_ticks_msec() / 160.0)
		var form := PackedVector2Array([ortung + Vector2(0, -puls), ortung + Vector2(puls, 0), ortung + Vector2(0, puls), ortung + Vector2(-puls, 0), ortung + Vector2(0, -puls)])
		draw_polyline(form, Color(0, 0, 0, 0.5), 5.0, true)
		draw_polyline(form, ROT, 2.5, true)

	# Fadenkreuz: Die Striche zeigen die echte Streuung
	if spieler.lebt and not verdeckt:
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
	if _abgewehrt > 0.0:
		Zeichen.bild(self, Zeichen.SCHILD, m + Vector2(0, 40), 26.0 + 8.0 * maxf(0.0, _abgewehrt - 0.7) / 0.3, Color(HELL, minf(1.0, _abgewehrt * 2.0)))
	_marken(m)
	for p: Array in _pfeile:
		var v: Vector3 = p[0]
		var ri := atan2(v.x, -v.z) + spieler.yaw - PI / 2.0
		draw_arc(m, 120.0, ri - 0.3, ri + 0.3, 16, Color(ROT, minf(1.0, p[1] * 1.6)), 7.0, true)
	for g: Geschoss in _granaten:
		_granate(m, g, _granaten[g])
	if _text_t > 0.0 and not verdeckt:
		_ansage(m, minf(1.0, _text_t * 5.0))


## Warnung vor einer nahen Granate: Symbol in ihrer Richtung, rot im tödlichen Bereich. Der Ring läuft mit der Zündzeit ab.
func _granate(m: Vector2, g: Geschoss, a: float) -> void:
	var v := g.ort - spieler.ort
	var r := Vector2(v.x, v.z).rotated(spieler.yaw) if Vector2(v.x, v.z).length() > 0.5 else Vector2.DOWN
	r = r.normalized()
	var p := m + r * 165.0
	var weit := spieler.brust().distance_to(g.ort)
	var farbe := HELL.lerp(Color("ff6a55"), 1.0 - smoothstep(Werte.GRANATE_TOD, Werte.GRANATE_TOD + 1.0, weit))
	var rest := clampf(1.0 - g.t / Werte.GRANATE_ZEIT, 0.0, 1.0)
	var puls := 1.0 + 0.1 * sin(g.t * g.t * 14.0)  # pocht immer schneller
	draw_circle(p, 26.0, Color(Stil.TINTE, 0.5 * a), true, -1.0, true)
	draw_arc(p, 26.0, -PI / 2.0, -PI / 2.0 + TAU * rest, 40, Color(farbe, a), 3.0, true)
	Zeichen.bild(self, Zeichen.GRANATE, p, 34.0 * puls, Color(farbe, a))
	Zeichen.flaeche(self, PackedVector2Array([p + r * 45.0, p + r * 33.0 + r.orthogonal() * 9.0, p + r * 33.0 - r.orthogonal() * 9.0]), Color(farbe, a), 1.5)


## Große Ansage auf einem Pinselstrich, der sich kurz aufzieht
func _ansage(m: Vector2, a: float) -> void:
	var auf := 1.0 - pow(1.0 - clampf(_text_seit / 0.16, 0.0, 1.0), 3.0)
	if _gross:
		var t := Stil.gross(_gross)
		Zeichen.strich(self, m + Vector2(0, -150), (Zeichen.breit(t, 54) + 52.0) * auf, 62, Color(Stil.WAND, a))
		Zeichen.schrift(self, m + Vector2(0, -132), t, 54, Color(HELL, a * auf), HORIZONTAL_ALIGNMENT_CENTER, 0)
	Zeichen.schrift(self, m + Vector2(0, -88), _klein, 24, Color(HELL, a * auf))


## Kaum sichtbarer Verlauf in den unteren Ecken und oben, damit helle Schrift auch vor hellem Stein lesbar bleibt
func _grund() -> void:
	var weg := Color(Stil.TINTE, 0.0)
	var da := Color(Stil.TINTE, 0.34)
	for s: float in [0.0, 1.0]:
		var x := size.x * s
		var hin := x + (1.0 - s * 2.0) * 330.0
		draw_polygon(PackedVector2Array([Vector2(x, size.y), Vector2(x, size.y - 150), Vector2(hin, size.y)]), PackedColorArray([da, weg, weg]))
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 76), Vector2(0, 76)]), PackedColorArray([Color(da, 0.24), Color(da, 0.24), weg, weg]))


## So viel Leben ist der ganze Balken: 100, in Random manchmal mehr
func _balken_hp() -> float:
	return maxf(Werte.LEBEN, spieler.max_leben)


## Belagerung: Name und Leben des Bosses unter dem Stand
func _boss(x: float) -> void:
	var b := duell.boss()
	if b == null:
		return
	var halb := 130.0
	var teil := clampf(b.leben / b.max_leben, 0.0, 1.0)
	Zeichen.schrift(self, Vector2(x, 104), str(namen[b.nr]), 20, Stil.GEGNER)
	draw_rect(Rect2(x - halb - 1.0, 111, halb * 2.0 + 2.0, 8), Color(Stil.TINTE, 0.5))
	draw_rect(Rect2(x - halb, 112, halb * 2.0 * teil, 6), Stil.GEGNER)


## Unten links: Amphore, Zahl und ein schmaler Balken
func _leben() -> void:
	var teil := clampf(spieler.leben / _balken_hp(), 0.0, 1.0)
	var grenze := spieler.max_leben / _balken_hp()
	var knapp := clampf(1.4 - teil / grenze * 2.0, 0.0, 1.0)
	var puls := 1.0 + 0.08 * sin(Time.get_ticks_msec() / 110.0) * knapp
	var farbe := HELL.lerp(Color("ff6a55"), knapp)
	Zeichen.amphore(self, Vector2(42, size.y - 46), 38.0 * puls, teil / grenze, HELL, Color("3d1d16"), ROT)
	Zeichen.schrift(self, Vector2(62, size.y - 32), str(ceili(spieler.leben)), 40, farbe, HORIZONTAL_ALIGNMENT_LEFT)
	var u := Vector2(28, size.y - 23)
	Zeichen.flaeche(self, _klinge(u, 0.0, grenze), Color(Stil.TINTE, 0.45))
	if grenze < 1.0:  # verlorenes Maximum: nur noch eine dünne Linie
		draw_line(u + Vector2(grenze * BALKEN + 5.0, 2.5), u + Vector2(BALKEN, 2.5), Color(HELL, 0.35), 1.0, true)
	var rest := minf(_rest_leben / _balken_hp(), 1.0)
	if rest > teil + 0.005:
		Zeichen.flaeche(self, _klinge(u, 0.0, rest), Stil.TON)
	if teil > 0.0:
		Zeichen.flaeche(self, _klinge(u, 0.0, teil), farbe)


## Stück des Balkens, 5 hoch, rechts schräg geschnitten
func _klinge(u: Vector2, von: float, bis: float) -> PackedVector2Array:
	var x0 := von * BALKEN
	var x1 := maxf(bis * BALKEN, x0 + 3.0)
	return PackedVector2Array([u + Vector2(x0, 0), u + Vector2(x1, 0), u + Vector2(x1 - 3.0, 5), u + Vector2(x0, 5)])


## Unten rechts: Name, Zahl und jede Patrone als feiner Strich, links daneben Granate, Rauch und Haken
func _waffe() -> void:
	var w := spieler.waffe
	var r := Vector2(size.x - 28, size.y - 32)
	var laedt := spieler.laden > 0.0
	var magazin := int(w["magazin"])
	var knapp: bool = not laedt and spieler.munition * 5 <= magazin
	var farbe := Color("ff6a55") if knapp else HELL
	if w["nahkampf"]:
		Zeichen.schrift(self, r + Vector2(0, 8), "Fäuste" if spieler.nur_faeuste() else w["name"], 28, HELL, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		var rest := "+%d" % spieler.vorrat if int(w["vorrat"]) > 0 else "/%d" % magazin
		var zahl := "…" if laedt else str(spieler.munition)
		Zeichen.schrift(self, r, rest, 20, Color(HELL, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
		var x := r.x - Zeichen.breit(rest, 20) - 4.0
		Zeichen.schrift(self, Vector2(x, r.y), zahl, 40 + roundi(_schuss * 3.0), farbe, HORIZONTAL_ALIGNMENT_RIGHT)
		Zeichen.schrift(self, Vector2(r.x - BALKEN, r.y), w["name"], 20, Color(HELL, 0.9), HORIZONTAL_ALIGNMENT_LEFT)
		var weit := minf(12.0, BALKEN / magazin)
		var da := roundi(magazin * (1.0 - clampf(spieler.laden / float(w["nachladen"]), 0.0, 1.0))) if laedt else spieler.munition
		for i in magazin:
			draw_rect(Rect2(r.x - (i + 1) * weit + weit * 0.35, size.y - 23, weit * 0.65, 5), farbe if i < da else Color(Stil.TINTE, 0.45))
	var links := r.x - maxf(BALKEN, Zeichen.breit(w["name"], 28) if w["nahkampf"] else 0.0) - 38.0
	if spieler.kann_haken() > 0:
		var bereit := spieler.haken_t <= 0.0 and not (spieler.kann_haken() == 1 and spieler.haken_weg)
		_schild(links, tasten["haken"], bereit, Zeichen.HAKEN, spieler.haken_t / Werte.HAKEN_LADEN if spieler.kann_haken() == 2 else 0.0)
		links -= 42.0
	_schild(links, tasten["rauch"], spieler.rauch > 0, Zeichen.RAUCH, 0.0)
	if w["nahkampf"] and not w["schild"]:
		_schild(links - 42.0, tasten["granate"], spieler.messer > 0, Zeichen.PFANNE if w["id"] == "karpfen" else Zeichen.MESSER, 0.0)
	elif duell == null or duell.regeln.modus != Regeln.GUNGAME:
		_schild(links - 42.0, tasten["granate"], spieler.granaten > 0, Zeichen.GRANATE, 0.0)


## Wegzeichen zur Flagge. Unter der Uhr steht, wer sie erobert und wie weit, solange sich dort etwas tut.
func _flagge(m: Vector2) -> void:
	Flaggenzeichen.zeichne(self, kamera, size, flagge - Vector3(0, Flaggenzeichen.HOCH * (1.0 - flaggen_hoch), 0), flaggen_wem, flaggen_anteil)
	if flaggen_lage == "" and flaggen_anteil <= 0.0:
		return
	var f: Color = Flaggenzeichen.FARBE[flaggen_wem]
	var y := 112.0
	Zeichen.schrift(self, Vector2(m.x, y), flaggen_lage, 22)
	var u := Vector2(m.x - BALKEN * 0.5, y + 10.0)
	Zeichen.flaeche(self, _klinge(u, 0.0, 1.0), Color(Stil.TINTE, 0.45))
	if flaggen_anteil > 0.0:
		Zeichen.flaeche(self, _klinge(u, 0.0, flaggen_anteil), f)


## Treffer- und Killmarke
func _marken(m: Vector2) -> void:
	if _marke > 0.0:
		var f := Color("ffd84a") if _marke_kopf else Color.WHITE
		var o := 7.0 + (1.0 - _marke) * 5.0
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(m + d * o, m + d * (o + 7.0), Color(f, _marke), 2.4, true)
	if _kill > 0.0:
		var zeit := (1.0 - _kill) * KRANZ_ZEIT
		Zeichen.kranz(self, m, 35.0 + 3.0 * smoothstep(0.38, KRANZ_ZEIT, zeit), zeit / 0.2, Color(GOLD if _kill_kopf else ROT, 1.0 - smoothstep(0.38, KRANZ_ZEIT, zeit)))


## Stand auf zwei kleinen Feldzeichen: meins knochenweiß, das des Gegners orange, dazwischen Uhr und Ziel
func _tafel_oben(x: float) -> void:
	Zeichen.schrift(self, Vector2(x, 27), uhr, 24 if uhr.length() < 6 else 16)
	Zeichen.schrift(self, Vector2(x, 45), bis, 14, Color(HELL, 0.85))
	if serie:
		for i in serie.get_slice_count("\n"):
			Zeichen.schrift(self, Vector2(x, 62 + i * 16), serie.get_slice("\n", i), 14, Color(HELL, 0.85))
	for i in 2:
		var bx := x + (i * 2 - 1) * 60.0
		var stoss: float = sin(_punkt_t[i] * PI) * 7.0
		Zeichen.banner(self, bx, 40, 48.0 + stoss, Stil.GEGNER if i else HELL, Stil.TIEF if i else Stil.WAND)
		Zeichen.schrift(self, Vector2(bx, 29 + stoss), str(punkte[i]), 32 if punkte[i] < 10 else 26, Stil.TINTE, HORIZONTAL_ALIGNMENT_CENTER, 0)


## Zu viert: außen neben den Stufen, wer in welchem Team ist. Gefallene sind blass und durchgestrichen.
func _teams(mitte: float) -> void:
	for i in 1 if duell.belagerung() else 2:
		var seite := i * 2 - 1
		var l := duell.im_team(spieler.nr % 2 if i == 0 else 1 - spieler.nr % 2)
		for k in l.size():
			var x := mitte + seite * 252.0
			var y := 24.0 + k * 21.0
			var n: String = "Du" if l[k] == spieler else str(namen[l[k].nr])
			var f := Color(Stil.GEGNER if i else HELL, 1.0 if l[k].lebt else 0.4)
			Zeichen.schrift(self, Vector2(x, y), n, 18, f, HORIZONTAL_ALIGNMENT_LEFT if i else HORIZONTAL_ALIGNMENT_RIGHT)
			if not l[k].lebt:
				draw_line(Vector2(x, y - 6), Vector2(x + seite * Zeichen.breit(n, 18), y - 6), f, 2.0, true)


## Name und Pfeil über dem Mitspieler, auch durch Wände
func _freund() -> void:
	var f := duell.freund(spieler.nr)
	if kamera == null or f == null or not f.lebt or zuschau or not spieler.lebt:
		return
	var p := f.ort + Vector3(0, f.hoehe() + 0.32, 0)
	if not kamera.is_position_in_frustum(p):
		return
	var o := kamera.unproject_position(p) * size / Vector2(get_viewport().get_visible_rect().size)
	var a := 0.95 if o.distance_to(size / 2.0) > 90.0 else 0.4  # beim Zielen nicht im Weg
	Zeichen.flaeche(self, PackedVector2Array([o + Vector2(-7, -9), o + Vector2(7, -9), o]), Color(FREUND, a), 1.5)
	Zeichen.schrift(self, o + Vector2(0, -15), str(namen[f.nr]), 17, Color(FREUND, a))


## Tempo, Leben und Waffe als Symbole, darunter je fünf Striche: gefüllt = noch übrig. seite -1 = links vom Stand, 1 = rechts
func _stufen(mitte: float, s: Spieler, seite: float) -> void:
	var farbe := Stil.GEGNER if seite > 0.0 else HELL
	for r in 2 if duell.belagerung() else 3:  # dort bleibt die Waffe, wie sie ist
		var p := Vector2(mitte + seite * (112.0 + r * 48.0), 21)
		var a := 1.0
		if duell.phase == Duell.ENTHUELLT and duell.opfer % 2 == s.nr % 2 and duell.gewaehlt(s.nr) == r:
			a = 0.3 + 0.7 * absf(sin(Time.get_ticks_msec() / 90.0))
		var tot := s.stufen[r] >= Werte.TIEFSTE
		var was: Texture2D = {Werte.TEMPO: Zeichen.SANDALE, Werte.LEBENSPUNKTE: Zeichen.AMPHORE, Werte.WAFFE: Zeichen.GEWEHR}[r]
		Zeichen.bild(self, was, p, {Werte.TEMPO: 29.0, Werte.LEBENSPUNKTE: 27.0, Werte.WAFFE: 34.0}[r], Color(farbe, a * (0.4 if tot else 1.0)))
		for i in Werte.TIEFSTE:
			var k := i if seite > 0.0 else Werte.TIEFSTE - 1 - i
			draw_rect(Rect2(p.x + (k - 2) * 7.0 - 2.5, 39, 5, 4), Color(farbe, a) if i < Werte.TIEFSTE - s.stufen[r] else Color(Stil.TINTE, 0.45))


## Symbol mit der Taste darunter, blass wenn verbraucht. rest: Abklingzeit von 1 bis 0, füllt den Ring wieder auf
func _schild(x: float, taste: String, bereit: bool, was: Texture2D, rest: float) -> void:
	var m := Vector2(x, size.y - 44.0)
	draw_style_box(_unterlage, Rect2(x - 18.0, size.y - 63.0, 36.0, 52.0))  # sonst verschwinden sie über der hellen Hand
	Zeichen.bild(self, was, m, 26.0, HELL if bereit else Color(HELL, 0.35), bereit)
	if rest > 0.0:
		draw_arc(m, 18.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - clampf(rest, 0.0, 1.0)), 40, Color(HELL, 0.8), 2.0, true)
	# Tasten schlicht, das E der Zierschrift sieht aus wie ein Eurozeichen
	draw_string_outline(Stil.halb, Vector2(x - 40, size.y - 16), taste, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, 3, Color(Stil.TINTE, 0.35))
	draw_string(Stil.halb, Vector2(x - 40, size.y - 16), taste, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, Color(HELL, 0.9 if bereit else 0.45))


## Blick durch das Zielfernrohr: schwarz mit rundem Ausschnitt und Fadenkreuz
func _rohr(m: Vector2) -> void:
	var r := size.y * 0.44
	var dick := size.x
	draw_arc(m, r + dick / 2.0, 0, TAU, 96, Color(0.02, 0.02, 0.02), dick)
	draw_arc(m, r, 0, TAU, 96, Color(0, 0, 0, 0.6), 7.0, true)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(m, m + d * r, Color(0, 0, 0, 0.9), 1.4)
		draw_line(m + d * r * 0.42, m + d * r, Color(0, 0, 0, 0.95), 5.0)

