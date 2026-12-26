extends SceneTree
## Schreibt die Karte Segelschiff nach daten/karten.json. Alle Maße stehen hier, gemessen an Noahs Draufsicht (18,3 Bildpunkte je Meter).
## Godot --headless --path . -s werkzeuge/segelschiff_kaesten.gd
##
## Aufbau: Hauptdeck auf Höhe 0, Heck (-x) und Bug (+x) auf 1,3 m mit je zwei Planken hinunter, in der Mitte das
## erhöhte Deck auf 2,2 m mit vier Treppen, zwei hölzernen Deckshäusern an den Enden und dem schrägen, offenen Haus am Mast.

const Schiff := preload("res://grafik/orte/segelschiff.gd")
const SEITE := 1.3  # Höhe von Heck und Bug
const MITTE := 2.2
const WINKEL := -22.0
const OBEN := 14.0  # so hoch reichen die unsichtbaren Grenzen

var _r := []


func _init() -> void:
	_rand()
	for s: float in [-1.0, 1.0]:
		_enden(s)
		_mitte(s)
	_haus()
	var zeilen := PackedStringArray()
	for q: Array in _r:
		var teile := PackedStringArray()
		for w: Variant in q:
			teile.append("\"%s\"" % w if w is String else _zahl(w))
		zeilen.append("[%s]" % ",".join(teile))
	var kopf := "\"segelschiff\":{\"name\":\"Segelschiff\",\"halbeBreite\":24.4,\"halbeTiefe\":14.2,\"groesse_m\":[48.8,28.4],\"ortungNachSekunden\":36,\"dachOrtungAbMeter\":3.4,\n" \
		+ "\"starts\":{\"A\":[[-22.6,-1.2,1.3],[-22.6,0,1.3],[-22.6,1.2,1.3]],\"B\":[[22.6,1.2,1.3],[22.6,0,1.3],[22.6,-1.2,1.3]]},\n\"kaesten\":["
	var neu := kopf + ",\n".join(zeilen) + "]},\n"
	var t := FileAccess.get_file_as_string(Karte.DATEI)
	var ab := t.find("\"segelschiff\":")
	var bis := t.find("\"siegerplatz\":{")
	t = t.left(ab if ab >= 0 else bis) + neu + t.substr(bis)
	var f := FileAccess.open(Karte.DATEI, FileAccess.WRITE)
	f.store_string(t)
	print("%d Kästen" % zeilen.size())
	quit()


## Bordwand ringsum: kurze, gedrehte Stücke entlang der Kurve. Darüber hält eine unsichtbare Grenze.
func _rand() -> void:
	var xs := Schiff.stationen()
	for s: float in [-1.0, 1.0]:
		for i in xs.size() - 1:
			var a := Vector2(xs[i], s * Schiff.breite(xs[i]))
			var b := Vector2(xs[i + 1], s * Schiff.breite(xs[i + 1]))
			var d := (b - a).normalized()
			var m := (a + b) * 0.5 + Vector2(-d.y, d.x) * s * 0.15
			var l := a.distance_to(b) * 0.5 + 0.03
			var h := Schiff.rand((xs[i] + xs[i + 1]) * 0.5)
			for y: Array in [["rumpf", 0.0, h], ["luft", h, OBEN]]:
				_r.append([m.x - l, m.x + l, y[1], y[2], m.y - 0.15, m.y + 0.15, y[0], rad_to_deg(-atan(d.y / d.x))])
	_dazu("rumpf", 24.4, 24.7, 0.0, Schiff.VORN, -10.1, 10.1)
	_dazu("luft", 24.4, 24.7, Schiff.VORN, OBEN, -10.1, 10.1)
	_dazu("rumpf", -24.7, -24.4, 0.0, 4.4, -10.1, 10.1)
	_dazu("luft", -24.7, -24.4, 4.6, OBEN, -10.1, 10.1)
	for q: Array in [[-26.0, -24.85], [-27.3, -26.0], [-28.6, -27.3], [-29.8, -28.6], [-31.0, -29.8], [-32.1, -31.0]]:  # Achterdeck, nur Kulisse
		var h := Schiff.breite((q[0] + q[1]) * 0.5) + 0.15
		_dazu("rumpf", q[0], q[1], 3.0, Schiff.achter((q[0] + q[1]) * 0.5), -h, h)
	_dazu("rumpf", -25.0, -24.8, Schiff.ACHTER, Schiff.ACHTER + 1.06, -9.7, 9.7)


