extends SceneTree
## Schreibt Turmdach, Torbögen und Seilbalken des Hafens nach daten/karten.json, damit sie auch Kugeln aufhalten.
## Alles andere bleibt. Maße wie in grafik/orte/hafen.gd. Godot --headless --path . -s werkzeuge/hafen_kaesten.gd

const NEU := ["dachplatte", "kragstein", "strebe"]
const TRAUFE := 6.55
const FIRST := 1.5
const STUFEN := 5

var _r := []


func _init() -> void:
	var mx := -4.45
	var mz := -4.02
	for k in STUFEN:  # Walmdach in Stufen
		var t := (k + 0.5) / STUFEN
		var hz := 2.69 * (1.0 - t)
		var hx := 3.3 - 2.69 * t
		_dazu("dachplatte", mx - hx, mx + hx, TRAUFE + FIRST * k / STUFEN, TRAUFE + FIRST * (k + 1.0) / STUFEN, mz - hz, mz + hz)
	_dazu("strebe", -3.05, -2.85, 6.0, 6.2, -1.58, -0.63)
	for x: float in [-7.77, -1.87]:  # Bogenzwickel an beiden Enden des Durchgangs
		for s: float in [-1.0, 1.0]:
			_dazu("kragstein", x, x + 0.2, 2.25, 2.5, 2.0 + s * 0.72, 2.0 + s * 1.1)
	var t := FileAccess.get_file_as_string(Karte.DATEI)
	var alt: Array = JSON.parse_string(t)["karten"]["hafen"]["kaesten"]
	var ab := t.find("\"kaesten\":[", t.find("\"hafen\":")) + 11
	var ende := t.find("]]", ab) + 1
	var zeilen := PackedStringArray()
	for q: Array in alt.filter(func(q: Array) -> bool: return not q[6] in NEU) + _r:
		if q[6] == "cont" and q[2] == 5.2:  # Oberstes Turmgeschoss endet an der Traufe
			q[3] = TRAUFE
		var teile := PackedStringArray()
		for w: Variant in q:
			teile.append("\"%s\"" % w if w is String else _zahl(w))
		zeilen.append("[%s]" % ",".join(teile))
	var f := FileAccess.open(Karte.DATEI, FileAccess.WRITE)
	f.store_string(t.left(ab) + ",\n".join(zeilen) + t.substr(ende))
	print("%d Kästen" % zeilen.size())
	quit()


func _dazu(art: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	_r.append([x0, x1, y0, y1, minf(z0, z1), maxf(z0, z1), art])


func _zahl(w: float) -> String:
	var s := "%.3f" % w
	return s.rstrip("0").rstrip(".") if "." in s else s
