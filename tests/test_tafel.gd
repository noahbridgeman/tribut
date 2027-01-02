extends SceneTree
## Übersicht auf Tab: in jedem Modus da, richtige Zeilen, und beim Gast dieselben Zahlen wie beim Gastgeber.
## HOME=<leerer Ordner> Godot --headless --path . -s tests/test_tafel.gd

var _fehler := 0


func pruefe(ok: bool, t: String) -> void:
	print("ok    " if ok else "FALSCH ", t)
	_fehler += int(not ok)


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	await process_frame
	_zaehlen()
	_uebertragen()
	_belegung()
	await _tasten()
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func _kampf(n: int, modus := Regeln.KLASSISCH) -> Duell:
	var d := Duell.new(Karte.lade("rom"), n)
	d.regeln.modus = modus
	d.regeln.ziel = 5
	d.beginne()
	for i in 4000:
		if d.phase == Duell.KAMPF:
			break
		if d.phase == Duell.WAFFENWAHL:
			for s in d.spieler:
				d.waehle_waffe(s.nr, 0)
		d.tick(0.05)
	return d


func _zaehlen() -> void:
	var t: GDScript = load("res://oberflaeche/tafel.gd")
	var d := _kampf(4)
	d.zaehle_tod(1, 2)
	d.zaehle_tod(1, 2)
	d.spieler[0].ertrunken = true
	d.zaehle_tod(0)
	d.spieler[2].schuesse = 8
	d.spieler[2].treffer = 3
	d.spieler[2].schaden = 120.4
	var namen := ["Ajax", "Hektor", "Paris", "Helena"]
	var z: Array = t.zeilen(d, 0, 0, namen)
	pruefe(z.map(func(x: Dictionary) -> String: return x["name"]) == ["Paris", "Ajax"], "nur das eigene Team, wer mehr Kills hat, steht oben")
	pruefe(z[0]["zahlen"] == ["1", "0", "1", "120", "38 %", "0"], "Zahlen %s" % [z[0]["zahlen"]])
	pruefe(z[1]["zahlen"] == ["0", "1", "0", "0", "–", "0"] and z[1]["ich"] and not z[1]["lebt"], "Ertrinken zählt als Tod, aber für niemanden als Kill")
	pruefe(d.spieler[1].tode == 1 and d.spieler[3].kills == 0, "derselbe Tod zählt nur einmal")
	pruefe(t.kd(3, 2) == "1,50" and t.kd(4, 3) == "1,33" and t.kd(5, 0) == "5" and t.kd(4, 2) == "2", "K/D")
	d.regeln.flagge = 1
	pruefe(t.zeilen(d, 0, 0, namen)[0]["zahlen"].size() == 7 and t.spalten(d).size() == 7, "mit Flagge eine Spalte mehr")
	d._neue_serie()
	pruefe(d.spieler[1].tode == 0, "neue Serie beginnt bei null")
	var b := _kampf(Belagerung.PLAETZE, Regeln.BELAGERUNG)
	b.spieler[1].tode = 2
	b.spieler[3].tode = 3
	z = t.zeilen(b, 1, 0, ["Ajax"])
	pruefe(z.size() == 1 and z[0]["zahlen"][1] == "5", "Belagerung: alle Bots in einer Zeile")


func _uebertragen() -> void:
	var h := _kampf(4, Regeln.GUNGAME)
	var g := Duell.new(Karte.lade("rom"), 4)
	g.fuehrt = false
	g.uebernimm(h.als_nachricht())
	h.zaehle_tod(1, 0)
	var n: Dictionary = bytes_to_var(var_to_bytes(h.als_nachricht()))
	pruefe(Duell.nachricht_gut(n), "Nachricht gültig")
	g._setze(Duell.KAMPF, 0.0)
	g.spieler[3].kills = 2  # davon weiß der Gastgeber noch nichts
	g.uebernimm(n)
	pruefe(g.spieler[0].kills == 1 and g.spieler[1].tode == 1 and g.spieler[3].kills == 2, "im Kampf gilt die größere Zahl")
	n["phase"] = Duell.ENDE
	g.uebernimm(n)
	pruefe(g.spieler.all(func(s: Spieler) -> bool: return s.kills == h.spieler[s.nr].kills and s.tode == h.spieler[s.nr].tode), "am Ende genau die des Gastgebers")
	for kaputt: Variant in [5, PackedInt32Array([1]), PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1])]:
		var m := n.duplicate()
		m["zahlen"] = kaputt
		pruefe(not Duell.nachricht_gut(m), "abgewiesen: %s" % [kaputt])
	n.erase("zahlen")
	pruefe(Duell.nachricht_gut(n), "ohne die Zahlen gültig, so schickt es 1.5.4")
	g.uebernimm(n)
	pruefe(g.spieler[1].tode == 1, "und dann bleiben die eigenen")


func _belegung() -> void:
	var klasse: GDScript = load("res://oberflaeche/einstellungen.gd")
	var c := ConfigFile.new()
	c.set_value("tasten", "laden", [KEY_TAB])
	c.set_value("controller", "granate", JOY_BUTTON_BACK)
	c.set_value("controller", "markieren", JOY_BUTTON_DPAD_UP)
	c.save("user://einstellungen.cfg")
	var e: RefCounted = klasse.new()
	e.lade()
	var werte: Array = e.knoepfe.values()
	pruefe(e.tasten["laden"] == [KEY_TAB] and e.tasten["tafel"] == [], "eigene Belegung von Tab bleibt")
	pruefe(e.knoepfe["granate"] == JOY_BUTTON_BACK and werte.all(func(k: int) -> bool: return werte.count(k) == 1), "am Controller auch, kein Knopf doppelt")
	DirAccess.remove_absolute("user://einstellungen.cfg")


func _taste(unten: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_TAB
	e.pressed = unten
	await _schicke(e)


func _knopf(unten: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_BACK
	e.pressed = unten
	await _schicke(e)


func _schicke(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	for i in 3:
		await process_frame


func _tasten() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await m.bereit
	await _taste(true)
	pruefe(not m.tafel.visible, "im Menü kommt sie nicht")
	await _taste(false)
	m.einst.karte = "rom"
	m.einst.bot = "leicht"
	for viert: bool in [false, true]:
		for modus: int in Regeln.MODI:
			m.einst.zu_viert = viert
			m.einst.regeln.modus = modus
			m._starte(m.UEBUNG)
			while m._laedt:
				await process_frame
			await _taste(true)
			var da: bool = m.tafel.visible
			await _taste(false)
			await _knopf(true)
			var pad: bool = m.tafel.visible
			await _knopf(false)
			pruefe(da and pad and not m.tafel.visible, "%s %s: Tab und Controller zeigen sie, losgelassen ist sie weg" % [Regeln.MODI[modus], "zu viert" if viert else "zu zweit"])
	m._pausiere(true)
	await _taste(true)
	pruefe(not m.tafel.visible, "in der Pause nicht")
	await _taste(false)
	m.queue_free()
	await process_frame
