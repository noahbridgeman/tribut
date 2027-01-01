extends SceneTree
## Schreibt die vier Blöcke der Mitte, den Stapel im Süden und einige Deckungen des Hafens nach daten/karten.json.
## Rand, Nord-, West- und Ostseite bleiben. Mehrfach ausführen ändert nichts. Maße wie in grafik/orte/hafen.gd.
## Godot --headless --path . -s werkzeuge/hafen_kaesten.gd

const TRAUFE := 6.55  # Speicherturm
const STUBE := 7.1  # Dachstube über dem Gang im Torhaus

var _r := []


func _init() -> void:
	_nordwest()
	_nordost()
	_suedwest()
	_suedost()
	_sued()
	_dazu("cont_klein", 4.1, 4.65, 0, 1.1, -12.7, -10.8)  # Blöcke vor dem Schuppen im Norden
	_dazu("muelle", 12.6, 14.1, 0, 1.35, 3.9, 6.4)  # Tritt auf das Dach im Osten
	_kleines()
	var t := FileAccess.get_file_as_string(Karte.DATEI)
	var alt: Array = JSON.parse_string(t)["karten"]["hafen"]["kaesten"]
	var ab := t.find("\"kaesten\":[", t.find("\"hafen\":")) + 11
	var ende := t.find("]]", ab) + 1
	var zeilen := PackedStringArray()
	for q: Array in alt.filter(func(q: Array) -> bool: return not _ersetzt(q)) + _r:
		var teile := PackedStringArray()
		for w: Variant in q:
			teile.append("\"%s\"" % w if w is String else _zahl(w))
		zeilen.append("[%s]" % ",".join(teile))
	var f := FileAccess.open(Karte.DATEI, FileAccess.WRITE)
	f.store_string(t.left(ab) + ",\n".join(zeilen) + t.substr(ende))
	print("%d Kästen" % zeilen.size())
	quit()


## Liegt der Kasten dort, wo dieses Werkzeug baut?
func _ersetzt(q: Array) -> bool:
	if q[6] in ["bound", "luft"]:
		return false
	if q[6] in ["fass1", "rad"]:
		return true
	var x: float = (q[0] + q[1]) * 0.5
	var z: float = (q[4] + q[5]) * 0.5
	return absf(x) < 8.1 and (absf(z) < 7.5 or z > 9.5) or x > 4.0 and x < 4.8 and z < -10.5 or x > 12.5 and x < 14.1 and z > 3.5 and z < 7.5


## Zwei Kästen hoch
func _nordwest() -> void:
	for y: Array in [[0, 2.6], [2.6, 5.2]]:
		_dazu("cont", -7.5, -1.4, y[0], y[1], -6.46, -4.02)
		_dazu("cont", -7.5, -1.4, y[0], y[1], -4.02, -1.58)


## Einer hoch. Der südliche ist nach Westen offen und hinten zu, oben ragt eine Planke zum Gang im Torhaus.
func _nordost() -> void:
	_dazu("cont", 1.35, 7.45, 0, 2.58, -6.59, -4.15)
	_dazu("contside", 1.35, 7.45, 0, 2.5, -4.15, -4.03)
	_dazu("contside", 1.35, 7.45, 0, 2.5, -1.83, -1.71)
	_dazu("contside", 7.33, 7.45, 0, 2.5, -4.03, -1.83)
	_dazu("controof", 1.35, 7.45, 2.5, 2.6, -4.15, -1.71)
	_dazu("planke", 0.55, 2.35, 2.6, 2.72, -3.15, -1.75)


## Unten zu. Darüber im Norden ein Gang der Länge nach, sein Westende ist halb zu, und darauf eine Stube mit Dach.
func _suedwest() -> void:
	_dazu("cont", -7.77, -1.67, 0, 2.6, 0.78, 5.66)
	_dazu("cont", -7.77, -1.67, 2.6, 5.18, 3.22, 5.66)
	_dazu("contside", -7.77, -1.67, 2.6, 5.1, 0.78, 0.9)
	_dazu("contside", -7.77, -1.67, 2.6, 5.1, 3.1, 3.22)
	_dazu("contside", -7.66, -7.54, 2.6, 5.04, 0.9, 1.8)
	_dazu("controof", -7.77, -1.67, 5.1, 5.2, 0.78, 3.22)
	_dazu("cont", -7.77, -1.67, 5.2, STUBE, 0.78, 3.22)
	_walm(-4.72, 2.0, 3.25, 1.42, STUBE, 0.9, 3)
	for x: float in [-7.77, -1.87]:  # Bogenzwickel
		for s: float in [-1.0, 1.0]:
			_dazu("kragstein", x, x + 0.2, 4.85, 5.1, 2.0 + s * 0.72, 2.0 + s * 1.1)