## Heck (s = -1) und Bug (s = 1)
func _enden(s: float) -> void:
	for i in 4:
		var x := 19.1 + i * 1.325
		var h := Schiff.breite(x) + 0.2
		_dazu("heck", s * x, s * (x + 1.325), 0.0, SEITE, -h, h)
	for z: float in [-1.0, 1.0]:
		for k in 12:  # Planke hinunter, außen bis an die Bordwand
			var x := 12.8 + 0.525 * k
			_dazu("planke", s * x, s * (x + 0.525), 0.0, SEITE * (k + 1) / 13.0, z * 9.22, z * (Schiff.breite(x + 0.26) + 0.05))
		_dazu("querbalken", s * 18.35, s * 18.85, 4.7, 5.05, z * 4.67, z * 7.98)
		for p: float in [4.05, 8.6]:
			_dazu("pfeiler", s * 17.95, s * 19.25, 0.0, 5.2, z * (p - 0.62), z * (p + 0.62))
		_dazu("reling", s * 19.1, s * 19.18, SEITE, SEITE + 0.6, z * 4.67, z * 7.98)
		_dazu("reling", s * 19.1, s * 19.18, SEITE + 0.95, SEITE + 1.05, z * 4.67, z * 7.98)
	if s < 0.0:  # Sonnensegel
		for q: Array in [[-24.4, -23.2, 4.65, 5.02], [-23.2, -20.6, 5.0, 5.2], [-20.6, -19.8, 4.85, 5.02], [-19.8, -19.2, 4.65, 4.87]]:
			var h := Schiff.breite((q[0] + q[1]) * 0.5)
			_dazu("tuch", q[0], q[1], q[2], q[3], -h, h)
		for x: float in [-24.2, -21.85, -19.36]:  # seine Balken
			var h := Schiff.breite(x) - 0.1
			_dazu("querbalken", x - 0.1, x + 0.1, 4.37, 4.57, -h, h)


func _mitte(s: float) -> void:
	if s < 0.0:
		_dazu("deck", -8.74, 8.74, 0.0, MITTE, -5.55, 5.55)
	_dazu("aufbau", s * 8.74, s * 15.3, 0.0, Schiff.TRAUFE, -2.3, 2.3)
	_dazu("dach", s * 8.55, s * 15.5, Schiff.TRAUFE - 0.04, Schiff.TRAUFE + 0.12, -2.5, 2.5)
	for z: float in [-1.0, 1.0]:  # Borde
		_dazu("dach", s * 8.4, s * 15.7, Schiff.TRAUFE - 0.13, Schiff.TRAUFE + 0.24, z * 2.4, z * 2.6)
	if s < 0.0:  # gespanntes Sonnentuch
		_dazu("tuch", -15.2, -8.8, Schiff.TRAUFE + 0.75, Schiff.TRAUFE + 0.95, -2.1, 2.1)
	else:  # Ladung unter Planen auf dem Dach
		_dazu("ladung", 9.85, 12.6, Schiff.TRAUFE + 0.1, Schiff.TRAUFE + 0.85, -1.15, 1.05)
		_dazu("ladung", 13.3, 14.6, Schiff.TRAUFE + 0.1, Schiff.TRAUFE + 0.6, -0.75, 1.15)
	_dazu("luft", s * 8.49, s * 15.55, Schiff.TRAUFE + 0.2, OBEN, -2.55, 2.55)
	for z: float in [-1.0, 1.0]:
		for k in 10:
			_dazu("tritt", s * (12.0 - 0.326 * k), s * (12.0 - 0.326 * (k + 1)), 0.0, MITTE * (k + 1) / 11.0, z * 2.3, z * 5.55)
		for k in 10:  # Handlauf außen an der Treppe, darunter kann niemand hindurch
			var y := MITTE * (k + 1) / 11.0
			var x0 := s * (12.0 - 0.326 * k)
			var x1 := s * (12.0 - 0.326 * (k + 1))
			_dazu("reling", x0, x1, y + 0.82, y + 1.08, z * 5.47, z * 5.55)
			_dazu("luft", x0, x1, y, y + 0.82, z * 5.47, z * 5.55)
		_dazu("pfeiler", s * 6.48, s * 7.72, 0.0, 5.2, z * 5.58, z * 6.85)
		_dazu("ballen", s * 6.48, s * 7.72, 0.0, 1.35, z * 6.87, z * 7.92)
		# Fässer sind rund: zwei Kästen über Kreuz sparen die Ecken aus, gezeichnet wird nur beim ersten
		_dazu("faesser", s * 1.35, s * 3.35, 0.0, 2.2, z * 10.2, z * 11.9)
		_dazu("fass", s * 1.5, s * 3.2, 0.0, 2.2, z * 10.05, z * 12.05)
	_dazu("reling", -8.74, 8.74, MITTE, MITTE + 0.6, s * 5.47, s * 5.55)
	_dazu("reling", -8.74, 8.74, MITTE + 0.95, MITTE + 1.05, s * 5.47, s * 5.55)
	for k in 5:
		_dazu("ballen", -3.15 + 1.26 * k, -3.15 + 1.26 * (k + 1), 0.0, 1.35, s * 5.57, s * 6.6)


