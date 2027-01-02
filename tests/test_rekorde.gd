extends SceneTree
## Bestenlisten: was ein Lauf zählt, wie er gespeichert wird, und die gemeinsame Liste.
## Godot --headless --path . -s tests/test_rekorde.gd [-- <Adresse des Firestore-Nachbaus>, siehe tests/bestenliste.sh]

const DATEI := "user://test_rekorde.json"
var _fehler := 0
var _n := 0


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	DirAccess.remove_absolute(DATEI)
	_belagerung()
	_gungame()
	_speichern()
	_fremdes()
	if OS.get_cmdline_user_args():
		await _gemeinsam(OS.get_cmdline_user_args()[0])
	DirAccess.remove_absolute(DATEI)
	pruefe(_n >= (28 if OS.get_cmdline_user_args() else 14), "kein Abschnitt brach vorher ab (%d)" % _n)
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	_n += 1
	print("ok    " if ok else "FALSCH ", t)
	_fehler += int(not ok)


func _tick(d: Duell, l: Lauf, bis: Callable) -> void:
	for i in 4000:
		if bis.call():
			return
		d.tick(0.05)
		l.nimm(0.05)


func _belagerung() -> void:
	var d := Duell.new(Karte.lade("rom"), Belagerung.PLAETZE)
	d.zufall.seed = 3
	d.regeln.fuer_belagerung()
	d.spieler[2].dabei = true
	var l := Lauf.new(d, "", ["Hektor", "Paris"])
	d.beginne()
	var alle: Array = Werte.WAFFEN.keys()
	d.waehle_waffe(0, alle.find("wolf"))
	d.waehle_waffe(2, alle.find("adler"))
	for welle in 2:
		_tick(d, l, func() -> bool:
			for b in d.im_team(1):
				if b.lebt:
					d.zaehle_tod(b.nr, 0)
			return d.phase == Duell.WAHL)
		d.waehle(0, 0)
		d.waehle(2, 0)
		_tick(d, l, func() -> bool: return d.phase == Duell.KAMPF)
	var vorher := l._zeit
	for i in 100:
		for s in d.im_team(0):
			s.leben = s.max_leben
		d.tick(0.05)
		l.nimm(0.05)
	d.zaehle_tod(0, 1)
	d.zaehle_tod(2, 1)
	var e := l.ergebnis()
	pruefe(d.phase == Duell.ENDE and e["welle"] == 3 and e["brett"] == "b2" and e["waffen"] == ["wolf", "adler"] and e["karte"] == "rom", "Belagerung: Welle, Waffen und Karte stimmen: %s" % [e])
	pruefe(absi(e["zeit"] - roundi(vorher * 1000.0)) <= 100 and e["zeit"] > 5000, "die Zeit zählt bis zum Beginn der letzten Welle, ohne die Wahl")
	pruefe(l.ergebnis().is_empty(), "jeder Lauf zählt nur einmal")
	d.beginne()
	d.waehle_waffe(0, 0)
	d.waehle_waffe(2, 0)
	_tick(d, l, func() -> bool: return d.phase == Duell.KAMPF)
	d.zaehle_tod(0, 1)
	d.zaehle_tod(2, 1)
	pruefe(l.ergebnis().is_empty(), "wer schon in der ersten Welle fällt, kommt in keine Liste")


func _gungame() -> void:
	var d := Duell.new(Karte.lade("rom"))
	d.regeln.modus = Regeln.GUNGAME
	var l := Lauf.new(d, "schwer", ["Hektor"])
	var spiele := func(sieger: int) -> Dictionary:
		d.beginne()
		_tick(d, l, func() -> bool:
			if d.phase == Duell.KAMPF and d.spieler[1 - sieger].lebt and not d.ist_gezaehlt(1 - sieger):
				d.zaehle_tod(1 - sieger, sieger)
			return d.phase == Duell.ENDE)
		return l.ergebnis()
	var e: Dictionary = spiele.call(0)
	pruefe(e["brett"] == "g1_rom_schwer" and e["rang"] == e["zeit"] and e["zeit"] >= 25000 and e["zeit"] < 30000, "Gungame: Zeit bis zum Sieg, im schnellsten Fall %s" % Rekorde.zeit_text(e["zeit"]))
	pruefe((spiele.call(1) as Dictionary).is_empty(), "eine Niederlage zählt nicht")
	d.regeln.flagge = 1
	pruefe((spiele.call(0) as Dictionary).is_empty(), "mit Flagge zählt es nicht")


func _e(name: String, welle: int, zeit: float, namen := []) -> Dictionary:
	return Rekorde.eintrag("b2" if namen else "b1", namen if namen else [name], zeit, welle, "rom", ["wolf"])


func _speichern() -> void:
	var r := Rekorde.new(DATEI)
	var langsam := _e("Hektor", 9, 200.0)
	var schnell := _e("Paris", 9, 180.0)
	var weit := _e("Helena", 12, 400.0)
	var schwach := _e("Hektor", 4, 30.0)
	for e: Dictionary in [langsam, schnell, weit, schwach]:
		r.dazu(e)
	pruefe(r.liste("b1").map(func(e: Dictionary) -> String: return e["namen"][0]) == ["Helena", "Paris", "Hektor"], "erst die Welle, dann die Zeit, jeder Spieler einmal")
	pruefe(r.platz(schnell) == 2 and r.platz(schwach) == 0 and r.bester(schwach)["id"] == langsam["id"], "Platz und eigener Rekord stimmen")
	r.dazu(_e("", 5, 60.0, ["Paris", "Hektor"]), false)
	r.dazu(_e("", 6, 60.0, ["Hektor", "Paris"]), false)
	pruefe(r.liste("b2").size() == 1, "zu zweit ist es egal, wer Gastgeber war")
	r.dazu(_e("Spieler", 3, 20.0))
	var neu := Rekorde.new(DATEI)
	pruefe(neu.liste("b1") == r.liste("b1") and neu.offen == r.offen and neu.offen.size() == 5, "nach dem Neustart ist alles noch da")
	neu.taufe("Aias")
	pruefe(neu.offen[-1]["namen"] == ["Aias"] and neu.liste("b1")[-1]["namen"] == ["Aias"], "ein später gewählter Name gilt auch für Läufe davor")


