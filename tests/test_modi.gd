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
	_gungame()
	_gungame_gast()
	_serie()
	_wechsel()
	_kartenwahl()
	_kartenwahl_gast()
	_gast()
	_regeln()
	if not OS.has_environment("SCHNELL"):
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
	var werte: Array[Dictionary] = [{}, {}, {}]
	for i in 400:
		d.naechste_runde()
		var s := d.spieler[1]
		pruefe(s.kann_sprinten() and s.kann_springen() and s.kann_rutschen() and s.tempo_wert() >= 0.86, "Random: immer beweglich")
		for r in 3:
			werte[r][s.stufen[r]] = true
	var viel := [0, 0]
	var schritte := {}
	for i in 4000:
		d.naechste_runde()
		var s := d.spieler[0]
		var hp := s.max_leben
		pruefe(hp == s.leben and hp == d.spieler[1].max_leben and (hp <= 100.0 or hp >= 150.0 and hp <= 300.0 and s.stufen[1] == 0), "Random: Leben %d" % hp)
		if hp > 100.0:
			viel[int(s.viel_leben > 200)] += 1
			schritte[s.viel_leben] = true
	pruefe(viel[0] > 320 and viel[0] < 570 and viel[1] > 90 and viel[1] < 240 and schritte.size() == 7, "Random: selten sehr viel Leben %s" % [viel])
	d.spieler[0].viel_leben = 300
	d.aufstellen()
	_bis(d, Duell.KAMPF)
	d.verletze(d.spieler[0], 250.0)
	pruefe(d.spieler[0].lebt and d.spieler[0].leben == 50.0, "300 HP halten 250 Schaden aus")
	for i in roundi(15.0 / DT):
		d.tick(DT)
	pruefe(d.spieler[0].leben == 300.0, "heilt bis 300 HP, nicht nur bis 100")
	var n := d.als_nachricht()
	n["viel"] = 301
	pruefe(not Duell.nachricht_gut(n), "zu viel Leben wird abgelehnt")
	d.regeln.modus = Regeln.KLASSISCH
	d.beginne()
	pruefe(d.spieler[0].max_leben == 100.0, "andere Modi bleiben bei 100 HP")
	pruefe(werte[0].size() == 3 and werte[1].size() == 6 and werte[2].size() == 6, "Random: Tempo, Leben und Waffe bleiben gewürfelt")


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


