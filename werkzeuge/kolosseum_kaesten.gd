extends SceneTree
## Schreibt die hohe Arenamauer und den Koloss des Kolosseums nach daten/karten.json. Alles andere bleibt.
## Maße wie in grafik/orte/kolosseum.gd. Godot --headless --path . -s werkzeuge/kolosseum_kaesten.gd

const MAUER := 6.0
const FIGUR := [  # Bronzefigur auf dem Sockel: Beine, Rumpf, Kopf, Schwertarm, Klinge, Schild
	[-0.75, 0.6, 5.2, 7.6, -0.85, 0.85, "brunnenfigur"],
	[-0.6, 0.55, 7.6, 10.4, -0.95, 0.95, "brunnenfigur"],
	[-0.6, 0.6, 10.4, 11.55, -0.5, 0.5, "brunnenfigur"],
	[-0.38, 0.38, 9.6, 12.0, -1.75, -0.95, "brunnenfigur"],
	[-0.3, 0.3, 12.0, 14.0, -1.52, -1.36, "brunnenfigur"],
	[-1.5, 0.8, 7.5, 10.2, 0.95, 1.7, "brunnenfigur"]]


func _init() -> void:
	var t := FileAccess.get_file_as_string(Karte.DATEI)
	var alt: Array = JSON.parse_string(t)["karten"]["kolosseum"]["kaesten"]
	var ab := t.find("\"kaesten\":[", t.find("\"kolosseum\":")) + 11
	var ende := t.find("]]", ab) + 1
	var zeilen := PackedStringArray()
	for q: Array in alt.filter(func(q: Array) -> bool: return q[6] != "brunnenfigur") + FIGUR:
		if q[6] == "amauer":
			q[3] = MAUER
		elif q[6] == "luft":
			q[2] = MAUER
		var teile := PackedStringArray()
		for w: Variant in q:
			teile.append("\"%s\"" % w if w is String else _zahl(w))
		zeilen.append("[%s]" % ",".join(teile))
	var f := FileAccess.open(Karte.DATEI, FileAccess.WRITE)
	f.store_string(t.left(ab) + ",\n".join(zeilen) + t.substr(ende))
	print("%d Kästen" % zeilen.size())
	quit()


func _zahl(w: float) -> String:
	var s := "%.3f" % w
	return s.rstrip("0").rstrip(".") if "." in s else s
