extends SceneTree
## Schreibt die Häuser der Toskana aus logik/toskana_plan.gd nach daten/karten.json. Mauern, Hecken, Karren und Kisten bleiben, wie sie sind.
## Godot --headless --path . -s werkzeuge/toskana_kaesten.gd

const Plan := preload("res://logik/toskana_plan.gd")
const BLEIBT := ["mauer", "luft", "hecke", "wagen", "crate"]


func _init() -> void:
	var t := FileAccess.get_file_as_string(Karte.DATEI)
	var alt: Array = JSON.parse_string(t)["karten"]["toskana"]["kaesten"]
	var ab := t.find("\"kaesten\":[", t.find("\"toskana\":")) + 11
	var ende := t.find("]]", ab) + 1
	var zeilen := PackedStringArray()
	for q: Array in alt.filter(func(q: Array) -> bool: return q[6] in BLEIBT and not (q[6] == "wagen" and q[3] > 2.0)) + Plan.kaesten():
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