func _gungame() -> void:
	var l: Array = Werte.LEITER.duplicate()
	var alle: Array = Werte.WAFFEN.keys()
	l.sort()
	alle.sort()
	pruefe(l == alle, "jede Waffe genau einmal auf der Leiter")
	var d := _neu(Regeln.GUNGAME, {"ziel": 3})
	pruefe(d.ziel == 14 and d.spieler[0].waffe["id"] == "wolf" and d.spieler[1].waffe["id"] == "wolf" and d.spieler[0].granaten == 0, "beide beginnen mit dem Wolf, ohne Granate")
	_kill(d, 1)
	d.zaehle_tod(1)
	d.tick(DT)
	pruefe(d.phase == Duell.KAMPF and d.punkte == [1, 0], "Kampf läuft weiter, doppelte Meldung zählt nicht %s" % [d.punkte])
	pruefe(d.spieler[0].waffe["id"] == "luchs" and d.spieler[0].munition == 30 and not d.spieler[1].lebt, "Killer hat sofort die nächste Waffe")
	var ort := d.spieler[0].ort
	for i in 125:
		d.tick(DT)
	pruefe(d.spieler[1].lebt and d.runde == 2 and d.spieler[1].leben == 100.0 and d.spieler[1].waffe["id"] == "wolf" and d.spieler[1].granaten == 0, "Toter kommt wieder")
	pruefe(d.spieler[0].ort.distance_to(ort) < 0.5 and d.spieler[1].ort.distance_to(ort) > 11.0, "Killer bleibt stehen, der andere kommt weit weg wieder")
	d._triff(d.spieler[0], d.spieler[1], 500.0, false)
	pruefe(d.spieler[1].lebt, "kurz geschützt")
	d.spieler[1].will_feuern = true
	d.tick(DT)
	d.spieler[1].will_feuern = false
	for i in 30:
		d.tick(DT)
	pruefe(d.spieler[1].schutz <= 0.0, "wer schießt, verliert den Schutz")
	d._triff(d.spieler[0], d.spieler[1], 500.0, false)
	d.verletze(d.spieler[0], 500.0)
	pruefe(d.punkte == [2, 1], "beide zugleich tot, beide zählen %s" % [d.punkte])
	for i in 130:
		d.tick(DT)
	pruefe(d.spieler[0].lebt and d.spieler[1].lebt and d.runde == 3 and d.spieler[0].ort.distance_to(d.spieler[1].ort) > 11.0, "beide kommen getrennt wieder")
	for s in d.spieler:
		s.schutz = 0.0
	d._triff(d.spieler[1], d.spieler[0], 500.0, false, true)
	pruefe(d.punkte == [1, 1], "Faust: der Getötete fällt zurück, der Killer bleibt %s" % [d.punkte])
	for i in 130:
		d.tick(DT)
	pruefe(d.spieler[0].waffe["id"] == "luchs", "alte Waffe wieder in der Hand")
	d.spieler[1].ertrunken = true
	d.verletze(d.spieler[1], 9999.0)
	pruefe(d.punkte == [1, 0] and d.phase == Duell.KAMPF, "Ertrinken wirft zurück und bringt dem anderen nichts")
	for i in 130:
		d.tick(DT)
	d.punkte = [13, 13]
	d._rueste()
	pruefe(d.spieler[0].waffe["id"] == "marder", "zuletzt der Dolch")
	d.spieler[0].schutz = 0.0
	d.verletze(d.spieler[0], 500.0)
	pruefe(d.phase == Duell.ENDE and d.sieger == 1 and d.punkte == [13, 14] and d.duelle == [0, 1], "wer mit der letzten Waffe tötet, gewinnt")
	d.beginne()
	pruefe(d.punkte == [0, 0] and d.spieler[1].waffe["id"] == "wolf", "Revanche beginnt von vorn")
	# Mitten in der Salve und im Flug eines Geschosses wechselt die Waffe ohne Reste
	_bis(d, Duell.KAMPF)
	d.punkte = [12, 10]
	d._rueste()
	d._schiesse_ab(d.spieler[0], Werte.PFANNE, 0.3)
	d.spieler[0].messer = 0
	d._schiesse_ab(d.spieler[1], Werte.BOLZEN, 0.3)
	d.verletze(d.spieler[1], 500.0)
	d.tick(DT)
	pruefe(d.spieler[0].messer == 1 and d.geschosse.all(func(g: Geschoss) -> bool: return g.nr == 1), "alte Pfanne ist weg, das Messer da")
	d = _neu(Regeln.GUNGAME)
	_bis(d, Duell.KAMPF)
	for x: float in [-20.0, -9.0, 3.0, 20.0]:  # der Überlebende bleibt, wie er ist
		d.punkte = [3, 3]
		d._rueste()
		var a := d.spieler[0]
		a.ort = Vector3(x, 0, 0)
		a.tempo = Vector3.ZERO
		a.leben = 40.0
		a.treffer_t = -9.0
		a.munition = 5
		d.spieler[1].faust = true  # die Waffe bleibt, also auch die Munition
		d.verletze(d.spieler[1], 500.0)
		var da := a.ort
		d._belebe()
		pruefe(a.ort == da and a.leben == 40.0 and a.munition == 5 and d.spieler[1].lebt, "Überlebender unverändert")
	for id: String in Karte.alle():
		_wiederkommen(id)