## Drei hoch: der Speicherturm
func _suedost() -> void:
	for y: Array in [[0, 2.6], [2.6, 5.2], [5.2, TRAUFE]]:
		_dazu("cont", 1.35, 7.45, y[0], y[1], 1.03, 3.47)
		_dazu("cont", 1.35, 7.45, y[0], y[1], 3.47, 5.91)
	_walm(4.4, 3.47, 3.3, 2.69, TRAUFE, 1.5, 5)
	_dazu("strebe", 5.8, 6.0, 6, 6.2, 5.91, 6.86)


## Innen zwei hoch, außen drei, unten außen ein Gang. Daneben Kisten an der Hauswand.
func _sued() -> void:
	_dazu("cont", -3.071, 3.029, 0, 2.58, 9.58, 12.02)
	_dazu("cont", -3.071, 3.029, 2.58, 5.2, 9.58, 12.02)
	_dazu("contside", -3.071, 3.029, 0, 2.5, 12.02, 12.14)
	_dazu("contside", -3.071, 3.029, 0, 2.5, 14.34, 14.46)
	_dazu("controof", -3.071, 3.029, 2.5, 2.6, 12.02, 14.46)
	_dazu("contside", -3.071, -2.971, 0, 2.5, 12.14, 13.24)
	_dazu("cont", -3.071, 3.029, 2.6, 5.2, 12.02, 14.46)
	_dazu("cont", -3.071, 3.029, 5.2, 7.8, 12.02, 14.46)
	_r.append([2.898, 3.98, 0, 2.45, 11.655, 11.735, "contside", 43.877])
	_r.append([2.962, 3.916, 0, 2.45, 14.645, 14.725, "contside", -35.189])
	_r.append([-4.004, -3.008, 0, 2.45, 14.645, 14.725, "contside", -146.47])
	_dazu("crate", -8.017, -6.446, 0, 1.15, 13.9, 15.35)
	_dazu("crate", -6.426, -4.876, 0, 1.05, 13.9, 15.35)
	_dazu("crate", -6.36, -4.95, 1.05, 2.1, 13.97, 15.3)
	_dazu("crate", 4.091, 5.62, 0, 1.1, 13.8, 15.3)
	_dazu("crate", 4.16, 5.55, 1.1, 2.2, 13.86, 15.22)


## Einzelne Fässer und Wagenräder. Sie dürfen hier im Weg stehen, Noah will sie wie in der Vorlage.
func _kleines() -> void:
	for q: Array in [[2.85, -2.2], [3.95, -3.65],  # im offenen Schuppen
			[-12.06, 1.75], [14.42, -2.3],  # in den Schuppen im Westen und Osten
			[-8.15, 2.75],  # vor dem Torhaus
			[-7.95, -6.85], [-8.6, -6.45],  # Ecke der Kästen im Nordwesten
			[7.84, -6.1], [8.5, -6.4],  # Ecke im Nordosten
			[1.75, 6.3], [7.05, 6.3]]:  # am Speicherturm
		_dazu("fass1", q[0] - 0.33, q[0] + 0.33, 0, 1.0, q[1] - 0.33, q[1] + 0.33)
	_dazu("rad", 2.95, 3.79, 0, 0.44, -10.5, -9.66)  # zwei flach übereinander
	_dazu("rad", 1.75, 2.59, 0, 0.84, -10.6, -10.42)  # lehnen am Kasten
	_dazu("rad", -0.62, 0.22, 0, 0.84, -10.6, -10.42)


## Walmdach in Stufen. hx, hz: halbe Breite und Tiefe an der Traufe
func _walm(mx: float, mz: float, hx: float, hz: float, traufe: float, hoch: float, stufen: int) -> void:
	for k in stufen:
		var t := (k + 0.5) / stufen
		_dazu("dachplatte", mx - hx + hz * t, mx + hx - hz * t, traufe + hoch * k / stufen, traufe + hoch * (k + 1.0) / stufen, mz - hz * (1.0 - t), mz + hz * (1.0 - t))


func _dazu(art: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	_r.append([x0, x1, y0, y1, minf(z0, z1), maxf(z0, z1), art])


func _zahl(w: float) -> String:
	var s := "%.3f" % w
	return s.rstrip("0").rstrip(".") if "." in s else s
