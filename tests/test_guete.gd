extends SceneTree
## Grafikstufen: Vorlagen, Prüfung fremder Werte, Speichern. HOME=<leerer Ordner> TESTHEIM=1 Godot --headless --path . -s tests/test_guete.gd

var fehler := 0


func soll(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
		print("FALSCH: ", was)


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	for v: String in Guete.VORLAGEN:
		var w: Dictionary = Guete.VORLAGEN[v][1]
		soll(w.keys() == Guete.FELDER.keys() or w.size() == Guete.FELDER.size(), "Vorlage %s nennt jedes Feld" % v)
		for f: String in Guete.FELDER:
			soll(Guete.FELDER[f][1].has(w.get(f)), "Vorlage %s, %s ist ein wählbarer Wert" % [v, f])
		soll(Guete.vorlage(w.duplicate()) == v, "Vorlage %s wird erkannt" % v)
	soll(Guete.VORLAGEN.has(Guete.vorschlag()), "Vorschlag ist eine Vorlage")
	for q: Array in [["", false, "hoch"], ["Apple M2 Pro", false, "hoch"], ["Apple M4", false, "mittel"], ["Intel(R) UHD Graphics", false, "sparsam"],
			["NVIDIA GeForce RTX 3060", true, "hoch"], ["AMD Radeon RX 6700 XT", true, "hoch"], ["NVIDIA GeForce GTX 1060", true, "mittel"]]:
		soll(Guete.vorschlag_fuer(q[0], q[1]) == q[2], "Vorschlag für %s" % q[0])
	soll(Guete.FELDER["hochrechnen"][1].has(2) == (OS.get_name() == "macOS"), "MetalFX nur auf dem Mac")
	var g := Guete.pruefe({"schatten": 99, "kanten": "4", "skala": 50, "quatsch": 1, "luft": null}, "mittel")
	var m: Dictionary = Guete.VORLAGEN["mittel"][1]
	soll(g["schatten"] == m["schatten"] and g["kanten"] == m["kanten"] and g["luft"] == m["luft"], "falsche Werte fallen auf die Vorlage zurück")
	soll(g["skala"] == 50 and not g.has("quatsch"), "gültige Werte bleiben, unbekannte Felder nicht")
	soll(Guete.vorlage(g) == "", "eigene Mischung ist keine Vorlage")
	Guete.stelle(g, root)
	soll(Guete.wert("skala") == 50, "ohne Grafikkarte merkt sich Guete die Werte trotzdem")
	if OS.has_environment("TESTHEIM"):
		var e: Variant = load("res://oberflaeche/einstellungen.gd").new()
		var f: Variant = load("res://oberflaeche/einstellungen.gd").new()
		e.grafik = Guete.VORLAGEN["ultra"][1].duplicate()
		e.grafik["schein"] = 0
		e.look = 0
		e.speichere()
		f.lade()
		soll(f.grafik == e.grafik, "Grafikwerte überstehen das Speichern")
		soll(f.look == 0, "Look übersteht das Speichern")
	print("OK: alle Prüfungen bestanden" if fehler == 0 else "%d Fehler" % fehler)
	quit(1 if fehler else 0)
