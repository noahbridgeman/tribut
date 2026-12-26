extends SceneTree
## Schreibt die Karte Segelschiff nach daten/karten.json. Alle Maße stehen hier, gemessen an Noahs Draufsicht (18,3 Bildpunkte je Meter).
## Godot --headless --path . -s werkzeuge/segelschiff_kaesten.gd
##
## Aufbau: Hauptdeck auf Höhe 0, Heck (-x) und Bug (+x) auf 1,3 m mit je zwei Planken hinunter, in der Mitte das
## erhöhte Deck auf 2,2 m mit vier Treppen, einem Turm und einem Deckshaus an den Enden und dem schrägen, offenen Haus am Mast.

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
	var kopf := "\"segelschiff\":{\"name\":\"Segelschiff\",\"halbeBreite\":24.4,\"halbeTiefe\":15,\"groesse_m\":[48.8,30],\"ortungNachSekunden\":36,\"dachOrtungAbMeter\":3.4,\n" \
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


## Bordwand ringsum. Sie steigt zu den Enden an, darüber hält eine unsichtbare Grenze.
func _rand() -> void:
	for s: float in [-1.0, 1.0]:
		var stuecke := [[-6.35, 6.35, 1.5]]
		var x := 11.6
		while x < 24.4 - 0.01:
			var x1 := 12.6 if x < 12.0 else (minf(x + 1.085, 19.11) if x < 19.0 else 24.7)
			var h := Schiff.rand((x + x1) * 0.5) if x < 19.0 else Schiff.rand(20.0)
			stuecke.append([x, x1, h])
			stuecke.append([-x1, -x, h if x < 19.0 else 4.35])
			x = x1
		for q: Array in stuecke:
			var z0 := 15.0 if q[1] < 7.0 and q[0] > -7.0 else 13.0
			_dazu("rumpf", q[0], q[1], 0.0, q[2], s * z0, s * (z0 + 0.3))
			if q[2] < 4.0:
				_dazu("luft", q[0], q[1], q[2], OBEN, s * z0, s * (z0 + 0.3))
		_dazu("luft", -24.7, -19.11, 4.6, OBEN, s * 13.0, s * 13.3)
		for e: float in [-1.0, 1.0]:  # die Schrägen zum Bauch des Schiffs
			var a := Vector2(e * 6.35, s * 15.0)
			var b := Vector2(e * 11.6, s * 13.0)
			var d := (b - a).normalized()
			var aussen := Vector2(-d.y, d.x)
			if aussen.y * s < 0.0:
				aussen = -aussen
			var m := (a + b) * 0.5 + aussen * 0.15
			var l := a.distance_to(b) * 0.5 + 0.06
			for y: Array in [["rumpf", 0.0, 1.5], ["luft", 1.5, OBEN]]:
				_r.append([m.x - l, m.x + l, y[1], y[2], m.y - 0.15, m.y + 0.15, y[0], rad_to_deg(-atan(d.y / d.x))])
	_dazu("rumpf", 24.4, 24.7, 0.0, Schiff.rand(20.0), -13.3, 13.3)
	_dazu("luft", 24.4, 24.7, Schiff.rand(20.0), OBEN, -13.3, 13.3)
	_dazu("rumpf", -24.7, -24.4, 0.0, 4.35, -13.3, 13.3)
	_dazu("luft", -24.7, -24.4, 4.6, OBEN, -13.3, 13.3)


## Heck (s = -1) und Bug (s = 1)
func _enden(s: float) -> void:
	_dazu("heck", s * 19.1, s * 24.4, 0.0, SEITE, -13.0, 13.0)
	for z: float in [-1.0, 1.0]:
		for k in 12:  # Planke hinunter
			_dazu("planke", s * (12.8 + 0.525 * k), s * (12.8 + 0.525 * (k + 1)), 0.0, SEITE * (k + 1) / 13.0, z * 9.22, z * 13.0)
		for p: float in [4.05, 8.6]:
			_dazu("pfeiler", s * 17.95, s * 19.25, 0.0, 5.2, z * (p - 0.62), z * (p + 0.62))
		_dazu("reling", s * 19.1, s * 19.18, SEITE, SEITE + 0.6, z * 4.67, z * 7.98)
		_dazu("reling", s * 19.1, s * 19.18, SEITE + 0.95, SEITE + 1.05, z * 4.67, z * 7.98)
	if s < 0.0:  # das Heck ist überdacht, darauf steht die Kajüte
		_dazu("roof", -24.4, -19.3, 4.35, 4.6, -13.0, 13.0)
		_dazu("dach", -23.6, -20.1, 4.6, 4.95, -13.0, 13.0)
		_dazu("dach", -22.7, -21.0, 4.95, 5.25, -13.0, 13.0)
		_dazu("aufbau", -24.4, -21.9, 4.6, 7.0, -3.6, 3.6)


