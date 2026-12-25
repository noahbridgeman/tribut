extends SceneTree
## Prüft, dass es zu allem, was das Spiel abspielt, auch ein Geräusch gibt.

var _fehler := 0


func _pruefe(ok: bool, was: String) -> void:
	if not ok:
		_fehler += 1
		print("FEHLER: ", was)


func _initialize() -> void:
	await process_frame
	var ton := root.get_node("Ton")
	# Jeder Name, der irgendwo im Code steht
	var suche := RegEx.create_from_string("(?:Ton\\.spiele\\(|_ton(?:_jetzt)?\\(\\w+(?:\\.\\w+)?, )([^\\n]*)")
	var namen := RegEx.create_from_string("\"([a-z_]+)\"")
	var anzahl := 0
	for datei: String in ["res://main.gd", "res://oberflaeche/menue.gd"]:
		for m in suche.search_all(FileAccess.get_file_as_string(datei)):
			for n in namen.search_all(m.get_string(1)):
				var name_ := n.get_string(1)
				if name_ in ["id", "leise", "repetiert", "schuss_", "schritt_"]:
					continue
				anzahl += 1
				_pruefe(ton.kennt(name_), "kein Geräusch für %s" % name_)
	_pruefe(anzahl > 25, "nur %d Namen im Code gefunden" % anzahl)
	for id: String in Werte.WAFFEN:
		var w := Werte.waffe(id)
		if w["nahkampf"]:
			continue
		_pruefe(ton.kennt("schuss_" + id), "kein Schuss für %s" % id)
		var folge: Array = ton.ladefolge(id, w["nachladen"])
		_pruefe(folge.size() >= 2, "kein Nachladen für %s" % id)
		for t: Array in folge:
			_pruefe(ton.kennt(t[1]) and t[0] < w["nachladen"], "Nachladen von %s: %s" % [id, t])
	for stoff: String in ["stein", "holz", "metall", "weich"]:
		_pruefe(ton.kennt(stoff), "kein Einschlag für %s" % stoff)
	var tritte := {}
	for karten_id: String in Karte.alle():
		var k := Karte.lade(karten_id)
		for x in range(-int(k.halb_x), int(k.halb_x) + 1):
			for z in range(-int(k.halb_z), int(k.halb_z) + 1):
				for y: float in [0.0, maxf(0.0, k.hoechste(x, 0.0, z, 4.0))]:
					tritte[k.tritt_bei(Vector3(x, y, z))] = true
	for t: String in tritte:
		_pruefe(ton.kennt("schritt_" + t), "kein Schritt auf %s" % t)
	_pruefe(tritte.size() == 5, "Böden: %s" % [tritte.keys()])
	print("Klang: %d Namen, Böden %s, %d Fehler" % [anzahl, tritte.keys(), _fehler])
	ton.beende()
	quit(1 if _fehler else 0)
