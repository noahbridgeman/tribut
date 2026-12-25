extends SceneTree
## Schreibt Gewölbe, Balken, Fässer und Krüge des Kerkers nach daten/karten.json, damit sie auch Kugeln aufhalten. Alles andere bleibt.
## Maße wie in grafik/orte/zelle.gd. Godot --headless --path . -s werkzeuge/kerker_kaesten.gd

const NEU := ["gewoelbe", "gebaelk", "fass", "amphoren", "kaefig", "jungfrau"]

var _r := []


func _init() -> void:
	for s: float in [-1.0, 1.0]:
		for q: Array in [[8.9, 9.6, 5.5], [8.1, 8.9, 5.85], [6.9, 8.1, 6.1], [5.5, 6.9, 6.3], [3.9, 5.5, 6.5], [2.2, 3.9, 6.65], [0.0, 2.2, 6.78]]:
			_dazu("gewoelbe", 0.0, 26.4, q[2], 7.0, s * q[0], s * q[1])
		_dazu("gebaelk", 0.0, 26.4, 6.02, 6.58, s * 4.42, s * 4.98)
		_dazu("fass", s * 17.45, 0.33, 0.0, 0.95, s * 8.74, s * 9.45)
		_dazu("amphoren", s * 3.43, 0.53, 0.0, 0.78, s * 8.88, s * 9.5)
		_dazu("amphoren", s * 12.61, 0.31, 0.0, 0.73, s * -8.86, s * -9.5)
		_dazu("kaefig", s * -5.7, 0.4, 3.25, 4.75, s * 4.3, s * 5.1)
		_dazu("jungfrau", s * 18.12, 0.62, 0.0, 2.32, s * -8.76, s * -9.5)
		for q: float in [-1.0, 1.0]:
			_dazu("amphoren", s * 25.66, 0.36, 0.0, 0.8, q * 2.5, q * 3.2)
	_dazu("gebaelk", 0.0, 26.4, 6.46, 6.99, -0.28, 0.28)
	for x: float in [-16.6, -12.0, -2.55, 2.55, 12.0, 16.6]:
		var wand := 8.6 if absf(x) > 5.0 else 8.2
		var z := wand - 0.4
		_dazu("gebaelk", x, 0.42, 5.16, 6.12, -wand, wand)
		for s: float in [-1.0, 1.0]:
			_dazu("pfeiler", x, 0.56, 3.5, 3.92, s * (z - 0.44), s * (wand + 0.01))
			_dazu("gebaelk", x, 0.35, 3.92, 5.16, s * (z - 0.35), s * (z + 0.35))
			for k in 4:  # krumme Strebe in Stufen
				var t := (k + 0.5) / 4.0
				var y := 4.1 + 1.32 * t - 0.2 * sin(PI * t)
				var m := z - 0.12 - 2.23 * t
				_dazu("gebaelk", x, 0.28, y - 0.4, y + 0.36, s * (m - 0.28), s * (m + 0.28))
			for k in 3:
				var t := (k + 0.5) / 3.0
				_dazu("gebaelk", x, 0.21, 5.9 + 0.72 * t - 0.15, 5.9 + 0.72 * t + 0.3, s * (2.3 - 2.0 * t - 0.34), s * (2.3 - 2.0 * t + 0.34))
			_dazu("gebaelk", x, 1.0, 5.72, 6.02, s * 4.54, s * 4.86)
	var t := FileAccess.get_file_as_string(Karte.DATEI)
	var alt: Array = JSON.parse_string(t)["karten"]["zelle"]["kaesten"]
	var ab := t.find("\"kaesten\":[", t.find("\"zelle\":")) + 11
	var ende := t.find("]]", ab) + 1
	var zeilen := PackedStringArray()
	for q: Array in alt.filter(func(q: Array) -> bool: return not q[6] in NEU and not (q[6] == "pfeiler" and q[2] == 3.5)) + _r:
		var teile := PackedStringArray()
		for w: Variant in q:
			teile.append("\"%s\"" % w if w is String else _zahl(w))
		zeilen.append("[%s]" % ",".join(teile))
	var f := FileAccess.open(Karte.DATEI, FileAccess.WRITE)
	f.store_string(t.left(ab) + ",\n".join(zeilen) + t.substr(ende))
	print("%d Kästen" % zeilen.size())
	quit()


func _dazu(art: String, x: float, halb: float, y0: float, y1: float, z0: float, z1: float) -> void:
	_r.append([x - halb, x + halb, y0, y1, minf(z0, z1), maxf(z0, z1), art])


func _zahl(w: float) -> String:
	var s := "%.3f" % w
	return s.rstrip("0").rstrip(".") if "." in s else s
