extends SceneTree
## Regeln der Modi, Serien, Kartenwechsel, Arena-Wahl und Übertragung an den Gast.
## Godot --headless --path . -s tests/test_modi.gd

const DT := 1.0 / 60.0
var _fehler := 0


func _init() -> void:
	_klassisch()
	_reverse()
	_random()
	_arena()
	_serie()
	_wechsel()
	_gast()
	_regeln()
	_spielbar()
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)


func _neu(modus: int, f := {}) -> Duell:
	var d := Duell.new(Karte.lade("rom"))
	d.zufall.seed = 5
	d.regeln.modus = modus
	for k: String in f:
		d.regeln.set(k, f[k])
	d.beginne()
	return d


func _bis(d: Duell, phase: int) -> void:
	for i in 3000:
		if d.phase == phase:
			return
		d.tick(DT)
	pruefe(false, "Phase %d nicht erreicht, steht in %d" % [phase, d.phase])


## Spieler nr stirbt
func _kill(d: Duell, nr: int) -> void:
	_bis(d, Duell.KAMPF)
	d.verletze(d.spieler[nr], 500.0)
	d.zaehle_tod(nr)


func _klassisch() -> void:
	var d := _neu(Regeln.KLASSISCH, {"takt": 2})
	_kill(d, 1)
	pruefe(d.phase == Duell.PAUSE, "Takt 2: erster Kill ohne Wahl")
	_kill(d, 1)
	pruefe(d.phase == Duell.WAHL and d.waehler == 1 and d.opfer == 0, "Klassisch: der Getötete wählt für den Killer")
	pruefe(not d.waehle(0, 0) and d.waehle(1, 0) and d.spieler[0].stufen == [1, 0, 0], "Killer wird schwächer")
	d = _neu(Regeln.KLASSISCH, {"unfair": 1})
	_kill(d, 1)
	pruefe(d.waehler == 0 and d.opfer == 1 and d.waehle(0, 2) and d.spieler[1].stufen == [0, 0, 1], "Unfair: der Killer wählt für den Getöteten")
	d = _neu(Regeln.KLASSISCH)
	d.spieler[0].stufen = [5, 5, 5]
	_kill(d, 1)
	pruefe(d.phase == Duell.PAUSE and d.opfer == -1, "alles am Tiefpunkt: keine Wahl")


func _reverse() -> void:
	var d := _neu(Regeln.REVERSE)
	pruefe(d.spieler[0].stufen == [5, 5, 5] and d.spieler[0].max_leben == 36.0, "Reverse startet ganz unten")
	_kill(d, 1)
	pruefe(d.waehler == 1 and d.opfer == 1 and d.waehle(1, 1) and d.spieler[1].stufen == [5, 4, 5], "Reverse: der Getötete wird stärker")
	_bis(d, Duell.KAMPF)
	pruefe(d.spieler[1].max_leben == 49.0, "neues Leben gilt in der nächsten Runde")
	d = _neu(Regeln.REVERSE, {"unfair": 1})
	_kill(d, 1)
	pruefe(d.waehler == 0 and d.opfer == 0, "Reverse unfair: der Killer wird stärker")
	d.spieler[0].stufen = [0, 3, 0]
	pruefe(not d.waehlbar(0) and d.waehlbar(1), "Maximum ist gesperrt")


func _random() -> void:
	var d := _neu(Regeln.RANDOM, {"ziel": 25})
	var gesehen := {}
	for i in 20:
		pruefe(d.spieler[0].stufen == d.spieler[1].stufen and d.spieler[0].waffe == d.spieler[1].waffe, "Random: beide gleich")
		gesehen[str(d.spieler[0].stufen)] = true
		_kill(d, i % 2)
		pruefe(d.phase == Duell.PAUSE, "Random: keine Wahl")
		_bis(d, Duell.COUNTDOWN)
	pruefe(gesehen.size() > 12, "Random würfelt jede Runde neu")


func _arena() -> void:
	var d := _neu(Regeln.ARENA, {"ziel": 25})
	pruefe(d.phase == Duell.WAFFENWAHL and d.freie_waffen(0).size() == 14, "Arena beginnt mit der Waffenwahl")
	pruefe(d.waehle_waffe(0, 3) and not d.waehle_waffe(0, 4) and d.phase == Duell.WAFFENWAHL, "jeder wählt genau einmal")
	pruefe(d.als_nachricht()["a0"] == 3 and not d.waehle_waffe(1, 14) and not d.waehle_waffe(1, -1), "unbekannte Waffen gehen nicht")
	pruefe(d.waehle_waffe(1, 5) and d.phase == Duell.COUNTDOWN, "nach beiden Wahlen geht es los")
	pruefe(d.spieler[0].waffe["id"] == Werte.WAFFEN.keys()[3] and d.spieler[1].waffe["id"] == Werte.WAFFEN.keys()[5], "gewählte Waffen in der Hand")
	_kill(d, 1)
	_bis(d, Duell.WAFFENWAHL)
	pruefe(not d.waehle_waffe(0, 3) and d.waehle_waffe(1, 5), "nur die Waffe des Killers ist verbraucht")
	_bis(d, Duell.COUNTDOWN)  # Zeit läuft ab
	pruefe(d.arena[0] >= 0 and d.arena[0] != 3, "nach Ablauf entscheidet der Zufall unter den freien")
	for i in 13:
		_kill(d, 1)
		_bis(d, Duell.WAFFENWAHL)
		if d.verbraucht[0] == 0:
			break
		d.waehle_waffe(0, Werte.WAFFEN.keys().find(d.freie_waffen(0)[0]))
		d.waehle_waffe(1, 0)
	pruefe(d.freie_waffen(0).size() == 14, "sind alle verbraucht, sind alle wieder frei")


