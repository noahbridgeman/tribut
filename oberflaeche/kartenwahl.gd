class_name Kartenwahl
extends Control
## „Beide wählen“: Vor jedem Duell wählt jeder eine Karte, danach pendelt das Los zwischen beiden.
## Was der andere nimmt, sieht man erst beim Los. Gespielte Karten sind gesperrt, bis alle dran waren.

signal gewaehlt(karte: int)

const FELD := Vector2(216, 135)
const LUECKE := 14.0
const BAND := 29.0
const SPERRE := 0.3
const GROSS := 1.9  # beim Los
const PENDELN := 2.4  # Sekunden, danach steht die Karte fest
const SCHRITTE := 13  # so oft springt das Los

var duell: Duell
var ich := 0
var gegner := ""  # leer = es sind mehrere
var namen := []
var fertig := -1
var auswahl := -1  # mit dem Controller angesteuertes Feld, -1 = die Maus gilt
var _pad := ""
var _bilder := {}  # Nummer der Karte: Bild
var _karten: Array[int] = []
var _t := 0.0
var _schritt := -1


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var alle := Karte.alle()
	for id: String in Karte.angebot():
		var nr := alle.find(id)
		_karten.append(nr)
		if ResourceLoader.exists(Kartenfeld.pfad(id)):
			_bilder[nr] = load(Kartenfeld.pfad(id))
	hide()


func zeige(d: Duell, wer: int, name_: String) -> void:
	if d.phase == Duell.KARTENWAHL:
		fertig = -1
	duell = d
	ich = wer
	gegner = name_
	_t = 0.0
	_schritt = -1
	show()


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	if duell.phase == Duell.KARTENLOS:
		var s := _los_schritt()
		if s != _schritt:
			_schritt = s
			Ton.spiele("karte" if s == SCHRITTE else "tick", 0.8 if s == SCHRITTE else 0.5)
	queue_redraw()


## Erst schnell, dann immer langsamer. SCHRITTE = entschieden
func _los_schritt() -> int:
	if duell.stimmen.min() == duell.stimmen.max():
		return SCHRITTE
	var x := clampf(_t / PENDELN, 0.0, 1.0)
	return floori(SCHRITTE * (1.0 - (1.0 - x) * (1.0 - x)) + 0.0001)


func _feld(i: int) -> Rect2:
	var n := _karten.size()
	var spalten := 4 if n <= 12 else 5
	var reihen := ceili(float(n) / spalten)
	var g := FELD * minf(1.0, 4.0 / spalten)
	var reihe := i / spalten
	var hier := mini(spalten, n - reihe * spalten)
	var x := size.x / 2.0 + (i % spalten - (hier - 1) / 2.0) * (g.x + LUECKE) - g.x / 2.0
	return Rect2(Vector2(x, size.y / 2.0 + 14.0 + (reihe - reihen / 2.0) * (g.y + LUECKE)), g)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _karten.size():
			if _feld(i).has_point(e.position):
				versuche(i)
				return


func versuche(i: int) -> void:
	if duell.phase == Duell.KARTENWAHL and fertig < 0 and _t > SPERRE and duell.karte_frei(_karten[i]):
		fertig = _karten[i]
		gewaehlt.emit(fertig)


## Einmal je Bild vom Controller, siehe Wahl.lenke
func lenke(r: Vector2i, knopf: String) -> void:
	_pad = knopf
	if knopf == "" or duell.phase != Duell.KARTENWAHL or fertig >= 0 or _t <= SPERRE:
		auswahl = -1
	elif auswahl < 0 or r != Vector2i.ZERO:
		var felder: Array[Rect2] = []
		var frei: Array[bool] = []
		for i in _karten.size():
			felder.append(_feld(i))
			frei.append(duell.karte_frei(_karten[i]))
		auswahl = Controller.naechstes(felder, frei, auswahl, r)


func bestaetige() -> void:
	if auswahl >= 0:
		versuche(auswahl)


func _mitte(t: String, x: float, y: float, g: int, f: Color, rand := 0) -> void:
	Zeichen.schrift(self, Vector2(x, y), t, g, f, HORIZONTAL_ALIGNMENT_CENTER, rand)