func _fremdes() -> void:
	var f := FileAccess.open(DATEI, FileAccess.WRITE)
	f.store_string('{"bretter":{"b1":[7,{"id":"ab"},null],"b2":"x"},"offen":{"a":1}}')
	f.close()
	var r := Rekorde.new(DATEI)
	pruefe(r.bretter.is_empty() and r.offen.is_empty(), "eine kaputte Datei stört nicht")
	var gut := _e("Hektor", 9, 200.0)
	var dok := func(e: Dictionary) -> Dictionary: return {"name": "x/" + str(e["id"]), "fields": JSON.parse_string(Bestenliste.als_dokument(e))["fields"]}
	var boese := _e("<b>Hektor</b>", 9, 200.0)
	var lang := _e("Hektor", 9, 200.0)
	lang["welle"] = 100000
	var fremd := _e("Aias", 8, 200.0)
	fremd["waffen"] = ["drache", "wolf"]
	var l := Bestenliste.lies(JSON.stringify({"documents": [dok.call(gut), dok.call(boese), dok.call(lang), dok.call(fremd), {}, 3]}), "b1")
	pruefe(l.size() == 2 and l[0] == gut and l[1]["waffen"] == ["wolf"], "aus dem Netz kommt nur an, was stimmt")
	pruefe(Bestenliste.lies("<html>", "b1").is_empty() and Bestenliste.lies("{}", "b1").is_empty(), "leere und fremde Antworten stören nicht")


func _gemeinsam(wurzel: String) -> void:
	DirAccess.remove_absolute(DATEI)
	var r := Rekorde.new(DATEI)
	var b := Bestenliste.new(r)
	b.wurzel = wurzel
	root.add_child(b)
	var gut := _e("Jürgen", 9, 200.0)
	var paar := _e("", 5, 60.0, ["Paris", "Hektor"])
	var gun := Rekorde.eintrag("g1_rom_mittel", ["Hektor"], 95.0, 0, "rom", [])
	var namenlos := _e("Spieler", 3, 20.0)
	for e: Dictionary in [gut, paar, gun, namenlos]:
		r.dazu(e)
	await b.sende()
	pruefe(r.offen.size() == 1 and r.offen[0]["id"] == namenlos["id"], "gültige Läufe kommen an, der ohne Namen wartet")
	r.offen = [gut]
	await b.sende()
	pruefe(r.offen.is_empty(), "doppelt gesendet schadet nicht")
	var anderer := Rekorde.new("user://gibt_es_nicht.json")
	var c := Bestenliste.new(anderer)
	c.wurzel = wurzel
	root.add_child(c)
	for x: Array in [["b1", gut], ["b2", paar], ["g1_rom_mittel", gun]]:
		await c.hole(x[0])
		pruefe(not c.fehler and anderer.liste(x[0]) == [x[1]], "auf einem anderen Rechner steht der Lauf in %s" % x[0])
	# Was die Regeln ablehnen müssen
	var falsch := {"zu schnell im Gungame": Rekorde.eintrag("g1_rom_mittel", ["Hektor"], 5.0, 0, "rom", []),
		"Welle 500 nach einer Minute": _e("Hektor", 500, 60.0), "Brett gibt es nicht": Rekorde.eintrag("x9", ["Hektor"], 95.0, 9, "rom", ["wolf"]),
		"Karte passt nicht zum Brett": Rekorde.eintrag("g1_hafen_mittel", ["Hektor"], 95.0, 0, "rom", []),
		"Name zu lang": _e("HektorHektorHektor", 9, 200.0), "Zeichen im Namen": _e("<b>", 9, 200.0), "zwei Namen allein": Rekorde.eintrag("b1", ["A", "B"], 200.0, 9, "rom", ["wolf"])}
	var rang := _e("Hektor", 9, 200.0)
	rang["rang"] = -999999999
	falsch["rang passt nicht"] = rang
	for t: String in falsch:
		var e: Dictionary = falsch[t]
		var a := await b._frage("/bretter/%s/laeufe?documentId=%s" % [e["brett"], e["id"]], Bestenliste.als_dokument(e))
		pruefe(a[0] == 403, "abgelehnt: %s (%d)" % [t, a[0]])
	for m: Array in [["ändern", HTTPClient.METHOD_PATCH, Bestenliste.als_dokument(_e("Dieb", 9, 200.0))], ["löschen", HTTPClient.METHOD_DELETE, ""]]:
		var h := HTTPRequest.new()
		root.add_child(h)
		h.request(wurzel + "/bretter/b1/laeufe/" + gut["id"], [], m[1], m[2])
		var a: Array = await h.request_completed
		pruefe(a[1] == 403, "fremde Läufe lassen sich nicht %s (%d)" % [m[0], a[1]])
