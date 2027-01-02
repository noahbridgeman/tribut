extends SceneTree
## Belagerung: Ablauf der Wellen, Aufstieg, Übertragung an den Gast, und ob Bots an den Tasten sie auf jeder Karte spielen können.
## Godot --headless --path . -s tests/test_belagerung.gd [-- regeln | abstand [Karte …] | spiel [Karte …]]
## Zum Ausbalancieren: LAEUFE=8 STAERKE=mittel ZWEI=1 davor, dann mit spiel und einer Karte.

const DT := 1.0 / 60.0
var _fehler := 0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "regeln":
		_ablauf()
		_zu_zweit()
		_bosse()
		_gast()
	if a.is_empty() or a[0] == "abstand":
		for id: String in (a.slice(1) if a.size() > 1 else PackedStringArray(Karte.angebot())):
			_abstand(id, false)
			_abstand(id, true)
	if a.is_empty() or a[0] == "spiel":
		for id: String in (a.slice(1) if a.size() > 1 else PackedStringArray(Karte.angebot())):
			_spiele(id)
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	print("ok    " if ok else "FALSCH ", t)
	_fehler += int(not ok)


func _neu(zwei: bool, karte := "rom", saat := 3, waffe := true) -> Duell:
	var d := Duell.new(Karte.lade(karte), Belagerung.PLAETZE)
	d.zufall.seed = saat
	d.regeln.fuer_belagerung()
	d.spieler[2].dabei = zwei
	d.beginne()
	for nr in [0, 2] if waffe and zwei else [0] if waffe else []:
		d.waehle_waffe(nr, Werte.WAFFEN.keys().find("wolf"))
	return d


func _bis(d: Duell, p: int) -> void:
	for i in 2000:
		if d.phase == p:
			return
		d.tick(0.05)


## Alle Bots dieser Welle fallen durch s, sobald sie da sind
func _raeume(d: Duell, s := 0, dabei := Callable()) -> int:
	var n := 0
	for i in 20000:
		if d.phase != Duell.KAMPF:
			break
		if dabei:
			dabei.call()
		for b in d.im_team(1):
			if b.lebt:
				n += 1
				d.zaehle_tod(b.nr, s)
		d.tick(0.05)
	return n


func _ablauf() -> void:
	var d := _neu(false, "rom", 3, false)
	var s := d.spieler[0]
	var alle: Array = Werte.WAFFEN.keys()
	pruefe(d.phase == Duell.WAFFENWAHL and d.freie_waffen(0).size() == alle.size() and not d.waehle_waffe(1, 0) and not d.waehle_waffe(2, 0), "zuerst wählt man frei seine Waffe, Bots und leere Plätze nicht")
	pruefe(d.waehle_waffe(0, alle.find("hirsch")) and d.phase == Duell.COUNTDOWN, "allein geht es danach gleich los")
	pruefe(s.stufen == Belagerung.START and s.waffe["id"] == "hirsch" and s.lebt, "man hat die gewählte Waffe, %d HP" % s.max_leben)
	pruefe(d.im_team(1).all(func(b: Spieler) -> bool: return not b.lebt) and not d.spieler[2].lebt, "zu Beginn ist niemand da, der zweite Platz ist leer")
	pruefe(d.freund(0) == null and d.feinde(1).size() == 1 and d.feinde(1)[0] == s, "allein gibt es keinen Mitspieler")
	_bis(d, Duell.KAMPF)
	var orte := []
	var meiste := [0]
	d.kommt.connect(func(_nr: int, o: Vector3, _r: int) -> void:
		orte.append(o.distance_to(s.ort))
		meiste[0] = maxi(meiste[0], d.uebrig() - d.rest))
	for i in 400:
		s.leben = s.max_leben
		d.tick(0.05)
	pruefe(meiste[0] == 1 and orte.min() > Belagerung.NIE, "erste Welle: ein Gegner, %.1f m entfernt" % orte.min())
	var b := d.spieler[1]
	pruefe(b.stufen == [0, 0, 0] and b.max_leben == Werte.LEBEN and not b.waffe["nahkampf"], "er ist ein gewöhnlicher Bot mit %d HP und %s" % [b.max_leben, b.waffe["name"]])
	pruefe(d.runde == 1 and _raeume(d) == 1 and d.phase == Duell.WAHL, "nach dem letzten kommt die Wahl")
	pruefe(d.waehlt(0) and not d.waehlt(1) and not d.waehlt(2) and d.besser() and not d.waehle(0, Werte.WAFFE) and d.waehle(0, Werte.LEBENSPUNKTE) and s.stufen == [3, 2, 0], "Leben und Tempo steigen, die Waffe nicht")
	_bis(d, Duell.KAMPF)
	pruefe(d.runde == 2 and s.waffe["id"] == "hirsch" and d.rest == 2, "zweite Welle mit derselben Waffe")
	d.zaehle_tod(0, 1)
	pruefe(d.phase == Duell.ENDE and d.sieger == 1 and d.serie_vorbei(), "fällt der Einzige, ist es vorbei")
	d.beginne()
	pruefe(d.runde == 1 and s.stufen == Belagerung.START and d.duelle == [0, 0] and d.phase == Duell.WAFFENWAHL, "nochmal geht es von vorn los, auch mit der Waffenwahl")
	d.waehle_waffe(0, 0)
	var zahlen := []
	meiste[0] = 0
	while d.phase != Duell.ENDE and d.runde < 20:
		_bis(d, Duell.KAMPF)
		zahlen.append(_raeume(d, 0, func() -> void: meiste[0] = maxi(meiste[0], d.uebrig() - d.rest)))
		if d.phase == Duell.WAHL:
			d.waehle(0, range(3).filter(d.waehlbar)[0])
		_bis(d, Duell.COUNTDOWN)
	pruefe(zahlen == range(1, 20) and d.runde == 20, "jede Welle einer mehr, ohne Ende: %s" % [zahlen])
	pruefe(s.stufen == [0, 0, 0] and meiste[0] <= Belagerung.ZUGLEICH, "ganz oben gibt es nichts mehr zu wählen, es geht trotzdem weiter")


