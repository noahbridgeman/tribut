extends SceneTree
## Passt die Kästen des Forums in daten/karten.json an seine Formen an: Altäre, Säulenfüße, Marmorblöcke mit Durchgang und Feuerschalen.
## Grundrisse und Laufwege bleiben. Darf mehrmals laufen. Maße wie in grafik/orte/rom.gd.
## Godot --headless --path . -s werkzeuge/forum_kaesten.gd

const NEU := ["hallendach", "topf"]
const NAME := {"crate": "altar", "controof": "hallendecke"}

var _r := []


func _init() -> void:
	var t := FileAccess.get_file_as_string(Karte.DATEI)
	var ab := t.find("\"kaesten\":[", t.find("\"rom\":")) + 11
	var ende := t.find("]]", ab) + 1
	for q: Array in JSON.parse_string(t)["karten"]["rom"]["kaesten"]:
		if q[6] in NEU:
			continue
		if q[6] == "faesser":  # quadratische Platte, darauf der runde Säulenrest
			_r.append([q[0], q[1], 0, 0.36, q[4], q[5], "sockel"])
			_r.append([q[0], q[1], 0.36, q[3], q[4], q[5], "trommel"])
			continue
		if q[6] == "contside":
			q[6] = "hallenwand" if q[1] - q[0] > 3.0 else "rohplatte"
		q[6] = NAME.get(q[6], q[6])
		_r.append(q)
		if q[6] == "hallendecke":
			_dach(q)
	for z: float in [-2.75, 2.05]:  # Feuerschalen auf den beiden Pfeilern in der Mitte
		for q: Array in [[0.3, 2.8, 3.2], [0.5, 3.2, 3.42], [0.64, 3.42, 3.64]]:
			_r.append([-q[0], q[0], q[1], q[2], z - q[0], z + q[0], "topf"])
	var zeilen := PackedStringArray()
	for q: Array in _r:
		var teile := PackedStringArray()
		for w: Variant in q:
			teile.append("\"%s\"" % w if w is String else _zahl(w))
		zeilen.append("[%s]" % ",".join(teile))
	var f := FileAccess.open(Karte.DATEI, FileAccess.WRITE)
	f.store_string(t.left(ab) + ",\n".join(zeilen) + t.substr(ende))
	print("%d Kästen" % zeilen.size())
	quit()


## Balken und darüber der Plattenstapel in Stufen, die man hinauflaufen kann
func _dach(q: Array) -> void:
	var m := Vector2(q[0] + q[1], q[4] + q[5]) * 0.5
	var l: float = (q[1] - q[0]) * 0.5
	var w: float = (q[5] - q[4]) * 0.5
	_r.append([m.x - l - 0.14, m.x + l + 0.14, 2.72, 3.08, m.y - w - 0.12, m.y + w + 0.12, "hallendach", q[7]])
	var weit := w + 0.34
	for k in 5:
		var halb := weit * (1.0 - 0.2 * k / 0.95)
		_r.append([m.x - l - 0.28, m.x + l + 0.28, 3.08 + 0.2 * k, 3.28 + 0.2 * k, m.y - halb, m.y + halb, "hallendach", q[7]])


func _zahl(w: float) -> String:
	var s := "%.3f" % w
	return s.rstrip("0").rstrip(".") if "." in s else s