## Das schräge Haus: zwei Wände und ein Dach, an beiden Enden offen. An der einen Wand stehen die Türflügel offen, an der anderen steht der Mast.
func _haus() -> void:
	_schief("wand", -3.05, 3.05, MITTE, 4.72, -1.22, -1.12)
	_schief("wand", -3.05, 3.05, MITTE, 4.72, 1.12, 1.22)
	_schief("planke", -4.2, -3.05, MITTE, 4.4, 1.13, 1.2)
	_schief("planke", 3.05, 4.2, MITTE, 4.4, 1.13, 1.2)
	_schief("roof", -3.05, 3.05, 4.72, 4.86, -1.22, 1.22)
	var m := _stelle(0.0, -1.82)
	_dazu("mast", m.x - 0.5, m.x + 0.5, MITTE, 50.0, m.y - 0.5, m.y + 0.5)
	for k in 9:  # das gewölbte Segel, quer in fünf Bahnen
		for q in 5:
			var u := (q - 2) * 0.4
			var x: float = m.x + 0.9 + Schiff.bauch((k + 0.5) / 9.0, u) * Schiff.SEGEL / 6.2
			var z: float = m.y + u * Schiff.SEGEL_BREIT
			_dazu("segel", x - 0.3, x + 0.3, Schiff.RAH - Schiff.SEGEL * (k + 1) / 9.0, Schiff.RAH - Schiff.SEGEL * k / 9.0, z - 0.2 * Schiff.SEGEL_BREIT, z + 0.2 * Schiff.SEGEL_BREIT)


func _stelle(u: float, v: float) -> Vector2:
	var w := deg_to_rad(WINKEL)
	return Vector2(u * cos(w) + v * sin(w), -u * sin(w) + v * cos(w))


func _schief(art: String, u0: float, u1: float, y0: float, y1: float, v0: float, v1: float) -> void:
	var m := _stelle((u0 + u1) * 0.5, (v0 + v1) * 0.5)
	var g := Vector2(u1 - u0, v1 - v0) * 0.5
	_r.append([m.x - g.x, m.x + g.x, y0, y1, m.y - g.y, m.y + g.y, art, WINKEL])


func _dazu(art: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	_r.append([minf(x0, x1), maxf(x0, x1), y0, y1, minf(z0, z1), maxf(z0, z1), art])


func _zahl(w: float) -> String:
	var s := "%.3f" % w
	return s.rstrip("0").rstrip(".") if "." in s else s