func _zu_zweit() -> void:
	var d := _neu(true, "rom", 3, false)
	pruefe(d.waehle_waffe(0, 0) and d.phase == Duell.WAFFENWAHL and d.waehle_waffe(2, 5) and d.phase == Duell.COUNTDOWN, "zu zweit wählen beide ihre Waffe")
	_bis(d, Duell.KAMPF)
	pruefe(d.rest == 2, "zu zweit beginnt es mit zwei Gegnern")
	pruefe(d.freund(0) == d.spieler[2] and d.spieler[2].lebt and d.spieler[0].ort.distance_to(d.spieler[2].ort) > 0.6, "zu zweit stehen beide nebeneinander")
	d.zaehle_tod(2, 1)
	pruefe(d.phase == Duell.KAMPF, "fällt einer, kämpft der andere weiter")
	_raeume(d)
	pruefe(d.phase == Duell.WAHL and d.waehlt(0) and d.waehlt(2) and not d.waehlt(1), "danach wählen beide, auch der Gefallene")
	pruefe(d.waehle(2, 1) and d.phase == Duell.WAHL and not d.waehle(2, 0) and not d.waehle(1, 0) and d.spieler[2].stufen == Belagerung.START, "wer gewählt hat, wartet auf den anderen")
	pruefe(d.waehle(0, 0) and d.phase == Duell.ENTHUELLT and d.spieler[0].stufen == [2, 3, 0] and d.spieler[2].stufen == [3, 2, 0], "jeder bekommt nur sein eigenes Upgrade")
	_bis(d, Duell.KAMPF)
	pruefe(d.spieler[2].lebt, "in der nächsten Welle ist er wieder da")
	pruefe(d.spieler[0].max_leben == Werte.LEBEN_STUFEN[3] and d.spieler[2].max_leben == Werte.LEBEN_STUFEN[2], "und kämpft damit: %d und %d HP" % [d.spieler[0].max_leben, d.spieler[2].max_leben])
	_raeume(d, 2)
	d.waehle(2, 0)
	for i in 400:
		if d.phase != Duell.WAHL:
			break
		d.tick(0.05)
	pruefe(d.phase == Duell.ENTHUELLT and d.spieler[2].stufen == [2, 2, 0] and d.spieler[0].stufen[0] + d.spieler[0].stufen[1] == 4, "wer nicht wählt, bekommt nach der Zeit eins zugelost")
	_bis(d, Duell.KAMPF)
	_raeume(d)
	d.spieler[0].stufen = [0, 0, 0]
	pruefe(not d.waehlt(0) and d.waehle(2, 0) and d.phase == Duell.ENTHUELLT, "wer schon ganz oben ist, hält niemanden auf")


## Springt zur Welle w und wartet, bis ihr Erster da ist
func _welle(d: Duell, w: int) -> Spieler:
	d.runde = w - 1
	d.naechste_runde()
	_bis(d, Duell.KAMPF)
	while d.rest == Belagerung.anzahl(w, d.spieler[2].dabei):
		d.tick(0.05)
	return d.spieler[1]