## Wer stirbt, kommt an vielen verschiedenen Stellen wieder, nie nah am Gegner und fast nie in dessen Blick
func _wiederkommen(id: String) -> void:
	var d := Duell.new(Karte.lade(id))
	d.zufall.seed = 7
	d.regeln.modus = Regeln.GUNGAME
	d.beginne()
	_bis(d, Duell.KAMPF)
	var k := d.karte
	var netz := Wegenetz.von(k)
	var orte: Array[Vector3] = []
	var gesehen := 0
	var nah := INF
	var laengste := 0
	const ANZAHL := 60
	for i in ANZAHL:
		var a := d.spieler[i % 2]
		var b := d.spieler[1 - i % 2]
		d.punkte = [0, 0]
		if netz.plaetze:  # der Überlebende steht jedes Mal woanders
			a.ort = netz.plaetze[d.zufall.randi() % netz.plaetze.size()]
		a.tempo = Vector3.ZERO
		b.schutz = 0.0
		d.verletze(b, 500.0)
		var t := Time.get_ticks_usec()
		d._belebe()
		laengste = maxi(laengste, Time.get_ticks_usec() - t)
		d._wieder = 0.0
		pruefe(b.lebt and k.hoechste(b.ort.x, b.ort.y + 0.05, b.ort.z, 1.8) < 0.0 and not k.abgrund(b.ort.x, b.ort.y, b.ort.z), "%s: kein Platz bei %s" % [id, b.ort])
		pruefe(k.einheiten or netz.verbunden(b.ort, a.ort) and netz.verbunden(a.ort, b.ort), "%s: kein Weg von %s" % [id, b.ort])
		nah = minf(nah, b.ort.distance_to(a.ort))
		gesehen += int(k.frei(a.auge(), b.ort + Vector3(0, 1.65, 0)))
		if not k.einheiten:
			pruefe(orte.size() < 2 or b.ort.distance_to(orte[-2]) > 3.0, "%s: zweimal hintereinander bei %s" % [id, b.ort])
		orte.append(b.ort)
	var verschieden := {}
	for o in orte:
		verschieden[o.snapped(Vector3.ONE)] = true
	pruefe(nah > (8.0 if k.einheiten else 10.0), "%s: nur %.1f m vom Gegner" % [id, nah])
	if not k.einheiten:
		pruefe(verschieden.size() >= 12, "%s: nur %d Plätze" % [id, verschieden.size()])
		pruefe(gesehen <= ANZAHL / 10, "%s: %d-mal im Blick" % [id, gesehen])
	print("%-11s Wiederkommen: %d Plätze, %d verschiedene bei %d, nächster %.1f m, im Blick %d, längstes %.1f ms" % [id, netz.plaetze.size(), verschieden.size(), ANZAHL, nah, gesehen, laengste / 1000.0])


## Der Gast sieht dasselbe Gungame wie der Gastgeber, auch wenn eine Nachricht doppelt kommt
func _gungame_gast() -> void:
	var h := Duell.new(Karte.lade("rom"))
	var g := Duell.new(Karte.lade("rom"))
	g.fuehrt = false
	h.regeln.modus = Regeln.GUNGAME
	h.spieler[1].fern = true
	g.spieler[0].fern = true
	var schicke := func(_x: Variant) -> void:
		var n := h.als_nachricht()
		pruefe(Duell.nachricht_gut(n), "Nachricht gültig")
		for i in 2:
			g.uebernimm(bytes_to_var(var_to_bytes(n)))
	h.phase_neu.connect(schicke)
	h.abschuss.connect(schicke)
	h.wieder_da.connect(schicke)
	h.beginne()
	var i := 0
	while h.phase != Duell.ENDE and i < 60:
		_bis(h, Duell.KAMPF)
		var nr := int(i % 3 == 0)
		for d: Duell in [h, g]:
			d.spieler[nr].faust = i % 5 == 4
			d.verletze(d.spieler[nr], 500.0)
		if nr == 1:
			h.zaehle_tod(1)
		for k in 130:
			h.tick(DT)
			g.tick(DT)
		pruefe(h.phase == g.phase and h.punkte == g.punkte and h.runde == g.runde and h.kills == g.kills, "gleicher Stand %s %s" % [h.punkte, g.punkte])
		if h.phase == Duell.KAMPF:
			for k in 2:
				pruefe(g.spieler[k].lebt and h.spieler[k].lebt and g.spieler[k].waffe == h.spieler[k].waffe, "gleiche Waffen")
			pruefe(h.spieler[nr].ort.distance_to(g.spieler[nr].ort) < 0.1 and is_equal_approx(h.spieler[nr].yaw, g.spieler[nr].yaw), "gleicher Platz und Blick")
		i += 1
	pruefe(h.phase == Duell.ENDE and h.sieger == 1 and g.sieger == 1, "Gast sieht das Ende")
	var n := h.als_nachricht()
	n["o0"] = Vector3(NAN, 0, 0)
	pruefe(not Duell.nachricht_gut(n), "Unsinn als Ort wird abgelehnt")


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
	for id: String in folge.slice(0, Karte.angebot().size() - 1):
		erste[id] = true
	pruefe(erste.size() == Karte.angebot().size() - 1 and not erste.has("rom") and folge.all(func(id: String) -> bool: return id in Karte.angebot()), "keine Karte doppelt, bevor alle dran waren %s" % [folge])
	d = _neu(Regeln.RANDOM, {"ziel": 1, "serie": 3, "wechsel": Regeln.DUELL})
	_kill(d, 1)
	pruefe(d.karte.id == "rom", "im Duell bleibt die Karte")
	d.beginne()
	pruefe(d.karte.id != "rom", "nächstes Duell, neue Karte")