func _serie() -> void:
	var d := _neu(Regeln.KLASSISCH, {"ziel": 1, "serie": 3})
	_kill(d, 1)
	pruefe(d.phase == Duell.ENDE and d.duelle == [1, 0] and not d.serie_vorbei(), "Best of 3 nach einem Sieg offen")
	d.spieler[0].schuesse = 9
	d.beginne()
	_kill(d, 0)
	pruefe(d.duelle == [1, 1] and d.kills == [1, 1] and d.spieler[0].schuesse == 9, "Werte der Serie bleiben")
	d.beginne()
	_kill(d, 0)
	pruefe(d.serie_vorbei() and d.duelle == [1, 2], "Serie entschieden")
	d.beginne()
	pruefe(d.duelle == [0, 0] and d.kills == [0, 0] and d.spieler[0].schuesse == 0, "Revanche beginnt eine neue Serie")


func _wechsel() -> void:
	var d := _neu(Regeln.RANDOM, {"ziel": 25, "wechsel": Regeln.RUNDE})
	pruefe(d.karte.id == "rom", "erste Runde auf der gewählten Karte")
	var folge := []
	for i in 22:
		_kill(d, i % 2)
		_bis(d, Duell.COUNTDOWN)
		folge.append(d.karte.id)
		pruefe(d.spieler[0].ort.x * d.spieler[1].ort.x < 0.0, "Start auf zwei Seiten in " + d.karte.id)
	var erste := {}
	for id: String in folge.slice(0, Karte.alle().size() - 1):
		erste[id] = true
	pruefe(erste.size() == Karte.alle().size() - 1 and not erste.has("rom"), "keine Karte doppelt, bevor alle dran waren %s" % [folge])
	d = _neu(Regeln.RANDOM, {"ziel": 1, "serie": 3, "wechsel": Regeln.DUELL})
	_kill(d, 1)
	pruefe(d.karte.id == "rom", "im Duell bleibt die Karte")
	d.beginne()
	pruefe(d.karte.id != "rom", "nächstes Duell, neue Karte")


## Gast auf eigenem Stand, bekommt jede Phase als Nachricht
func _gast() -> void:
	var h := Duell.new(Karte.lade("rom"))
	var g := Duell.new(Karte.lade("rom"))
	g.fuehrt = false
	h.zu_zweit = true
	h.zufall.seed = 3
	h.regeln.nimm(PackedInt32Array([Regeln.ARENA, 0, 2, 1, 3, Regeln.RUNDE, 0, 1, 1]))
	h.phase_neu.connect(func(_p: int) -> void:
		var n := h.als_nachricht()
		pruefe(Duell.nachricht_gut(n), "Nachricht gültig in Phase %d" % h.phase)
		g.uebernimm(bytes_to_var(var_to_bytes(n))))
	h.beginne()
	for i in 6:
		pruefe(h.phase == Duell.LADEN or (h.runde > 1 and h.phase == Duell.WAFFENWAHL), "wartet auf den Gast, Phase %d" % h.phase)
		if h.phase == Duell.LADEN:
			pruefe(g.neue_karte == h.neue_karte, "Gast kennt die neue Karte")
			g.geladen(1, Karte.lade(g.neue_karte))
			h.geladen(1)
		h.waehle_waffe(0, i)
		h.waehle_waffe(1, i + 3)
		pruefe(h.phase == Duell.COUNTDOWN and g.phase == Duell.COUNTDOWN, "beide im Countdown")
		pruefe(g.karte.id == h.karte.id and g.arena == h.arena and g.regeln.als_liste() == h.regeln.als_liste(), "gleicher Stand")
		for nr in 2:
			pruefe(g.spieler[nr].ort == h.spieler[nr].ort and g.spieler[nr].waffe == h.spieler[nr].waffe and g.spieler[nr].kann_haken() == 0, "gleiche Aufstellung")
		_kill(h, i % 2)
		pruefe(g.punkte == h.punkte and g.duelle == h.duelle and g.verbraucht == h.verbraucht, "gleiche Punkte")
		if h.phase == Duell.ENDE:
			break
		for k in 400:
			h.tick(DT)


func _regeln() -> void:
	var r := Regeln.new()
	pruefe(not r.nimm(PackedInt32Array([1, 2])) and r.modus == 0, "falsche Länge ändert nichts")
	pruefe(r.nimm(PackedInt32Array([99, -4, 900, 0, 4, 7, 5, 5, 5])), "Werte werden begrenzt")
	pruefe(r.als_liste() == PackedInt32Array([3, 0, 25, 1, 5, 2, 1, 1, 1]), "begrenzt auf %s" % [r.als_liste()])


## Bots spielen jeden Modus zu Ende
func _spielbar() -> void:
	for m: int in Regeln.MODI:
		for unfair in 2:
			var d := _neu(m, {"unfair": unfair, "ziel": 4, "wechsel": Regeln.RUNDE})
			var bots := [Bot.new(d, 0, "schwer"), Bot.new(d, 1, "schwer")]
			bots[0].saat(m)
			bots[1].saat(m + 9)
			var t := 0.0
			while d.phase != Duell.ENDE and t < 600.0:
				t += DT
				for b: Bot in bots:
					b.denke(DT)
					b.entscheide(DT)
				d.tick(DT)
			pruefe(d.phase == Duell.ENDE, "%s %d nicht fertig, %s" % [Regeln.MODI[m], unfair, d.punkte])
			print("%s%s: %s in %.0f s, Karte %s" % [Regeln.MODI[m], " unfair" if unfair else "", d.punkte, t, d.karte.name])