func _bosse() -> void:
	var d := _neu(false)
	var da := []
	var leben := []
	for w in range(1, 21):
		var b := _welle(d, w)
		if b.boss:
			da.append([w, b.boss])
			leben.append(b.max_leben)
			pruefe(d.boss() == b and b.leben == b.max_leben and b.waffe["id"] == Belagerung.boss(w)["waffe"], "Welle %d: %s mit %d HP" % [w, b.boss, b.max_leben])
	pruefe(da == [[5, "minotaurus"], [10, "murmillo"], [15, "medusa"], [20, "minotaurus"]] and leben[3] > leben[0] * 1.4, "jede fünfte Welle führt einer an, der Reihe nach, und sie werden stärker")
	pruefe(_welle(_neu(true), 5).max_leben > leben[0] * 1.4, "zu zweit hält er mehr aus")
	var b := _welle(d, 5)
	d.verletze(b, 100.0)
	for i in 200:
		d.spieler[0].leben = d.spieler[0].max_leben
		d.tick(0.05)
	pruefe(b.leben == b.max_leben - 100.0, "er heilt nicht")
	var oben := b.ort + Vector3(5, Werte.HOEHE + 0.1, 0)
	pruefe(b.getroffen(oben, Vector3.LEFT, 9.0).get("kopf", false) and d.spieler[3].getroffen(d.spieler[3].ort + Vector3(5, Werte.HOEHE + 0.1, 0), Vector3.LEFT, 9.0).is_empty(), "er ist größer, auch zu treffen")
	b = _welle(d, 5)
	d.zaehle_tod(b.nr, 0)
	while d.rest == 4:
		d.tick(0.05)
	pruefe(b.lebt and b.boss == "" and b.max_leben == Werte.LEBEN and b.groesse == 1.0 and b.waffe == Werte.waffe(b.waffe["id"]) and d.boss() == null, "auf seinen Platz kommt danach ein gewöhnlicher Bot")


func _gast() -> void:
	var h := _neu(true)
	var g := Duell.new(h.karte, Belagerung.PLAETZE)
	g.fuehrt = false
	g.spieler[2].dabei = true
	var gut := [true]
	var schicke := func(_p: int) -> void:
		var p := h.als_nachricht()
		gut[0] = gut[0] and Duell.nachricht_gut(p)
		g.uebernimm(p)
	schicke.call(0)
	h.phase_neu.connect(schicke)
	h.kommt.connect(func(nr: int, o: Vector3, r: int) -> void: g.kommt_dazu(nr, o, r))
	h.gefallen.connect(func(nr: int) -> void: g.zaehle_tod(nr, h.killer))
	var bosse := 0
	var verschieden := false
	for w in 6:
		_bis(h, Duell.KAMPF)
		for i in 80:
			h.tick(0.05)
		var gleich := func(a: Spieler, b: Spieler) -> bool: return not a.lebt and not b.lebt or a.lebt == b.lebt and a.waffe["id"] == b.waffe["id"] and a.max_leben == b.max_leben and a.stufen == b.stufen and a.boss == b.boss and a.groesse == b.groesse and a.waffe["schaden"] == b.waffe["schaden"]
		bosse += int(g.boss() != null)
		if not range(h.spieler.size()).all(func(i: int) -> bool: return gleich.call(h.spieler[i], g.spieler[i])) or g.uebrig() != h.uebrig():
			pruefe(false, "Welle %d beim Gast anders" % h.runde)
		_raeume(h)
		h.waehle(0, w % 2)
		h.waehle(2, int(w >= 3))  # dann ist sein Tempo schon ganz oben
		verschieden = verschieden or h.spieler[0].stufen != h.spieler[2].stufen
	pruefe(verschieden and range(3).all(func(i: int) -> bool: return g.spieler[i].stufen == h.spieler[i].stufen and g.reihen[i] == h.reihen[i]), "auch beim Gast hat jeder seine eigenen Stufen")
	pruefe(gut[0] and bosse == 1 and g.runde == h.runde and g.punkte == h.punkte, "der Gast sieht dieselben Wellen, Waffen, Stufen und denselben Boss")
	for w in [26, 27, 120]:  # so weit kommt kaum jemand, hängen bleiben darf der Gast trotzdem nicht
		h.runde = w - 1
		for d: Duell in [h, g]:
			d.kills[0] = 249
			d.spieler[0].kills = 249
			d.spieler[2].kills = 0
		h.naechste_runde()
		_bis(h, Duell.KAMPF)
		_raeume(h)
		pruefe(Duell.nachricht_gut(h.als_nachricht()), "Welle %d geschafft: Der Gast nimmt die Nachricht an" % w)
		pruefe(g.runde == w and g.punkte == h.punkte and g.phase == h.phase and g.kills == h.kills and g.spieler[0].kills == h.spieler[0].kills and h.kills[0] == 249 + Belagerung.anzahl(w, true), "und hat denselben Stand, %d Kills" % g.spieler[0].kills)
	var p := h.als_nachricht()
	p["n"] = 4
	pruefe(not Duell.nachricht_gut(p), "eine Nachricht mit falscher Größe fällt durch")