func _mitte(s: float) -> void:
	if s < 0.0:
		_dazu("deck", -8.74, 8.74, 0.0, MITTE, -5.55, 5.55)
	_dazu("aufbau", s * 8.74, s * 15.3, 0.0, Schiff.TRAUFE, -2.3, 2.3)
	if s < 0.0:
		_zinnen()
	else:
		for q: Array in [[0.0, -0.04, 0.2], [0.65, 0.2, 0.55], [1.5, 0.55, 0.9], [2.2, 0.9, 1.1]]:  # Walmdach in Stufen
			_dazu("dach", 8.49 + q[0], 15.55 - q[0], Schiff.TRAUFE + q[1], Schiff.TRAUFE + q[2], -2.55 + q[0], 2.55 - q[0])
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
		_dazu("faesser", s * 1.35, s * 3.35, 0.0, 2.2, z * 10.05, z * 12.05)
	_dazu("reling", -8.74, 8.74, MITTE, MITTE + 0.6, s * 5.47, s * 5.55)
	_dazu("reling", -8.74, 8.74, MITTE + 0.95, MITTE + 1.05, s * 5.47, s * 5.55)
	for k in 5:
		_dazu("ballen", -3.15 + 1.26 * k, -3.15 + 1.26 * (k + 1), 0.0, 1.35, s * 5.57, s * 6.6)


## Brüstung und Zinnen auf dem Turm am Heck
func _zinnen() -> void:
	var y := Schiff.TRAUFE
	for z: float in [-1.0, 1.0]:
		_dazu("zinne", -15.4, -8.64, y, y + 0.3, z * 1.95, z * 2.4)
		for k in 5:
			var x := -15.4 + 1.49 * k
			_dazu("zinne", x, x + 0.8, y + 0.3, y + 0.95, z * 1.95, z * 2.4)
	for x: float in [-15.4, -9.09]:
		_dazu("zinne", x, x + 0.45, y, y + 0.29, -1.95, 1.95)
		_dazu("zinne", x, x + 0.45, y + 0.29, y + 0.94, -0.4, 0.4)


## Das schräge Haus: zwei Wände und ein Dach, an beiden Enden offen. An der einen Wand stehen die Türflügel offen, an der anderen steht der Mast.
func _haus() -> void:
	_schief("wand", -3.05, 3.05, MITTE, 4.72, -1.22, -1.12)
	_schief("wand", -3.05, 3.05, MITTE, 4.72, 1.12, 1.22)
	_schief("planke", -4.2, -3.05, MITTE, 4.4, 1.13, 1.2)
	_schief("planke", 3.05, 4.2, MITTE, 4.4, 1.13, 1.2)
	_schief("roof", -3.05, 3.05, 4.72, 4.86, -1.22, 1.22)
	_schief("dach", -2.75, 2.75, 4.86, 5.15, -0.85, 0.85)
	_schief("dach", -2.25, 2.25, 5.15, 5.45, -0.35, 0.35)
	var m := _stelle(0.0, -1.55)
	_dazu("mast", m.x - 0.36, m.x + 0.36, MITTE, 17.0, m.y - 0.36, m.y + 0.36)
	for k in 5:  # das gewölbte Segel
		var x: float = m.x + 0.45 + Schiff.bauch((k + 0.5) / 5.0, 0.0) * 0.8
		_dazu("segel", x - 0.15, x + 0.15, 14.6 - 1.26 * (k + 1), 14.6 - 1.26 * k, m.y - 9.0, m.y + 9.0)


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