## Beide wählen, das Los entscheidet, Gespieltes fällt weg, bis alle Karten dran waren
func _kartenwahl() -> void:
	var alle := Karte.alle()
	var n := Karte.angebot().size()
	var d := _neu(Regeln.RANDOM, {"ziel": 1, "wechsel": Regeln.KARTENWAHL})
	pruefe(d.phase == Duell.KARTENWAHL and d.freie_karten().size() == n, "beginnt mit der Kartenwahl")
	var ruht: Array = range(alle.size()).filter(func(k: int) -> bool: return not alle[k] in Karte.angebot())
	pruefe(not d.waehle_karte(0, -1) and not d.waehle_karte(0, alle.size()) and ruht.all(func(k: int) -> bool: return not d.waehle_karte(0, k)), "falsche und ruhende Karten gehen nicht")
	var folge := []
	for i in n:
		if i < n - 1:
			pruefe(d.phase == Duell.KARTENWAHL, "Duell %d: Kartenwahl" % i)
			for id: String in folge:
				pruefe(not d.waehle_karte(0, alle.find(id)), "gespielte Karte ist weg")
			var frei := d.freie_karten()
			pruefe(d.waehle_karte(0, frei[0]) and d.stimmen[1] in frei, "der Bot wählt mit")
			pruefe(not d.waehle_karte(0, frei[0]), "nur eine Stimme")
		pruefe(d.phase == Duell.KARTENLOS and alle.find(d.neue_karte) in d.stimmen, "das Los trifft eine der beiden")
		if i == n - 1:
			pruefe(d.stimmen[0] == d.stimmen[1], "letzte Karte ohne Wahl")
		var soll := d.neue_karte
		_kill(d, 1)
		pruefe(d.karte.id == soll and d.phase == Duell.ENDE and not soll in folge, "gespielt wird die geloste Karte, keine doppelt")
		folge.append(soll)
		d.beginne()
	pruefe(folge.size() == n and d.phase == Duell.KARTENWAHL and d.freie_karten().size() == n, "danach sind alle wieder da")
	_bis(d, Duell.KARTENLOS)  # niemand wählt
	pruefe(d.karte_frei(d.stimmen[0]) and d.karte_frei(d.stimmen[1]), "nach Ablauf der Zeit wird irgendeine genommen")
	# Der Bot kennt die geloste Karte, obwohl die Runde nicht weiterzählt
	d = _neu(Regeln.RANDOM, {"ziel": 1, "wechsel": Regeln.KARTENWAHL})
	var bot := Bot.new(d, 1)
	bot.denke(0.016)
	d.waehle_karte(0, d.freie_karten()[3])
	_bis(d, Duell.KAMPF)
	bot.denke(0.016)
	pruefe(bot.netz == Wegenetz.von(d.karte), "Bot nimmt die Wege der gelosten Karte")
	d = _neu(Regeln.RANDOM, {"ziel": 1, "wechsel": Regeln.KARTENWAHL})
	# Das Los ist fair
	var erste := 0
	for i in 400:
		d.gespielt = 0
		d._beginne_kartenwahl()
		d.stimmen = [-1, d.freie_karten()[1]]
		d.waehle_karte(0, d.freie_karten()[0])
		erste += int(d.neue_karte == alle[d.stimmen[0]])
	pruefe(erste > 150 and erste < 250, "Los ist ungleich: %d von 400" % erste)
	# In einer Serie wird vor jedem Duell gewählt, nicht vor jeder Runde
	d = _neu(Regeln.RANDOM, {"ziel": 2, "serie": 3, "wechsel": Regeln.KARTENWAHL})
	d.waehle_karte(0, d.freie_karten()[0])
	_kill(d, 1)
	var hier := d.karte.id
	_kill(d, 1)
	pruefe(d.phase == Duell.ENDE and d.karte.id == hier and d.gespielt == 1 << alle.find(hier), "im Duell bleibt die Karte")
	d.beginne()
	pruefe(d.phase == Duell.KARTENWAHL and d.duelle == [1, 0], "nächstes Duell der Serie, neue Wahl")