func _draw() -> void:
	if duell == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Stil.TINTE)
	if duell.phase == Duell.KARTENWAHL:
		_zeichne_wahl()
	else:  # bleibt stehen, bis die Ladedecke da ist
		_zeichne_los()


func _zeichne_wahl() -> void:
	var x := size.x / 2.0
	_mitte("Karte wählen" if fertig < 0 else "%s wählt noch …" % gegner if gegner else "Die anderen wählen noch …", x, _feld(0).position.y - 34, 56, Stil.KNOCHEN)
	_mitte("%d" % ceili(maxf(0.0, duell.uhr)), x, _feld(_karten.size() - 1).end.y + 58, 44, Stil.KNOCHEN)
	for i in _karten.size():
		var k := _karten[i]
		var frei := duell.karte_frei(k)
		var f := _feld(i)
		var drauf := frei and fertig < 0 and (f.has_point(get_local_mouse_position()) if _pad == "" else i == auswahl)
		_karte(f, k, k == fertig, drauf, 1.0 if frei and (fertig < 0 or k == fertig) else 0.4, "" if frei else " · gespielt")


func _zeichne_los() -> void:
	var m := size / 2.0
	var n := duell.stimmen.size()
	var g := FELD * (GROSS if n == 2 else 1.32)
	var st: Array = duell.stimmen
	var schritt := _los_schritt()
	var fest := schritt == SCHRITTE
	if st.min() == st.max():
		var letzte := duell.freie_karten().size() == 1
		_mitte("Letzte Karte" if letzte else "Beide wollen" if n == 2 else "Alle wollen", m.x, m.y - g.y / 2.0 - 40.0, 56, Stil.KNOCHEN)
		_karte(Rect2(m - g / 2.0, g), st[0], true, false, 1.0)
		return
	var sieger := maxi(0, st.find(Karte.alle().find(duell.neue_karte)))
	var dran := posmod(sieger + SCHRITTE - schritt, n)
	_mitte(Karte.name_von(duell.neue_karte) if fest else "Das Los entscheidet", m.x, m.y - g.y / 2.0 - 84.0, 56, Stil.KNOCHEN)
	for i in n:
		var nr := (ich + i) % n  # die eigene Karte steht immer links
		var links := i == 0
		var an := nr == dran
		var f := Rect2(m + Vector2((i - (n - 1) / 2.0) * (g.x + (44.0 if n == 2 else 24.0)), 0.0) - g / 2.0, g)
		_mitte("Du" if links else gegner if gegner else str(namen[nr]), f.get_center().x, f.position.y - 22.0, 32, Color(Stil.KNOCHEN, 1.0 if an else 0.5))
		_karte(f.grow(6.0) if fest and an else f, st[nr], an, false, 1.0 if an else (0.35 if fest else 0.7))


## Wie die Felder im Menü. Gewählt = Rahmen und Band knochenweiß
func _karte(f: Rect2, k: int, an: bool, drauf: bool, a: float, zusatz := "") -> void:
	draw_rect(f, Stil.TINTE)
	if _bilder.has(k):
		draw_texture_rect(_bilder[k], f, false, Color(1, 1, 1, a))
	var hoch := BAND * f.size.y / FELD.y
	var band := Rect2(f.position.x, f.end.y - hoch, f.size.x, hoch)
	draw_rect(band, Stil.KNOCHEN if an else Color(Stil.DUNKEL, 0.74))
	var t := Karte.name_von(Karte.alle()[k]) + zusatz
	var g := roundi(19.0 * f.size.y / FELD.y)
	draw_string(Stil.halb, Vector2(f.position.x, band.get_center().y + (Stil.halb.get_ascent(g) - Stil.halb.get_descent(g)) / 2.0), t, HORIZONTAL_ALIGNMENT_CENTER, f.size.x, g, Stil.TINTE if an else Color(Stil.KNOCHEN, maxf(a, 0.65)))
	if an:
		draw_rect(f.grow(-2.0), Stil.KNOCHEN, false, 4.0)
	elif drauf:
		draw_rect(f.grow(-1.0), Stil.KNOCHEN, false, 2.0)