## Die Verteidiger stehen irgendwo und schauen irgendwohin: Wie nah kommt ein Bot dazu, und ist er im Rücken oder zu sehen?
func _abstand(id: String, zwei: bool) -> void:
	var d := _neu(zwei, id, 5)
	var z := RandomNumberGenerator.new()
	z.seed = 9
	var netz := Wegenetz.von(d.karte)
	var weiten := []
	var hinten := 0
	var sicht := 0
	while weiten.size() < 200:
		var wir := d.im_team(0)
		for s in wir:
			s.ort = netz.punkte[z.randi() % netz.punkte.size()]
			s.yaw = z.randf_range(-PI, PI)
		if not wir.all(func(s: Spieler) -> bool: return s.ort.y < d.karte.dach_ab and netz.verbunden(s.ort, d.spieler[0].ort)):
			continue
		var p := d._horden_ort()
		weiten.append(wir.map(func(s: Spieler) -> float: return s.ort.distance_to(p)).min())
		hinten += int(wir.any(func(s: Spieler) -> bool: return s.ort.distance_to(p) < Belagerung.WEIT and s.blick().dot(s.ort.direction_to(p)) < 0.0))
		sicht += int(wir.any(func(s: Spieler) -> bool: return d.karte.frei(s.auge(), p + Vector3(0, 1.4, 0))))
	weiten.sort()
	var grenze := Belagerung.NIE - (2.0 if zwei else 0.0)  # stehen zwei weit auseinander, ist auf kleinen Karten nicht überall Platz
	pruefe(weiten[0] >= grenze and hinten <= 20 and sicht <= 6, "%-12s zu %s: Bots kommen ab %.1f m dazu, meist %.1f m, von 200 unter %d m im Rücken %d, zu sehen %d" % [id, "zweit" if zwei else "allein", weiten[0], weiten[100], Belagerung.WEIT, hinten, sicht])


func _spiele(id: String) -> void:
	var laeufe := int(OS.get_environment("LAEUFE")) if OS.has_environment("LAEUFE") else 1
	var wie := OS.get_environment("STAERKE") if OS.has_environment("STAERKE") else "schwer"
	var zwei := OS.has_environment("ZWEI")
	var wellen := []
	var dauer := []
	var laengste := 0.0
	var hinaus := 0
	var t0 := Time.get_ticks_msec()
	var bilder := 0
	for lauf in laeufe:
		var d := _neu(zwei, id, lauf + 1, false)
		var bots: Array[Bot] = []
		for s in d.spieler:
			if s.dabei:
				bots.append(Bot.new(d, s.nr, wie))
				bots[-1].saat(lauf * 20 + s.nr)
		var t := 0.0
		while d.phase != Duell.ENDE and t < 1500.0:
			t += DT
			bilder += 1
			for b in bots:
				b.denke(DT)
				b.entscheide(DT)
			d.tick(DT)
			if d.phase == Duell.KAMPF:
				laengste = maxf(laengste, d.uhr)
				for s in d.spieler:
					hinaus += int(s.lebt and (absf(s.ort.x) > d.karte.halb_x + 0.01 or absf(s.ort.z) > d.karte.halb_z + 0.01 or not s.ort.is_finite()))
		wellen.append(d.runde)
		dauer.append(roundi(t / d.runde))
		if d.phase != Duell.ENDE:
			pruefe(false, "%s: nach %d s noch in Welle %d, %d übrig" % [id, t, d.runde, d.uebrig()])
	pruefe(hinaus == 0 and laengste < 300.0, "%-12s Welle %s, %s s je Welle, längste %d s, %.2f ms je Bild" % [id, wellen, dauer, laengste, float(Time.get_ticks_msec() - t0) / bilder])
