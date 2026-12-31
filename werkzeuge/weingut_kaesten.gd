extends SceneTree
## Schreibt die Karte Weingut aus logik/weingut_plan.gd nach daten/karten.json.
## Godot --headless --path . -s werkzeuge/weingut_kaesten.gd

const Plan := preload("res://logik/weingut_plan.gd")


func _init() -> void:
	var zeilen := PackedStringArray()
	var arten := {}
	for q: Array in Plan.kaesten():
		var teile := PackedStringArray()
		for w: Variant in q:
			teile.append("\"%s\"" % w if w is String else _zahl(w))
		zeilen.append("[%s]" % ",".join(teile))
		arten[q[6]] = arten.get(q[6], 0) + 1
	var neu := "\"weingut\":{\"name\":\"Weingut\",\"halbeBreite\":28,\"halbeTiefe\":16.2,\"groesse_m\":[51,31],\"ortungNachSekunden\":38,\"dachOrtungAbMeter\":3.4,\n" \
		+ "\"flaggen\":[[0.12,-12.07,0,37,52],[0.12,12.7,0,38,52],[0.12,0.7,1.95,25,25]],\n" \
		+ "\"starts\":{\"A\":[[-22.9,-2.2],[-22.6,0.6],[-22.4,3.6]],\"B\":[[22.6,2.6],[22.9,0.4],[22.6,-3.4]]},\n\"kaesten\":[" + ",\n".join(zeilen) + "]},\n"
	var t := FileAccess.get_file_as_string(Karte.DATEI)
	var ab := t.find("\"weingut\":")
	var bis := t.find("\"siegerplatz\":{")
	t = t.left(ab if ab >= 0 else bis) + neu + t.substr(bis)
	FileAccess.open(Karte.DATEI, FileAccess.WRITE).store_string(t)
	print("%d Kästen %s" % [zeilen.size(), arten])
	quit()


func _zahl(w: float) -> String:
	var s := "%.3f" % w
	return s.rstrip("0").rstrip(".") if "." in s else s