func _kartenwahl_gast() -> void:
	var h := Duell.new(Karte.lade("rom"))
	var g := Duell.new(Karte.lade("rom"))
	g.fuehrt = false
	g.laedt_selbst = false
	h.zu_zweit = true
	h.zufall.seed = 8
	h.regeln.ziel = 1
	h.regeln.wechsel = Regeln.KARTENWAHL
	h.phase_neu.connect(func(_p: int) -> void:
		var n := h.als_nachricht()
		pruefe(Duell.nachricht_gut(n), "Nachricht gültig in Phase %d" % h.phase)
		g.uebernimm(bytes_to_var(var_to_bytes(n))))
	h.beginne()
	for i in 2:
		pruefe(g.phase == Duell.KARTENWAHL and g.freie_karten() == h.freie_karten() and g.freie_karten().size() == Karte.angebot().size() - i, "Gast sieht dieselbe Auswahl")
		var frei := h.freie_karten()
		pruefe(not g.waehle_karte(1, frei[0]), "der Gast entscheidet nichts selbst")
		pruefe(h.waehle_karte(1, frei[1]) and h.phase == Duell.KARTENWAHL and h.waehle_karte(0, frei[2]), "beide wählen")
		pruefe(g.phase == Duell.KARTENLOS and g.stimmen == h.stimmen and g.neue_karte == h.neue_karte, "Gast sieht dasselbe Los")
		_bis(h, Duell.LADEN)
		pruefe(g.phase == Duell.LADEN and g.neue_karte == h.neue_karte, "Gast lädt die geloste Karte")
		g.geladen(1, Karte.lade(g.neue_karte))
		h.geladen(1)
		_kill(h, 1)
		pruefe(h.phase == Duell.ENDE and g.gespielt == h.gespielt, "Gast weiß, was gespielt ist")
		h.beginne()
	var n := h.als_nachricht()
	n["weg"] = -1
	pruefe(not Duell.nachricht_gut(n), "falsche Bits abgelehnt")
	n = h.als_nachricht()
	n["phase"] = Duell.KARTENLOS
	pruefe(not Duell.nachricht_gut(n), "Los ohne Stimmen abgelehnt")


## Gast auf eigenem Stand, bekommt jede Phase als Nachricht
func _gast() -> void:
	var h := Duell.new(Karte.lade("rom"))
	var g := Duell.new(Karte.lade("rom"))
	g.fuehrt = false
	h.zu_zweit = true
	h.zufall.seed = 3
	h.regeln.nimm(PackedInt32Array([Regeln.ARENA, 0, 2, 1, 3, Regeln.RUNDE, 0, 1, 1, 1]))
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
	pruefe(r.nimm(PackedInt32Array([99, -4, 900, 0, 4, 7, 5, 5, 5, 5])), "Werte werden begrenzt")
	pruefe(r.als_liste() == PackedInt32Array([5, 0, 25, 1, 5, 3, 1, 1, 1, 1]), "begrenzt auf %s" % [r.als_liste()])


## Bots spielen jeden Modus zu Ende
func _spielbar() -> void:
	for m: int in Regeln.MODI:
		if m == Regeln.BELAGERUNG:  # siehe test_belagerung.gd
			continue
		for unfair in 2:
			var d := _neu(m, {"unfair": unfair, "ziel": 4, "wechsel": Regeln.RUNDE})
			var bots := [Bot.new(d, 0, "schwer"), Bot.new(d, 1, "schwer")]
			bots[0].saat(m)
			bots[1].saat(m + 9)
			var t := 0.0
			while d.phase != Duell.ENDE and t < (1800.0 if m == Regeln.GUNGAME else 600.0):
				t += DT
				for b: Bot in bots:
					b.denke(DT)
					b.entscheide(DT)
				d.tick(DT)
			pruefe(d.phase == Duell.ENDE, "%s %d nicht fertig, %s" % [Regeln.MODI[m], unfair, d.punkte])
			print("%s%s: %s in %.0f s, Karte %s" % [Regeln.MODI[m], " unfair" if unfair else "", d.punkte, t, d.karte.name])
