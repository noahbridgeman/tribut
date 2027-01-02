class_name Duell
extends RefCounted
## Regeln, Bewegung und Waffen. Kennt weder Grafik noch Netz und läuft auch ohne Bild.
## Der Gastgeber führt die Partie (fuehrt = true): Phasen, Punkte, Runden.
## Jeder Rechner bewegt seinen eigenen Spieler und rechnet seine eigenen Treffer aus.
## Zu viert spielen die Nummern 0 und 2 gegen 1 und 3. Punkte, Stufen, Duelle und Kills gehören dem Team (0 oder 1),
## Waffe, Platz und Stimme jedem Spieler. Zu zweit ist beides dasselbe.

signal phase_neu(phase: int)
signal schuss(nr: int, enden: Array)
signal treffer(von_nr: int, an_nr: int, schaden: float, kopf: bool)
signal tod(nr: int)
signal laedt(nr: int)
signal leer(nr: int)
signal sprung(nr: int)
signal klettern(nr: int)
signal landung(nr: int, wucht: float)
signal schritt(nr: int)
signal rutscht(nr: int)
signal stich(nr: int, trifft: bool)
signal schlag(nr: int, trifft: bool)  # mit der Faust
signal wurf(g: Geschoss)
## art siehe Geschoss: STECKT, FLEISCH, KNALL oder WEG (aufgehoben)
signal geschoss_ende(g: Geschoss, art: int, normale: Vector3)
signal abprall(g: Geschoss)
## Die Deckung von nr hat ein Messer, einen Bolzen oder eine Pfanne abgewehrt. Kugeln stehen als Art 3 in schuss.
signal geblockt(nr: int, ort: Vector3, normale: Vector3)
signal pfanne_da(nr: int)  # von selbst zurück
signal platsch(nr: int, stark: bool)
## nr = Nummer in Karte.attrappen, von_nr = wer sie zerschossen hat
signal bricht(nr: int, von_nr: int)
signal haken_los(nr: int)
signal haken_fest(nr: int)
## Zu viert: nr ist gefallen, sein Mitspieler kämpft weiter
signal gefallen(nr: int)
## Gungame: nr ist gestorben, der Kampf läuft weiter. Danach kommen alle Toten zusammen wieder.
signal abschuss(nr: int)
signal wieder_da(wer: Array)

## Gungame: nr hat die Flagge erobert, die nächste steht schon woanders. Der Kampf läuft weiter.
signal flagge_geholt(nr: int)
## Belagerung: Ein Bot kommt dazu, rest = so viele stehen danach noch aus
signal kommt(nr: int, ort: Vector3, rest: int)
## Flagge: Der Gastgeber meldet, wer sie gerade erobert und wie weit. Siehe flaggen_stand und flaggen_wer.
signal flagge_neu(stand: float, wer: int)

enum { NIEMAND = -1, BEIDE = 2 }
enum { WARTEN, COUNTDOWN, KAMPF, PAUSE, ENDE, WAHL, ENTHUELLT, WAFFENWAHL, LADEN, KARTENWAHL, KARTENLOS }

const SCHRITT := 1.0 / 120.0
const MEISTE_RUNDEN := 9999  # in der Belagerung ist das auch der Punktestand
const MEISTE_KILLS := 99999  # eine lange Belagerung hat schon in Welle 22 über 250
const MEISTE_ZAHL := 99999  # für die Übersicht

var karte: Karte
var spieler: Array[Spieler] = []
## Bots, die auf diesem Rechner für fehlende Mitspieler einspringen
var helfer: Array[int] = []
var fuehrt := true
var phase := WARTEN
var uhr := 0.0
var runde := 0
var punkte := [0, 0]
var seite := 0
var plaetze := [0, 0]
var sieger := -1
var regeln := Regeln.new()
var ziel: int:
	get: return Werte.LEITER.size() if regeln.modus == Regeln.GUNGAME else regeln.ziel
	set(v): regeln.ziel = v
## Serie: gewonnene Duelle und alle Kills
var duelle := [0, 0]
var kills := [0, 0]
## Arena: gewählte Waffe (Nummer in Werte.WAFFEN, -1 = noch keine) und je Spieler die verbrauchten als Bits
var arena := [-1, -1]
var verbraucht := [0, 0]
## Karte der nächsten Runde. Solange sie lädt, steht das Spiel in der Phase LADEN.
var neue_karte := ""
## Kartenwahl: Stimme je Spieler (Nummer in Karte.alle(), -1 = noch keine) und die schon gespielten Karten als Bits
var stimmen := [-1, -1]
var gespielt := 0
var _laedt := [false, false]
var _partien := 0
## Wer den letzten Kill gemacht hat
var killer := -1
## Wer zuletzt gefallen ist
var letzter := -1
var _stapel: Array = []
## false: main lädt die Karte samt Bild und meldet sich mit geladen()
var laedt_selbst := true
## Auch eine Karte, die schon da ist, geht einmal durch LADEN: Im Menü stand sie nur als Bild, aufgewärmt ist sie nicht.
var kalt := false
## Online wartet jedes Duell am Anfang, bis beide die Karte haben
var zu_zweit := false
## Je Waffen-Stufe, welche der möglichen Waffen in diesem Duell gilt
var auswahl: Array[int] = [0, 0, 0, 0, 0, 0]
## tribut-Wahl: wer wählt, wen es trifft (jemand aus dem Team, die Stufe ändert sich für beide) und welche Reihe es wurde
var waehler := -1
var opfer := -1
var reihe := -1
## Belagerung: Jeder Verteidiger wählt gleichzeitig und nur für sich. Seine Reihe, -1 = noch keine. Sie gilt erst, wenn aufgedeckt wird.
var reihen := []
var geschosse: Array[Geschoss] = []
var _geschoss_nr := 0
## Belagerung: runde ist die Welle, rest sind die Bots, die noch kommen
var rest := 0
var _naechster := 0.0
var _boss_kommt := false  # er ist der Erste seiner Welle
## Gungame: punkte ist hier die Stufe auf Werte.LEITER, jedes Wiederkommen beginnt eine neue Runde ohne Pause
var _wieder := 0.0  # Zeit, bis die Toten wiederkommen
var _wieder_orte: Array[Vector3] = []
var _zuletzt_orte := []  # je Spieler, wo er zuletzt wiederkam
var _gezaehlt := []  # wessen Tod in dieser Runde schon zählt
var _ruestet := false  # eine Stufe hat sich geändert, die Waffe wechselt am Ende des Schritts
var _ortung_ab := 0.0
## Rauch- und Dampfwolken: [Ort, Alter, Radius, Dauer]
var wolken: Array[Array] = []
var _dampf_nr := -1
## Flagge dieser Runde: Platz in Karte.flaggen, -1 = keine
var flaggen_platz := -1
var flagge: Vector3:
	get: return karte.flaggen[flaggen_platz] if flaggen_platz >= 0 and flaggen_platz < karte.flaggen.size() else Vector3.INF
var flaggen_stand := 0.0  # 1 = Team 0 hat sie erobert, -1 = Team 1
var flaggen_wer := NIEMAND  # welches Team allein bei ihr steht, BEIDE = umkämpft
var flagge_ab := 0.0  # ab diesem Stand der Uhr ist sie frei
var flagge_dauer := 1.0  # und bis sie erobert ist
var _flagge_t := 0.0
var durch_flagge := false  # die Runde endete mit der Flagge, nicht mit einem Kill
var zufall := RandomNumberGenerator.new()


func _init(k: Karte, anzahl := 2) -> void:
	karte = k
	for nr in anzahl:
		spieler.append(Spieler.new(nr))
		_wieder_orte.append(Vector3.ZERO)
		if anzahl == Belagerung.PLAETZE:
			spieler[nr].dabei = nr % 2 == 1 or nr == 0  # den zweiten Verteidiger meldet main
			if nr != 0:
				helfer.append(nr)
	arena = _je(-1)
	verbraucht = _je(0)
	stimmen = _je(-1)
	plaetze = _je(0)
	reihen = _je(-1)
	_laedt = _je(false)
	_gezaehlt = _je(false)
	_zuletzt_orte = _je([])
	zufall.randomize()


## Liste mit einem Eintrag je Spieler
func _je(wert: Variant) -> Array:
	var l := []
	l.resize(spieler.size())
	l.fill(wert)
	return l


static func team(nr: int) -> int:
	return nr % 2


func zu_viert() -> bool:
	return spieler.size() > 2


func belagerung() -> bool:
	return spieler.size() == Belagerung.PLAETZE


func im_team(t: int) -> Array[Spieler]:
	return spieler.filter(func(s: Spieler) -> bool: return s.nr % 2 == t and s.dabei)


func feinde(nr: int) -> Array[Spieler]:
	return im_team(1 - nr % 2)


## Der Mitspieler oder null
func freund(nr: int) -> Spieler:
	if belagerung():
		return spieler[2 - nr] if nr in [0, 2] and spieler[2].dabei else null
	return spieler[(nr + 2) % 4] if zu_viert() else null


## Der Gegner von nr, der diesem Ort am nächsten ist
func feind_bei(nr: int, ort: Vector3) -> Spieler:
	var best: Spieler = null
	for f in feinde(nr):
		if best == null or f.lebt and not best.lebt or f.lebt == best.lebt and f.brust().distance_squared_to(ort) < best.brust().distance_squared_to(ort):
			best = f
	return best


## Der vorderste Gegner auf dieser Linie: { wen, t, kopf } oder leer. Mitspieler sind für Schüsse Luft.
func _trifft_wen(s: Spieler, o: Vector3, d: Vector3, weit: float, dick := 0.0) -> Dictionary:
	var best := {}
	for f in spieler:
		if f.nr % 2 == s.nr % 2 or not f.greifbar():
			continue
		var m := f.getroffen(o, d, float(best["t"]) if best else weit, dick)
		if m:
			m["wen"] = f
			best = m
	return best


## Auf welche Stelle der Karte zeigt dieser Spieler gerade? INF, wenn er in den Himmel schaut. Spieler zählen nicht, es geht durch sie hindurch.
func zeigt_auf(s: Spieler) -> Vector3:
	var t: float = karte.strahl(s.auge(), s.blick(), Werte.ZEICHEN_WEIT)["t"]
	return s.auge() + s.blick() * t if t < Werte.ZEICHEN_WEIT else Vector3.INF


## Startet eine Serie oder, wenn sie noch offen ist, ihr nächstes Duell.
func beginne() -> void:
	if sieger < 0 or serie_vorbei():
		_neue_serie()
	_partien += 1
	punkte = [0, 0]
	runde = 0
	sieger = -1
	verbraucht = _je(0)
	seite = zufall.randi() % 2
	_lose_waffen()
	var st := Werte.TIEFSTE if regeln.modus == Regeln.REVERSE else 0
	for s in spieler:
		s.stufen = [st, st, st]
		if belagerung():
			s.stufen = Belagerung.START.duplicate()
	naechste_runde()


func _neue_serie() -> void:
	duelle = [0, 0]
	kills = [0, 0]
	for s in spieler:
		s.schuesse = 0
		s.treffer = 0
		s.koepfe = 0
		s.schaden = 0.0
		s.kills = 0
		s.tode = 0
		s.flaggen = 0


func serie_vorbei() -> bool:
	return maxi(duelle[0], duelle[1]) >= regeln.noetig()


func _lose_waffen() -> void:
	for i in 6:
		auswahl[i] = zufall.randi() % (Werte.WAFFEN_STUFEN[i] as Array).size() if regeln.gemischt else 0


func waffe_der_stufe(stufe: int) -> String:
	var l: Array = Werte.WAFFEN_STUFEN[stufe]
	return l[clampi(auswahl[stufe], 0, l.size() - 1)]


func naechste_runde() -> void:
	runde += 1
	waehler = -1
	opfer = -1
	reihe = -1
	reihen = _je(-1)
	if not belagerung() or runde == 1:  # dort gilt die gewählte Waffe für alle Wellen
		arena = _je(-1)
	seite = 1 - seite
	plaetze = [zufall.randi() % 3, zufall.randi() % 3]
	for nr in range(2, spieler.size()):  # Mitspieler stehen nebeneinander, nie ineinander
		plaetze.append((plaetze[nr - 2] + 1 + zufall.randi() % 2) % 3)
	var viel := 0
	if regeln.modus == Regeln.RANDOM:
		var wurf: Array[int] = [zufall.randi() % (Werte.RANDOM_TEMPO + 1), zufall.randi() % 6, zufall.randi() % 6]
		viel = _viel_leben()
		if viel:
			wurf[Werte.LEBENSPUNKTE] = 0
		_lose_waffen()
		for s in spieler:
			s.stufen = wurf.duplicate()
	for s in spieler:
		s.viel_leben = viel
	if regeln.wechsel == Regeln.KARTENWAHL and runde == 1:
		_beginne_kartenwahl()
		return
	if (regeln.wechsel == Regeln.RUNDE and runde > 1) or (regeln.wechsel != Regeln.NIE and runde == 1 and _partien > 1):
		neue_karte = ziehe_karte()
	_lade_neue_karte()


func _lade_neue_karte() -> void:
	if neue_karte == "":
		neue_karte = karte.id
	if neue_karte == karte.id and not kalt and not (zu_zweit and runde == 1):
		_stelle_bereit()
		return
	kalt = false
	_laedt = _je(false)
	for s in spieler:
		_laedt[s.nr] = s.nr == 0 or zu_zweit and not s.nr in helfer
	_setze(LADEN, 0.0)
	if laedt_selbst:
		geladen(0, Karte.lade(neue_karte))


## Random: meistens 0, dann gilt die gewürfelte Stufe
func _viel_leben() -> int:
	var x := zufall.randf()
	for z: Array in Werte.RANDOM_LEBEN:
		if x < z[0]:
			return zufall.randi_range(int(z[1]) / 25, int(z[2]) / 25) * 25
		x -= z[0]
	return 0


## Aus einem gemischten Stapel: Keine Karte kommt wieder, bevor alle dran waren.
func ziehe_karte() -> String:
	if _stapel.is_empty():
		_stapel = Karte.angebot().filter(func(id: String) -> bool: return id != karte.id)
		for i in range(_stapel.size() - 1, 0, -1):
			var j := zufall.randi() % (i + 1)
			var x: String = _stapel[i]
			_stapel[i] = _stapel[j]
			_stapel[j] = x
	return _stapel.pop_back()


# Kartenwahl

func karte_frei(k: int) -> bool:
	var alle := Karte.alle()
	return k >= 0 and k < alle.size() and alle[k] in Karte.angebot() and not (gespielt >> k & 1)


func freie_karten() -> Array:
	return range(Karte.alle().size()).filter(karte_frei)


func _beginne_kartenwahl() -> void:
	stimmen = _je(-1)
	if freie_karten().is_empty():  # alle waren dran, es geht von vorn los
		gespielt = 0
	var frei := freie_karten()
	if frei.size() == 1:
		stimmen = _je(frei[0])
		_lose_karte()
		return
	_setze(KARTENWAHL, Werte.KARTENWAHL)


## Jeder wählt einmal. Nur der Gastgeber entscheidet. Ein Bot wählt, sobald sein Gegner gewählt hat.
func waehle_karte(nr: int, k: int) -> bool:
	if not fuehrt or phase != KARTENWAHL or stimmen[nr] >= 0 or not karte_frei(k):
		return false
	stimmen[nr] = k
	for i in spieler.size():
		if stimmen[i] < 0 and (not zu_zweit or i in helfer):
			stimmen[i] = _irgendeine_karte()
	if stimmen.min() >= 0:
		_lose_karte()
	return true


func _irgendeine_karte() -> int:
	var frei := freie_karten()
	return frei[zufall.randi() % frei.size()]


func _lose_karte() -> void:
	neue_karte = Karte.alle()[stimmen[zufall.randi() % stimmen.size()]]
	_setze(KARTENLOS, los_dauer())


func los_dauer() -> float:
	return Werte.KARTENLOS_KURZ if stimmen.min() == stimmen.max() else Werte.KARTENLOS


## Dieser Rechner (k gesetzt) oder der andere hat die neue Karte fertig.
func geladen(nr: int, k: Karte = null) -> void:
	if k:
		karte = k
	if not fuehrt or phase != LADEN:
		return
	_laedt[nr] = false
	if not true in _laedt:
		_stelle_bereit()


## Nie zweimal nacheinander derselbe Platz
func _waehle_flagge() -> void:
	var l := range(karte.flaggen.size() if regeln.mit_flagge() else 0)
	if l.size() > 1:
		l.erase(flaggen_platz)
	if phase == KAMPF:  # sie darf niemandem auf die Füße fallen
		l = l.filter(func(i: int) -> bool: return spieler.all(func(s: Spieler) -> bool: return s.ort.distance_to(karte.flaggen[i]) > Werte.FLAGGE_FREI))
		if l.is_empty():
			return
		if spieler.all(func(s: Spieler) -> bool: return s.lebt):  # niemand startet neu, also dorthin, wo beide am ehesten gleich weit hinhaben
			var schief := func(i: int) -> float:
				var weit := [INF, INF]
				for s in spieler:
					weit[s.nr % 2] = minf(weit[s.nr % 2], s.ort.distance_to(karte.flaggen[i]))
				return absf(weit[0] - weit[1])
			l.sort_custom(func(a: int, b: int) -> bool: return schief.call(a) < schief.call(b))
			l.resize(1)
	flaggen_platz = l[zufall.randi() % l.size()] if l else -1


func _stelle_bereit() -> void:
	_waehle_flagge()
	aufstellen()
	if regeln.modus == Regeln.ARENA or belagerung() and runde == 1:
		_setze(WAFFENWAHL, Werte.WAFFENWAHL)
	else:
		_setze(COUNTDOWN, Werte.COUNTDOWN)


func waffe_frei(nr: int, w: int) -> bool:
	return w >= 0 and w < Werte.WAFFEN.size() and not (regeln.verbraucht and verbraucht[nr] >> w & 1)


func freie_waffen(nr: int) -> Array:
	var alle: Array = Werte.WAFFEN.keys()
	return alle.filter(func(id: String) -> bool: return waffe_frei(nr, alle.find(id)))


## Muss dieser Platz noch eine Waffe wählen? In der Belagerung wählen nur die Verteidiger.
func waehlt_waffe(nr: int) -> bool:
	return phase == WAFFENWAHL and arena[nr] < 0 and spieler[nr].dabei and not (belagerung() and nr % 2 == 1)


## Arena und Belagerung: Der Kampf beginnt, sobald alle gewählt haben. Nur der Gastgeber entscheidet.
func waehle_waffe(nr: int, w: int) -> bool:
	if not fuehrt or not waehlt_waffe(nr) or not waffe_frei(nr, w):
		return false
	arena[nr] = w
	if not range(spieler.size()).any(waehlt_waffe):
		aufstellen()
		_setze(COUNTDOWN, Werte.COUNTDOWN)
	return true


## Der ganze Stand der Partie als Nachricht. Der Gast übernimmt ihn mit uebernimm().
func als_nachricht() -> Dictionary:
	var w := 0
	for v in auswahl:
		w = w * 3 + v
	var alle := Karte.alle()
	var p := {"n": spieler.size(), "karte": alle.find(neue_karte if phase in [LADEN, KARTENLOS] else karte.id), "regeln": regeln.als_liste(), "d0": duelle[0], "d1": duelle[1], "g0": kills[0], "g1": kills[1],
		"killer": killer, "letzter": letzter, "nass": 0, "faust": 0, "weg": gespielt,
		"phase": phase, "uhr": uhr, "runde": runde, "seite": seite, "k0": punkte[0], "k1": punkte[1],
		"sieger": sieger, "viel": spieler[0].viel_leben, "auswahl": w, "waehler": waehler, "opfer": opfer, "reihe": reihe, "flagge": flaggen_platz, "durch": int(durch_flagge), "rest": rest}
	for i in spieler.size():
		p["s%d" % i] = (spieler[i].stufen[0] * 6 + spieler[i].stufen[1]) * 6 + spieler[i].stufen[2]
		p["r%d" % i] = reihen[i]
		p["a%d" % i] = arena[i]
		p["v%d" % i] = verbraucht[i]
		p["t%d" % i] = stimmen[i]
		p["p%d" % i] = plaetze[i]
		p["o%d" % i] = _wieder_orte[i]
		p["nass"] |= int(spieler[i].ertrunken) << i
		p["faust"] |= int(spieler[i].faust) << i
	var z := PackedInt32Array()
	for s in spieler:
		z.append_array([s.kills, s.tode, s.flaggen])
	p["zahlen"] = z
	return p


## Prüft eine Nachricht von als_nachricht(), bevor sie ins Spiel kommt.
static func nachricht_gut(p: Dictionary) -> bool:
	if not p.get("n") is int or not p["n"] in [2, 4, Belagerung.PLAETZE]:
		return false
	var wer: int = p["n"]
	var n := Werte.WAFFEN.size()
	var m := Karte.alle().size()
	var GRENZEN := {"phase": [0, KARTENLOS], "runde": [0, MEISTE_RUNDEN], "seite": [0, 1], "k0": [0, MEISTE_RUNDEN if wer == Belagerung.PLAETZE else 25], "k1": [0, 25], "sieger": [-1, 1],
		"viel": [0, Werte.LEBEN_MAX], "auswahl": [0, 728], "waehler": [-1, wer - 1], "opfer": [-1, wer - 1], "reihe": [-1, 2], "karte": [0, m - 1], "weg": [0, (1 << m) - 1],
		"d0": [0, 3], "d1": [0, 3], "g0": [0, MEISTE_KILLS], "g1": [0, MEISTE_KILLS], "nass": [0, (1 << wer) - 1], "faust": [0, (1 << wer) - 1], "killer": [-1, wer - 1], "letzter": [-1, wer - 1], "flagge": [-1, 9], "durch": [0, 1], "rest": [0, Belagerung.MEISTE]}
	for i in wer:
		GRENZEN["p%d" % i] = [0, 2]
		GRENZEN["s%d" % i] = [0, 215]
		GRENZEN["r%d" % i] = [-1, 1]  # die Waffe steigt dort nicht
		GRENZEN["a%d" % i] = [-1, n - 1]
		GRENZEN["v%d" % i] = [0, (1 << n) - 1]
		GRENZEN["t%d" % i] = [-1, m - 1]
	var z: Variant = p.get("zahlen")
	if not z is PackedInt32Array or z.size() != wer * 3 or Array(z).any(func(x: int) -> bool: return x < 0 or x > MEISTE_ZAHL):
		return false
	for k: String in GRENZEN:
		if not p.get(k) is int or p[k] < GRENZEN[k][0] or p[k] > GRENZEN[k][1]:
			return false
	if p["phase"] in [WAHL, ENTHUELLT] and p["opfer"] < 0 or p["phase"] == ENTHUELLT and p["reihe"] < 0 and wer != Belagerung.PLAETZE:
		return false
	for i in wer:
		if p["phase"] == KARTENLOS and p["t%d" % i] < 0:
			return false
		var o: Variant = p.get("o%d" % i)
		if not o is Vector3 or not (o as Vector3).is_finite():
			return false
	return p.get("uhr") is float and is_finite(p["uhr"]) and p.get("regeln") is PackedInt32Array and p["regeln"].size() == Regeln.FELDER.size() and (p["regeln"][0] == Regeln.BELAGERUNG) == (wer == Belagerung.PLAETZE)


func uebernimm(p: Dictionary) -> void:
	if p["n"] != spieler.size():
		return
	var neu: bool = p["runde"] != runde
	var alt := punkte
	runde = p["runde"]
	seite = p["seite"]
	punkte = [p["k0"], p["k1"]]
	regeln.nimm(p["regeln"])
	duelle = [p["d0"], p["d1"]]
	kills = [p["g0"], p["g1"]]
	_nimm_zahlen(p["zahlen"], p["phase"] == KAMPF)
	for i in spieler.size():
		plaetze[i] = p["p%d" % i]
		arena[i] = p["a%d" % i]
		verbraucht[i] = p["v%d" % i]
		stimmen[i] = p["t%d" % i]
	neue_karte = Karte.alle()[p["karte"]]
	gespielt = p["weg"]
	sieger = p["sieger"]
	killer = p["killer"]
	letzter = p["letzter"]
	flaggen_platz = p["flagge"]
	durch_flagge = p["durch"] == 1
	waehler = p["waehler"]
	opfer = p["opfer"]
	reihe = p["reihe"]
	for i in spieler.size():
		var v: int = p["s%d" % i]
		reihen[i] = p["r%d" % i]
		spieler[i].stufen = [v / 36, v / 6 % 6, v % 6]
		spieler[i].viel_leben = p["viel"]
	rest = p["rest"]
	var w: int = p["auswahl"]
	for i in range(5, -1, -1):
		auswahl[i] = w % 3
		w /= 3
	if regeln.modus == Regeln.GUNGAME and phase == KAMPF and p["phase"] == KAMPF:  # mitten im Kampf: Abschuss oder Wiederkommen
		_ruestet = true
		if durch_flagge:
			if punkte != alt:  # sonst doppelt angekommen
				_naechste_flagge()
				flagge_geholt.emit(killer)
			durch_flagge = false
		elif opfer >= 0:
			var s := spieler[opfer]
			s.ertrunken = bool(int(p["nass"]) >> opfer & 1)
			s.faust = bool(int(p["faust"]) >> opfer & 1)
			abschuss.emit(opfer)
		if neu:
			for i in spieler.size():
				var o: Vector3 = p["o%d" % i]
				_wieder_orte[i] = Vector3(clampf(o.x, -karte.halb_x + 0.35, karte.halb_x - 0.35), clampf(o.y, 0.0, 12.0), clampf(o.z, -karte.halb_z + 0.35, karte.halb_z - 0.35))
			_steht_auf()
		return
	if p["phase"] == COUNTDOWN or p["phase"] == WAFFENWAHL:
		if kills == [0, 0] and punkte == [0, 0] and duelle == [0, 0]:  # eine Flagge zählt nicht als Kill
			_neue_serie()
		aufstellen()
	elif p["phase"] in [PAUSE, WAHL, ENDE]:
		for i in spieler.size():
			spieler[i].ertrunken = spieler[i].ertrunken or bool(int(p["nass"]) >> i & 1)
	_setze(p["phase"], p["uhr"])


func aufstellen() -> void:
	geschosse.clear()
	wolken.clear()
	karte.heil()
	karte.stelle(0.0)
	karte.stelle_flagge(flagge, karte.flaggen_groesse[flaggen_platz] if flagge.is_finite() else 1.0)
	flaggen_stand = 0.0
	flaggen_wer = NIEMAND
	_flagge_t = 0.0
	durch_flagge = false
	_dampf_nr = -1
	_wieder = 0.0
	_zuletzt_orte = _je([])
	_gezaehlt = _je(false)
	letzter = -1
	_ruestet = false
	_ortung_ab = 0.0
	for s in spieler:
		if regeln.modus == Regeln.GUNGAME:
			s.waffe = Werte.waffe(leiter_waffe(s.nr))
		else:
			s.waffe = Werte.waffe(Werte.WAFFEN.keys()[arena[s.nr]] if arena[s.nr] >= 0 else waffe_der_stufe(s.stufen[Werte.WAFFE]))
		s.haken_erlaubt = regeln.haken
		var hier := seite if s.nr % 2 == 0 else 1 - seite
		var p: Array = karte.starts[hier][plaetze[s.nr]]
		s.neu(Vector3(p[0], p[2] if p.size() > 2 else 0.0, p[1]), PI / 2 if hier else -PI / 2)
		s.mit = karte.tempo_bei(s.ort)
		if regeln.modus == Regeln.GUNGAME:
			s.granaten = 0  # es zählt nur die eigene Waffe
	if belagerung():
		_stelle_horde()
	_stelle_flaggenzeit()


func _setze(p: int, t: float) -> void:
	if p == ENDE and fuehrt and regeln.wechsel == Regeln.KARTENWAHL:
		gespielt |= 1 << Karte.alle().find(karte.id)
	phase = p
	uhr = t
	phase_neu.emit(p)


# Belagerung

## Am Anfang der Welle ist noch kein Bot da, leere Plätze bleiben es
func _stelle_horde() -> void:
	rest = Belagerung.anzahl(runde, spieler[2].dabei)
	_naechster = Belagerung.ERSTE
	_boss_kommt = not Belagerung.boss(runde).is_empty()
	for s in spieler:
		if s.nr % 2 == 1:
			_ruestet_horde(s)
		if s.nr % 2 == 1 or not s.dabei:
			s.lebt = false
			s.tod_t = 99.0


func _ruestet_horde(s: Spieler) -> void:
	s.stufen = [0, 0, 0]
	s.waffe = Werte.waffe(Belagerung.waffe(runde, s.nr))
	s.haken_erlaubt = false
	s.viel_leben = 0
	s.boss = ""
	s.groesse = 1.0


## Ein Bot steht auf diesem Platz neu auf. Beim Gast, sobald der Gastgeber es meldet.
func kommt_dazu(nr: int, ort: Vector3, noch: int) -> void:
	var s := spieler[nr]
	_ruestet_horde(s)
	var boss := Belagerung.boss(runde) if _boss_kommt else {}
	_boss_kommt = false
	if boss:
		s.boss = boss["id"]
		s.groesse = Belagerung.BOSS_GROSS
		s.viel_leben = Belagerung.boss_leben(runde, spieler[2].dabei)
		s.waffe = Werte.waffe(boss["waffe"])
	s.neu(ort, atan2(ort.x, ort.z))  # zur Mitte hin
	if boss:
		s.waffe = Belagerung.boss_waffe(boss)
	s.mit = karte.tempo_bei(ort)
	s.auftritt += 1
	s.verschollen = false
	_gezaehlt[nr] = false
	rest = noch
	_ortung_ab = uhr
	kommt.emit(nr, ort, noch)


## Der Boss, solange er steht, sonst null
func boss() -> Spieler:
	for s in spieler:
		if s.boss and s.lebt and s.dabei:
			return s
	return null


## So viele Bots sind in dieser Welle noch zu schlagen
func uebrig() -> int:
	return rest + im_team(1).filter(func(s: Spieler) -> bool: return s.lebt).size()


func _schicke_nach(dt: float) -> void:
	_naechster -= dt
	if _naechster > 0.0 or rest <= 0:
		return
	var da := uebrig() - rest
	if da >= Belagerung.ZUGLEICH:
		return
	for s in im_team(1):
		if not s.lebt and s.tod_t > Belagerung.LIEGT:
			_naechster = Belagerung.ABSTAND
			kommt_dazu(s.nr, _horden_ort(), rest - 1)
			if s.boss:
				_naechster = Belagerung.BOSS_VORSPRUNG
			return


## Außer Sicht, nicht zu nah und schon gar nicht im Rücken, aber auch nicht am anderen Ende der Karte
func _horden_ort() -> Vector3:
	var wir := im_team(0).filter(func(s: Spieler) -> bool: return s.lebt)
	var netz := Wegenetz.von(karte)
	var l := []
	for i in 40:
		var p := netz.wo(netz.punkte[zufall.randi() % netz.punkte.size()], karte.zeit)
		if p.y > karte.dach_ab or karte.abgrund(p.x, p.y, p.z, 0.6) or spieler.any(func(s: Spieler) -> bool: return s.lebt and s.ort.distance_to(p) < 1.0):
			continue
		var weit := INF
		var wert := 0.0
		for s: Spieler in wir:
			var w := s.ort.distance_to(p)
			weit = minf(weit, w)
			var hinten := 0.5 - 0.5 * Vector3(-sin(s.yaw), 0, -cos(s.yaw)).dot(s.ort.direction_to(p))  # 0 = vor ihm, 1 = in seinem Rücken
			wert -= maxf(0.0, Belagerung.WEIT + Belagerung.RUECKEN * hinten - w) * 4.0
			if karte.frei(s.auge(), p + Vector3(0, 1.4, 0)):
				wert -= 30.0
		wert -= maxf(0.0, weit - Belagerung.FERN) + maxf(0.0, Belagerung.NIE - weit) * 30.0
		l.append([wert, p])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q: Array in l.slice(0, 6):  # selten liegt eine Stelle hinter einer Lücke im Netz
		if wir and netz.verbunden(q[1], wir[0].ort):
			return q[1]
	var best := Vector3.ZERO  # zur Not der Startplatz, der am weitesten weg ist
	var fern := -1.0
	for start: Array in karte.starts[0] + karte.starts[1]:
		var p := Vector3(start[0], start[2] if start.size() > 2 else 0.0, start[1])
		var nah: float = wir.map(func(s: Spieler) -> float: return s.ort.distance_to(p)).min() if wir else 0.0
		if nah > fern:
			fern = nah
			best = p
	return best


func _zaehle_horde(nr: int) -> void:
	if nr % 2 == 1:
		if uebrig() == 0:
			_schaffe_welle()
			return
	elif im_team(0).all(func(s: Spieler) -> bool: return _gezaehlt[s.nr]):
		sieger = 1
		duelle[1] += 1
		_setze(ENDE, 0.0)
		return
	gefallen.emit(nr)


## Nach jeder Welle steigt jeder Verteidiger eine Stufe auf, auch wer gefallen ist. Zu zweit wählen beide gleichzeitig, jeder für sich.
func _schaffe_welle() -> void:
	punkte[0] = runde
	waehler = -1
	opfer = -1
	reihe = -1
	if im_team(0).any(func(s: Spieler) -> bool: return range(3).any(waehlbar.bind(s.nr))):
		opfer = 0  # steht für das Team
		_setze(WAHL, Werte.WAHL)
		return
	_setze(PAUSE, Werte.PAUSE)


func _steigt_auf() -> void:
	for s in im_team(0):
		if reihen[s.nr] >= 0:
			s.stufen[reihen[s.nr]] -= 1
	_setze(ENTHUELLT, Werte.ENTHUELLUNG)


# Gungame

func leiter_waffe(nr: int) -> String:
	return Werte.LEITER[clampi(punkte[nr % 2], 0, Werte.LEITER.size() - 1)]


## Ein Kill mit der Waffe bringt den Killer weiter. Ein Faustschlag tut das nicht, wirft aber den Getöteten zurück. Ertrinken auch.
func _zaehle_abschuss(nr: int) -> void:
	var s := spieler[nr]
	var hier := nr % 2
	var dort := 1 - hier
	opfer = nr
	if s.ertrunken or s.faust:
		punkte[hier] = maxi(0, punkte[hier] - 1)
	if not s.ertrunken and not s.faust:
		punkte[dort] += 1
	if punkte[dort] >= ziel:
		_wieder = 0.0
		sieger = dort
		duelle[dort] += 1
		_setze(ENDE, 0.0)
		return
	_ruestet = true
	_wieder = maxf(_wieder, Werte.WIEDER_KURZ) if _wieder > 0.0 else Werte.WIEDER
	abschuss.emit(nr)


## Gibt beiden die Waffe ihrer Stufe. Was sie noch von der alten geworfen oder geschossen haben, verschwindet.
func _rueste() -> void:
	_ruestet = false
	if phase != KAMPF:
		return
	for s in spieler:
		var id := leiter_waffe(s.nr)
		if s.waffe["id"] == id:
			continue
		_raeume_geschosse(s.nr)
		s.ruesten(id)
		s.messer = 1
		s.pfanne_t = 0.0
		s.anlegen = 0.0
		s.holt_aus = 0
		s.hebt = 1.0
		s.pause = 0.3


func _raeume_geschosse(nr: int) -> void:
	geschosse.assign(geschosse.filter(func(g: Geschoss) -> bool: return g.nr != nr or g.art == Werte.RAUCH))


func _belebe() -> void:
	runde += 1
	opfer = -1
	for s in spieler:  # für beide, falls der andere Rechner noch von einem weiteren Tod weiß
		_wieder_orte[s.nr] = _wieder_ort(s)
		if not s.lebt:
			_zuletzt_orte[s.nr] = ([_wieder_orte[s.nr]] + _zuletzt_orte[s.nr]).slice(0, Werte.WIEDER_MERKT)
	_steht_auf()


func _steht_auf() -> void:
	_gezaehlt = _je(false)
	_ortung_ab = uhr
	var wer := []
	for s in spieler:
		if s.lebt:
			continue
		var o := _wieder_orte[s.nr]
		_raeume_geschosse(s.nr)
		s.waffe = Werte.waffe(leiter_waffe(s.nr))
		s.neu(o, _offene_richtung(o))
		s.mit = karte.tempo_bei(o)
		s.granaten = 0
		s.schutz = Werte.SCHUTZ
		wer.append(s.nr)
	wieder_da.emit(wer)


## Irgendwo auf der Karte, wo kein Gegner hinsieht oder nah ist, und nicht dort, wo man gerade erst wiederkam.
## Geht nicht alles zugleich, zählt zuerst der Abstand zum Gegner, dann dessen Sicht, dann die Abwechslung.
func _wieder_ort(s: Spieler) -> Vector3:
	var stehen: Array[Vector3] = []  # wo Gegner sind oder gleich wiederkommen
	var augen: Array[Vector3] = []
	for f in feinde(s.nr):
		if f.lebt:
			stehen.append(f.ort)
			augen.append(f.auge())
		elif f.nr < s.nr:
			stehen.append(_wieder_orte[f.nr])
			augen.append(_wieder_orte[f.nr] + Vector3(0, 1.65, 0))
	var mit := freund(s.nr)
	var wahl: Array[Vector3] = _flossplaetze() if karte.einheiten else Array(Array(Wegenetz.von(karte).plaetze), TYPE_VECTOR3, "", null)
	for seite_: Array in karte.starts if wahl.is_empty() or not karte.einheiten else []:
		for p: Array in seite_:
			wahl.append(Vector3(p[0], p[2] if p.size() > 2 else 0.0, p[1]))
	var liste := []
	for p in wahl:
		var wert := zufall.randf()  # unter gleich guten entscheidet das Los
		for q in stehen:
			wert -= maxf(0.0, Werte.WIEDER_WEIT - p.distance_to(q)) * 10.0
		if mit and (mit.lebt or mit.nr < s.nr) and p.distance_to(mit.ort if mit.lebt else _wieder_orte[mit.nr]) < 1.5:
			wert -= 200.0
		if flagge.is_finite() and p.distance_to(flagge) < Werte.WIEDER_ANDERS:
			wert -= 5.0
		if _zuletzt_orte[s.nr].any(func(q: Vector3) -> bool: return p.distance_to(q) < Werte.WIEDER_ANDERS):
			wert -= 5.0
		liste.append([wert, p])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var best := -INF
	var ort := wahl[0]
	for l: Array in liste:  # die Sicht kostet Rechenzeit, darum nur, bis keiner mehr besser sein kann
		if l[0] <= best:
			break
		var p: Vector3 = l[1]
		var wert: float = l[0]
		if augen.any(func(a: Vector3) -> bool: return karte.frei(a, p + Vector3(0, 1.65, 0)) or karte.frei(a, p + Vector3(0, 0.9, 0))):
			wert -= 20.0
		if wert > best:
			best = wert
			ort = p
	return ort


## Blick beim Wiederkommen: wo am meisten Platz ist, eher zur Mitte. Beide Rechner kommen auf dasselbe.
func _offene_richtung(o: Vector3) -> float:
	var mitte := Vector3(-o.x, 0, -o.z).normalized()
	var best := -INF
	var yaw := 0.0
	for i in 8:
		var w := i * TAU / 8.0 - PI
		var d := Vector3(-sin(w), 0, -cos(w))
		var wert: float = karte.strahl(o + Vector3(0, 1.4, 0), d, 15.0)["t"] + 4.0 * d.dot(mitte)
		if wert > best:
			best = wert
			yaw = w
	return yaw


## Auf fahrenden Flößen: freie Stellen, die noch eine Weile auf der Karte bleiben
func _flossplaetze() -> Array[Vector3]:
	var l: Array[Vector3] = []
	var netz := Wegenetz.von(karte)
	for i in 300:
		var p := netz.wo(netz.punkte[zufall.randi() % netz.punkte.size()], karte.zeit)
		var v := karte.tempo_bei(p)
		if absf(p.x) < karte.halb_x - 3.0 and absf(p.x + v * 6.0) < karte.halb_x - 2.0 and not karte.abgrund(p.x, p.y, p.z, 0.6) \
				and karte.hoechste(p.x, p.y + 0.02, p.z, Werte.HOEHE, 0.5) < 0.0:
			l.append(p)
			if l.size() >= 12:
				break
	return l


## Der Gastgeber zählt daraus Kills und Runden, ein Gast merkt sich nur, wer gefallen ist. von: der Schütze, -1 = unbekannt
func zaehle_tod(nr: int, von := -1) -> void:
	if phase != KAMPF or _gezaehlt[nr]:
		return
	_gezaehlt[nr] = true
	spieler[nr].lebt = false
	spieler[nr].tode += 1
	letzter = nr
	if von < 0 or von >= spieler.size() or von % 2 == nr % 2:
		von = feind_bei(nr, spieler[nr].ort).nr
	killer = von
	if not spieler[nr].ertrunken:
		spieler[von].kills += 1
	if not fuehrt:
		return
	if regeln.modus != Regeln.GUNGAME or not spieler[nr].ertrunken:
		kills[von % 2] = mini(kills[von % 2] + 1, MEISTE_KILLS)
	if belagerung():
		_zaehle_horde(nr)
	elif regeln.modus == Regeln.GUNGAME:
		_zaehle_abschuss(nr)
	elif im_team(nr % 2).all(func(s: Spieler) -> bool: return _gezaehlt[s.nr]):
		_gewinne_runde(von)
	else:
		gefallen.emit(nr)


## Kills, Tode und Flaggen zählt der Gastgeber. Mitten im Kampf kennt er vielleicht noch nicht alles, dann gilt die größere Zahl.
func _nimm_zahlen(z: PackedInt32Array, mitten: bool) -> void:
	for i in z.size() / 3:
		var s := spieler[i]
		var neu := [z[i * 3], z[i * 3 + 1], z[i * 3 + 2]]
		if mitten:
			neu = [maxi(neu[0], s.kills), maxi(neu[1], s.tode), maxi(neu[2], s.flaggen)]
		s.kills = neu[0]
		s.tode = neu[1]
		s.flaggen = neu[2]


## Ist der Tod dieses Spielers in dieser Runde schon verbucht?
func ist_gezaehlt(nr: int) -> bool:
	return _gezaehlt[nr]


## Durch Kill oder Flagge, k ist einer aus dem Team. Für tribut, Arena und Serie zählt beides gleich.
func _gewinne_runde(k: int) -> void:
	var nr := letzter if letzter >= 0 and letzter % 2 != k % 2 else feinde(k)[0].nr
	killer = k
	var hier := k % 2
	punkte[hier] += 1
	if regeln.verbraucht:
		for s in im_team(hier):
			if arena[s.nr] >= 0:
				verbraucht[s.nr] |= 1 << int(arena[s.nr])
				if freie_waffen(s.nr).is_empty():
					verbraucht[s.nr] = 0
	waehler = -1
	opfer = -1
	reihe = -1
	if punkte[hier] >= regeln.ziel:
		sieger = hier
		duelle[hier] += 1
		_setze(ENDE, 0.0)
		return
	if regeln.waehlt() and punkte[hier] % regeln.takt == 0:
		if regeln.modus == Regeln.KLASSISCH:  # der Killer wird schwächer, der andere wählt. Unfair: umgekehrt
			opfer = nr if regeln.unfair else k
			waehler = k if regeln.unfair else nr
		else:  # Reverse: Der Getötete wird stärker und wählt selbst. Unfair: der Killer
			opfer = k if regeln.unfair else nr
			waehler = opfer
		if range(3).any(waehlbar):
			_setze(WAHL, Werte.WAHL)
			return
		waehler = -1
		opfer = -1
	_setze(PAUSE, Werte.PAUSE)


## Steigt bei der Wahl eine Reihe, statt zu sinken?
func besser() -> bool:
	return regeln.modus == Regeln.REVERSE or belagerung()


## wen: wessen Stufe sich ändert
func waehlbar(r: int, wen := opfer) -> bool:
	if wen < 0 or r < 0 or r >= 3 or belagerung() and r == Werte.WAFFE:
		return false
	return spieler[wen].stufen[r] > 0 if besser() else spieler[wen].stufen[r] < Werte.TIEFSTE


## Muss dieser Platz noch eine Reihe wählen?
func waehlt(nr: int) -> bool:
	if phase != WAHL or not belagerung():
		return phase == WAHL and nr == waehler
	return nr % 2 == 0 and spieler[nr].dabei and reihen[nr] < 0 and range(3).any(waehlbar.bind(nr))


## Welche Reihe es für diesen Spieler wurde, -1 = keine
func gewaehlt(nr: int) -> int:
	return reihen[nr] if belagerung() else reihe


## Nur der Gastgeber entscheidet. wer: wessen Wunsch das ist
func waehle(wer: int, r: int) -> bool:
	if not fuehrt or not waehlt(wer) or not waehlbar(r, wer if belagerung() else opfer):
		return false
	if belagerung():
		reihen[wer] = r
		if not range(spieler.size()).any(waehlt):
			_steigt_auf()
		return true
	for s in im_team(opfer % 2):
		s.stufen[r] += -1 if besser() else 1
	reihe = r
	_setze(ENTHUELLT, Werte.ENTHUELLUNG)
	return true


func _waehle_zufall() -> void:
	for nr in range(spieler.size()).filter(waehlt):
		var l := range(3).filter(waehlbar.bind(nr if belagerung() else opfer))
		waehle(nr, l[zufall.randi() % l.size()])


func tick(dt: float) -> void:
	dt = minf(dt, 0.1)
	if fuehrt:
		if phase == COUNTDOWN:
			uhr -= dt
			if uhr <= 0.0:
				_setze(KAMPF, 0.0)
		elif phase == PAUSE or phase == ENTHUELLT:
			uhr -= dt
			if uhr <= 0.0:
				naechste_runde()
		elif phase == WAHL:
			uhr -= dt
			if uhr <= 0.0:
				_waehle_zufall()
		elif phase == WAFFENWAHL:
			uhr -= dt
			for nr in spieler.size():
				if uhr <= 0.0 and waehlt_waffe(nr):
					waehle_waffe(nr, Werte.WAFFEN.keys().find(freie_waffen(nr)[zufall.randi() % freie_waffen(nr).size()]))
		elif phase == KARTENWAHL:
			uhr -= dt
			for nr in spieler.size():  # wer nicht rechtzeitig wählt, bekommt irgendeine
				if uhr <= 0.0 and phase == KARTENWAHL and stimmen[nr] < 0:
					waehle_karte(nr, _irgendeine_karte())
		elif phase == KARTENLOS:
			uhr -= dt
			if uhr <= 0.0:
				_lade_neue_karte()
	elif phase != KAMPF:
		uhr = maxf(0.0, uhr - dt)
	if phase == KAMPF:
		if fuehrt and _wieder > 0.0:
			_wieder -= dt
			if _wieder <= 0.0:
				_belebe()
		uhr += dt
		if karte.dampf and int(uhr / Werte.DAMPF_ALLE) != _dampf_nr:  # Badehaus: abwechselnd aus den Quellen
			_dampf_nr = int(uhr / Werte.DAMPF_ALLE)
			wolken.append([karte.dampf[_dampf_nr % karte.dampf.size()], 0.0, Werte.DAMPF_WEIT, Werte.RAUCH_DAUER])
	if phase == KAMPF and fuehrt and belagerung():
		_schicke_nach(dt)
	if phase == KAMPF and flaggen_platz >= 0:
		_erobere(dt)
	var n := maxi(1, ceili(dt / SCHRITT - 0.01))
	var h := dt / n
	for i in n:
		if karte.einheiten and phase == KAMPF:
			karte.stelle(maxf(0.0, uhr - dt + h * (i + 1)))
		for s in spieler:
			if s.fern:
				continue
			if s.lebt:
				_bewege(s, h)
				_waffe(s, h)
		_fliege(h)
	if _ruestet:
		_rueste()
	for i in range(wolken.size() - 1, -1, -1):
		wolken[i][1] += dt
		if wolken[i][1] > wolken[i][3]:
			wolken.remove_at(i)
	for s in spieler:
		s.schutz -= dt
		if not s.lebt:
			s.tod_t += dt
			s.haken = null
		s.dach_t = s.dach_t + dt if s.lebt and s.boden and s.ort.y > karte.dach_ab else 0.0


## Weiß der Gegner, wo dieser Spieler steckt? Nach langer Runde oder wenn er zu lange auf dem Dach steht.
func geortet(nr: int) -> bool:
	if belagerung():  # nur die letzten Bots, damit man sie nicht suchen muss
		return phase == KAMPF and nr % 2 == 1 and spieler[nr].lebt and rest == 0 and uebrig() <= 2 and uhr - _ortung_ab > Belagerung.VERRAET
	return phase == KAMPF and spieler[nr].lebt and (uhr - _ortung_ab > karte.ortung or spieler[nr].dach_t > Werte.DACH_ZEIT)


# Flagge

## ab: Stand der Uhr. Mitten im Kampf ist jeder irgendwo, da zählt der Weg von fast überall statt vom Start.
## In ganzen Sekunden. Beide Rechner kommen auf dasselbe, denn sie kennen Karte, Stufen und Waffen.
func _stelle_flaggenzeit(ab := 0.0) -> void:
	if not flagge.is_finite():
		return
	var tempo := INF
	for s in spieler:
		var lauf: float = Werte.waffe(leiter_waffe(s.nr))["lauf"] if regeln.modus == Regeln.GUNGAME else s.waffe["lauf"]
		tempo = minf(tempo, Werte.GEHEN * s.tempo_wert() * lauf * (Werte.SPRINT if s.kann_sprinten() else 1.0))
	var weg := karte.flaggen_wege[flaggen_platz]
	flagge_ab = ab + roundf((weg.x if ab == 0.0 else maxf(weg.x, weg.y)) / tempo + Werte.FLAGGE_KAMPF)
	flagge_dauer = minf(roundf(weg.y / tempo + Werte.FLAGGE_KAMPF), Werte.FLAGGE_LAENGSTENS)
	if ziel == 1:
		flagge_dauer += Werte.FLAGGE_ALLES


## Gungame: die nächste, mitten im Kampf und wieder erst nach einer Weile frei
func _naechste_flagge() -> void:
	karte.stelle_flagge(flagge, karte.flaggen_groesse[flaggen_platz])
	flaggen_stand = 0.0
	flaggen_wer = NIEMAND
	_flagge_t = 0.0
	_stelle_flaggenzeit(uhr)


## Gungame: Die Flagge zählt wie ein Kill mit der Waffe, auch auf der letzten Stufe.
func _hole_flagge(k: int) -> void:
	durch_flagge = true
	punkte[k] += 1
	killer = k
	if punkte[k] >= ziel:
		_wieder = 0.0
		sieger = k
		duelle[k] += 1
		_setze(ENDE, 0.0)
		return
	_ruestet = true
	_waehle_flagge()
	_naechste_flagge()
	flagge_geholt.emit(k)
	durch_flagge = false


func flagge_offen() -> bool:
	return phase == KAMPF and flaggen_platz >= 0 and uhr >= flagge_ab


## Steht dieser Spieler so bei der Flagge, dass er sie erobert? Eine Wand dazwischen zählt nicht.
func bei_flagge(s: Spieler) -> bool:
	var f := flagge
	if not s.lebt or s.verschollen or not f.is_finite() or Vector2(s.ort.x - f.x, s.ort.z - f.z).length() > Werte.FLAGGE_WEIT or s.ort.y < f.y - 0.6 or s.ort.y > f.y + 1.6:
		return false
	return karte.frei(f + Vector3(0, 1.9, 0), s.ort + Vector3(0, 1.9, 0))  # über niedrige Deckung hinweg


func _wer_erobert() -> int:
	var a := im_team(0).any(bei_flagge)
	var b := im_team(1).any(bei_flagge)
	return BEIDE if a and b else 0 if a else 1 if b else NIEMAND


## Allein: vorwärts, erst wird dabei der Stand des anderen schnell abgebaut. Beide: Es steht still. Niemand: Es geht langsam zurück.
## Der Gast rechnet nur mit, damit seine Anzeige zwischen zwei Meldungen nicht springt.
func _erobere(dt: float) -> void:
	if not flagge_offen():
		return
	if fuehrt:
		var wer := _wer_erobert()
		_flagge_t -= dt
		if wer != flaggen_wer or _flagge_t <= 0.0 and flaggen_stand != 0.0:
			flaggen_wer = wer
			_flagge_t = 0.25
			flagge_neu.emit(flaggen_stand, wer)
	var h := dt / flagge_dauer
	if flaggen_wer == NIEMAND:
		flaggen_stand = move_toward(flaggen_stand, 0.0, h)
	elif flaggen_wer != BEIDE:
		var hin := 1.0 if flaggen_wer == 0 else -1.0
		flaggen_stand += hin * h * (Werte.FLAGGE_WEG if flaggen_stand * hin < 0.0 else 1.0)
	if fuehrt and absf(flaggen_stand) >= 1.0:
		var k := 0 if flaggen_stand > 0.0 else 1
		var steht := im_team(k).filter(bei_flagge)
		for s: Spieler in steht:
			s.flaggen += 1
		if regeln.modus == Regeln.GUNGAME:
			_hole_flagge(k)
			return
		durch_flagge = true
		_gewinne_runde(steht[0].nr if steht else k)
	flaggen_stand = clampf(flaggen_stand, -1.0, 1.0)


## Meldung des Gastgebers beim Gast. Alte Runden zählen nicht.
func uebernimm_flagge(r: int, stand: float, wer: int) -> void:
	if fuehrt or r != runde or phase != KAMPF or flaggen_platz < 0:
		return
	var neu := wer != flaggen_wer
	flaggen_stand = stand
	flaggen_wer = wer
	if neu:
		flagge_neu.emit(stand, wer)


static func _wickel(a: float) -> float:
	return wrapf(a, -PI, PI)


## An schrägen Wänden entlang statt hängen bleiben. Gibt das Tempo zurück, das noch in keine von ihnen zeigt.
func _gleite(s: Spieler, v: Vector2, h: float, hoch: float, steig: float) -> Vector2:
	for k in 2:
		var n := karte.schraege(s.ort.x + v.x * h, s.ort.y + 0.002, s.ort.z + v.y * h, hoch, steig)
		var hinein := v.dot(n)
		if n == Vector2.ZERO or hinein >= 0.0:
			break
		v -= n * hinein
		var weg := v * h + n * 0.002
		if karte.hoechste(s.ort.x + weg.x, s.ort.y + 0.002, s.ort.z + weg.y, hoch) < 0.0:  # beide Achsen zugleich, einzeln stieße jede an
			s.ort.x += weg.x
			s.ort.z += weg.y
			break
	return v


## Das Floß nimmt mit, wer darauf steht. Im Sprung bleibt die Fahrt erhalten.
## Gibt true zurück, solange Ladung die Figur zur Seite drängt: Dann läuft sie nicht selbst.
func _fahre_mit(s: Spieler, h: float) -> bool:
	if s.haken_zieht():
		s.mit = 0.0
	elif s.boden:
		var neu := karte.tempo_bei(s.ort)
		s.tempo.x += s.mit - neu
		s.mit = neu
	var hoch := s.koerper()
	var nx := clampf(s.ort.x + s.mit * h, -karte.halb_x + 0.35, karte.halb_x - 0.35)
	if karte.hoechste(nx, s.ort.y + 0.002, s.ort.z, hoch) < 0.0:
		s.ort.x = nx
		return false
	var weg := karte.gedraengt(s.ort, hoch)
	if weg.x != 0.0:
		s.ort.x += weg.x
		return false
	if weg.y == 0.0:
		return false
	s.ort.z += clampf(weg.y, -4.0 * h, 4.0 * h)
	s.tempo = Vector3.ZERO
	return absf(weg.y) > 4.0 * h


func _bewege(s: Spieler, h: float) -> void:
	if karte.einheiten and phase == KAMPF and _fahre_mit(s, h):
		return
	var starr := phase in [COUNTDOWN, WARTEN, ENDE, WAFFENWAHL, LADEN, KARTENWAHL, KARTENLOS]
	var lauf := Vector2.ZERO if starr else s.lauf.limit_length(1.0)
	var nass := karte.nass(s.ort.x, s.ort.y, s.ort.z)
	var basis := s.grundtempo() * nass
	if (nass < 1.0) != s.im_wasser:
		s.im_wasser = nass < 1.0
		if s.im_wasser:
			platsch.emit(s.nr, s.tempo.y < -3.0)
	s.schwung -= h
	s.haken_t -= h
	s.sprung_her += h
	if s.will_haken and not s._haken_alt and phase == KAMPF:
		if s.haken:
			_loese(s, 0.8)
		else:
			_wirf_haken(s)
	s._haken_alt = s.will_haken
	var zieht := _ziehe(s, h)
	s._sprung_t = s._sprung_t + h if s.will_springen else 0.0
	if not starr and _klettere(s, h, zieht):
		return
	var vorher := s.ort
	s.rutsch_pause -= h
	var druck := s.will_ducken and not s._duck_alt
	s._duck_alt = s.will_ducken
	s.sprintet = s.will_sprint and s.kann_sprinten() and not zieht and lauf.y > 0.35 and not s.will_zielen and not s.will_feuern \
			and s.schuss_t > 0.24 and not s.gemerkt and s.laden <= 0.0 and s.rutscht <= 0.0 \
			and (s.boden or s.sprintet) and (not s.will_ducken or druck)
	_taktischer_sprint(s, h)
	var v := Vector2(s.tempo.x, s.tempo.z)
	if druck and s.boden and s.kann_rutschen() and v.length() > basis * 1.09 and s.rutsch_pause <= 0.0:
		s.rutscht = Werte.RUTSCH_DAUER
		s.rutsch_pause = Werte.RUTSCH_PAUSE
		v = v.normalized() * basis * Werte.RUTSCH_TEMPO
		rutscht.emit(s.nr)
	if s.rutscht > 0.0:
		s.rutscht -= h
		if not s.will_ducken:
			s.rutscht = minf(s.rutscht, 0.05)
	var tief := s.will_ducken or s.rutscht > 0.0
	if not tief and s.duck > 0.02 and karte.hoechste(s.ort.x, s.ort.y + 0.02, s.ort.z, Werte.HOEHE) >= 0.0:
		tief = true
	s.duck = move_toward(s.duck, 1.0 if tief else 0.0, h * 9.0)

	var schnell := basis * (Werte.TAKTIK if s.taktisch else Werte.SPRINT if s.sprintet else 1.0)
	schnell *= lerpf(1.0, Werte.DUCKEN, 0.0 if s.rutscht > 0.0 else s.duck)
	schnell *= lerpf(1.0, 1.0 if s.hat_schild() else Werte.ZIELEN, s.anlegen) * (Werte.RUECKWAERTS if lauf.y < 0.0 else 1.0)
	var si := sin(s.yaw)
	var co := cos(s.yaw)
	var wunsch := Vector2(lauf.x * co - lauf.y * si, -lauf.x * si - lauf.y * co) * schnell
	var spitze := basis * Werte.RUTSCH_TEMPO
	var springt := s.will_springen and not starr and s.kann_springen()
	if zieht:
		s.rutscht = 0.0
		s.boden = false
	elif s.rutscht > 0.0:
		v *= exp(-1.5 * h)
	elif s.schwung > 0.0:
		v += (wunsch - v) * (1.0 - exp(-1.3 * h))
	elif not s.boden or springt:
		if not s.boden and wunsch.length() > 0.01:  # in der Luft lenken statt bremsen
			var tv := v.length()
			var dreh := _wickel(wunsch.angle() - v.angle())
			var kehrt := absf(dreh) > 2.1
			var neu := maxf(0.0, tv - 16.0 * h) if kehrt else minf(maxf(tv, s.luft), tv + 6.0 * h)
			if neu < 0.4:
				v = wunsch.normalized() * 0.5
			else:
				v = Vector2.from_angle(v.angle() + (0.0 if kehrt else clampf(dreh, -5.2 * h, 5.2 * h))) * neu
	else:
		v += (wunsch - v) * (1.0 - exp(-17.0 * h))
		s.luft = schnell
	if s.will_springen and not s._sprung_alt and zieht:
		_loese(s, Werte.HAKEN_REST)
		zieht = false
		v = Vector2(s.tempo.x, s.tempo.z)
		s.tempo.y = maxf(s.tempo.y, 0.0) * 0.5 + 5.0
		sprung.emit(s.nr)
	elif springt and s.boden:
		var tv := v.length()
		if wunsch.length() > 0.01:
			var neu := maxf(minf(tv, spitze), minf(basis, schnell))
			if s.sprung_her < Werte.SPRUNG_FOLGE:
				neu *= Werte.SPRUNG_REST
				s.luft = neu
			else:
				s.luft = maxf(neu, minf(schnell, spitze))
			var alt := v / tv if tv > 0.1 else Vector2.ZERO
			v = alt.lerp(wunsch.normalized(), 0.7).normalized() * neu
		s.sprung_her = 0.0
		s.tempo.y = Werte.SPRUNG
		s.boden = false
		s.rutscht = 0.0
		sprung.emit(s.nr)
	s._sprung_alt = s.will_springen
	if not zieht:
		s.tempo.y -= Werte.SCHWERKRAFT * h

	var hoch := s.koerper()
	var war := s.boden
	var steig := Werte.STUFE if war else (0.56 if s.tempo.y < 2.5 or zieht else 0.0)  # im Aufstieg hält jede Kante auf, auch schräge Brüstungen
	var glitt := false
	if karte.schraeg and v != Vector2.ZERO:
		var stand := s.ort
		v = _gleite(s, v, h, hoch, steig)
		glitt = s.ort != stand
	for achse in 2:
		if v[achse] == 0.0 or glitt:
			continue
		var p := s.ort
		if achse == 0:
			p.x += v.x * h
		else:
			p.z += v.y * h
		var top := karte.hoechste(p.x, p.y + 0.002, p.z, hoch)
		if top < 0.0:
			s.ort = p
		elif top - p.y <= steig and karte.hoechste(p.x, top + 0.002, p.z, hoch) < 0.0:
			s.hub += top - p.y
			p.y = top
			s.ort = p
			if not war:
				s.tempo.y = maxf(0.0, s.tempo.y)
		else:
			v[achse] = 0.0
	var y := s.ort.y + s.tempo.y * h
	if s.tempo.y <= 0.0:
		var fall := s.tempo.y
		var t := karte.hoechste(s.ort.x, y, s.ort.z, hoch)
		if y <= 0.0:
			t = maxf(t, 0.0)
		if t >= 0.0 and t <= s.ort.y + 0.02:
			y = t
			if not war and fall < -3.0:
				landung.emit(s.nr, -fall)
			s.tempo.y = 0.0
			s.boden = true
		elif war and s.rutscht <= 0.0 and not zieht:  # Stufe hinunter: am Boden bleiben
			var u := karte.hoechste(s.ort.x, s.ort.y - Werte.STUFE, s.ort.z, hoch)
			var g := u if u >= 0.0 and u < s.ort.y else (0.0 if s.ort.y - Werte.STUFE <= 0.0 else -1.0)
			if g >= 0.0:
				s.hub += g - s.ort.y
				y = g
				s.tempo.y = 0.0
			else:
				s.boden = false
		else:
			s.boden = false
	else:
		s.boden = false
		if karte.hoechste(s.ort.x, y, s.ort.z, hoch) >= 0.0:
			y = s.ort.y
			s.tempo.y = 0.0
	if y < 0.0:
		y = 0.0
		s.tempo.y = 0.0
		s.boden = true
	s.ort.y = y
	if karte.toedlich and phase == KAMPF and s.ort.y < 0.85 and karte.nass(s.ort.x, 0.0, s.ort.z) < 1.0:
		s.ertrunken = true
		platsch.emit(s.nr, true)
		verletze(s, 9999.0)
		return
	if s.boden:
		s.stand_y = s.ort.y
	s.hub *= exp(-14.0 * h)
	s.ort.x = clampf(s.ort.x, -karte.halb_x + 0.35, karte.halb_x - 0.35)
	s.ort.z = clampf(s.ort.z, -karte.halb_z + 0.35, karte.halb_z - 0.35)
	s.tempo.x = v.x
	s.tempo.z = v.y
	if zieht:
		s.boden = false
		s.haken.steht = s.haken.steht + h if vorher.distance_to(s.ort) < Werte.HAKEN_ZUG * h * 0.3 else 0.0
		if s.haken.steht > 0.09:
			_loese(s, 0.3)
	if s.boden and s.rutscht <= 0.0:
		s.schritt += v.length() * h
		if s.schritt > (2.5 if s.sprintet else 1.9):
			s.schritt = 0.0
			if s.duck < 0.5:
				schritt.emit(s.nr)
	_heile(s, h)


## Ein Doppeltipp macht aus dem Sprint für kurze Zeit einen schnelleren. Der Vorrat lädt nach, sobald er vorbei ist, auch beim normalen Sprint.
func _taktischer_sprint(s: Spieler, h: float) -> void:
	s.taktik_ruf = Werte.TAKTIK_RUF if s.will_taktik and not s._taktik_alt else s.taktik_ruf - h
	s._taktik_alt = s.will_taktik
	if not s.sprintet:
		s.taktisch = false
	elif s.taktik_ruf > 0.0 and s.taktik >= Werte.TAKTIK_AB:
		s.taktisch = true
		s.taktik_ruf = 0.0
	if s.taktisch:
		s.taktik -= h
		s.taktisch = s.taktik > 0.0
	else:
		s.taktik = minf(Werte.TAKTIK_DAUER, s.taktik + h * Werte.TAKTIK_DAUER / Werte.TAKTIK_LADEN)


func _heile(s: Spieler, h: float) -> void:
	s.treffer_t += h
	if phase == KAMPF and s.treffer_t > Werte.REGEN_WARTEN and not s.boss:
		s.leben = minf(s.max_leben, s.leben + Werte.REGEN * s.max_leben * h)


## Hochziehen und Fenster: erst auf die Höhe der Kante, dann hinüber. Gibt true zurück, solange es die Bewegung übernimmt.
func _klettere(s: Spieler, h: float, zieht: bool) -> bool:
	if not s.klettert:
		if zieht or not s.will_springen or s.lauf.y < 0.35 or not s.kann_springen():
			return false
		var vor := Vector2(-sin(s.yaw), -cos(s.yaw))
		var bis_y := s.stand_y + Werte.KANTE_HOCH
		s.kante = karte.fenster(s.ort, vor, bis_y)
		s.durch = not s.kante.is_empty() and _landet(s.kante[1])
		if s.durch:
			s.kante_v = clampf(s.flach(), Werte.FENSTER_TEMPO[0], Werte.FENSTER_TEMPO[1])
		else:
			if s.boden or s._sprung_t < Werte.KANTE_HALTEN or s.will_ducken:
				return false
			s.kante = karte.kante(s.ort, vor, bis_y)
			if s.kante.is_empty():
				return false
			var top := s.kante[1].y
			if top - s.ort.y <= 0.56 or (s.tempo.y > 0.0 and top - s.stand_y < Werte.KANTE_TIEF):  # das schafft der Sprung allein
				return false
			s.kante_v = Werte.KANTE_VOR
		s.klettert = true
		s.sprintet = false
		s.taktisch = false
		s.boden = false
		s.rutscht = 0.0
		s.schwung = 0.0
		s.mit = 0.0
		klettern.emit(s.nr)
	elif zieht or s.kante.size() > 1 and s.lauf.y < -0.35 or s.will_ducken and not s.durch:  # losgelassen
		return _lasse_los(s)
	s._sprung_alt = s.will_springen
	s._duck_alt = s.will_ducken
	s.duck = move_toward(s.duck, 1.0 if s.durch else 0.0, h * 9.0)
	var war := s.ort
	var ziel := s.kante[0]
	var flach := Vector2(s.ort.x, s.ort.z).move_toward(Vector2(ziel.x, ziel.z), s.kante_v * h)
	s.ort = Vector3(flach.x, move_toward(s.ort.y, ziel.y, (Werte.FENSTER_HUB if s.durch else Werte.KANTE_ZUG) * h), flach.y)
	if karte.hoechste(s.ort.x, s.ort.y + 0.002, s.ort.z, s.koerper()) >= 0.0:  # inzwischen steht dort etwas
		s.ort = war
		return _lasse_los(s)
	s.tempo = (s.ort - war) / h
	if s.ort.is_equal_approx(ziel) and (s.duck >= 1.0 or not s.durch):
		s.ort = ziel
		s.kante.pop_front()
		if s.kante.is_empty():
			s.klettert = false
			s.boden = not s.durch
			s.tempo.y = 0.0
			if s.boden:
				s.stand_y = s.ort.y
	s.hub *= exp(-14.0 * h)
	_heile(s, h)
	return true


func _lasse_los(s: Spieler) -> bool:
	s.klettert = false
	s.tempo = Vector3.ZERO
	return false


## Kommt man hinter dem Fenster dort herunter, wo man auch hinlaufen kann? Sonst bleibt es zu.
func _landet(p: Vector3) -> bool:
	return _erreichbar(Vector3(p.x, maxf(0.0, karte.boden_unter(p)), p.z))


# Enterhaken

## Sucht um das Fadenkreuz nach Halt, fliegt hin und zieht dann
func _wirf_haken(s: Spieler) -> void:
	var kann := s.kann_haken()
	if kann == 0 or s.haken_t > 0.0 or (kann == 1 and s.haken_weg):
		return
	var o := s.auge()
	var k := Spieler.Haken.new()
	for w: float in [0.0, 0.05, -0.05, 0.11, -0.11, 0.18, -0.18]:
		var d := s.blick(w)
		var wand := karte.strahl(o, d, Werte.HAKEN_WEIT, true)
		var weit: float = wand["t"]
		var mensch := _trifft_wen(s, o, d, weit, 0.12)
		if mensch:
			k.gegner = true
			k.wen = mensch["wen"]
			k.ort = o + d * float(mensch["t"])
			k.t = float(mensch["t"]) / Werte.HAKEN_FLUG
			break
		if weit < Werte.HAKEN_WEIT and weit > 1.8 and not karte.ist_luft(wand["i"]):
			var n: Vector3 = wand["n"]
			k.ort = o + d * weit
			k.normale = n
			k.t = weit / Werte.HAKEN_FLUG
			k.mit = karte.tempo_von(wand["i"])
			var y := k.ort.y + 0.02 if n.y > 0.3 else (k.ort.y - 1.9 if n.y < -0.3 else maxf(0.0, k.ort.y - 0.9))
			var i: int = wand["i"]
			if absf(n.y) < 0.3 and i >= 0 and i < karte.fest and karte.bis[i].y - k.ort.y < 1.25 and karte.bis[i].y < 6.2 and karte.arten[i] != "laterne":
				y = karte.bis[i].y + 0.12
				k.kante = true
			k.ziel = Vector3(k.ort.x + n.x * 0.43, minf(y, 7.0), k.ort.z + n.z * 0.43)
			break
	if k.ort == Vector3.ZERO:
		k.lage = Spieler.Haken.DANEBEN
		k.ort = o + s.blick() * Werte.HAKEN_WEIT * 0.7
		k.t = 0.28
		s.haken_t = Werte.HAKEN_LEER
	elif kann == 1:
		s.haken_weg = true
	else:
		s.haken_t = Werte.HAKEN_LADEN
	s.haken = k
	haken_los.emit(s.nr)


func _loese(s: Spieler, rest: float) -> void:
	if s.haken_zieht():
		s.tempo *= rest
		s.schwung = 0.55 if rest > 0.5 else 0.12
	s.haken = null


## true, solange der Haken zieht. Setzt dann die Geschwindigkeit.
func _ziehe(s: Spieler, h: float) -> bool:
	var k := s.haken
	if k == null:
		return false
	if phase != KAMPF:
		s.haken = null
		return false
	k.t -= h
	k.ort.x += k.mit * h
	k.ziel.x += k.mit * h
	if k.lage == Spieler.Haken.DANEBEN:
		if k.t <= 0.0:
			s.haken = null
		return false
	if k.lage == Spieler.Haken.FLIEGT:
		if k.t > 0.0:
			return false
		k.lage = Spieler.Haken.ZIEHT
		haken_fest.emit(s.nr)
	if k.gegner:
		var f := k.wen
		if not f.lebt:
			_loese(s, 0.6)
			return false
		k.ort = f.ort + Vector3(0, 1.15, 0)
		k.ziel = f.ort
	var weg := k.ziel - s.ort
	var l := weg.length()
	k.alter += h
	if l < (1.5 if k.gegner else 0.55) or k.alter > 2.6:
		if k.kante:  # oben angekommen: über die Kante heben
			var n := k.normale
			_loese(s, 0.1)
			s.tempo = Vector3(-n.x * 4.6, 3.4, -n.z * 4.6)
			s.schwung = 0.3
		else:
			_loese(s, 0.25 if k.gegner else 0.6)
		return false
	# Lenken: Links und rechts schwingt um das Ziel herum, der Blick zieht etwas mit. Ohne Lenken geht es geradeaus.
	var r := weg / l
	var quer := _lenkung(s, r) * Werte.HAKEN_SEITE * clampf(l / 3.0, 0.0, 1.0)
	k.seite = k.seite.lerp(quer, 1.0 - exp(-Werte.HAKEN_LENKEN * h)).slide(r)
	var zug := sqrt(Werte.HAKEN_ZUG * Werte.HAKEN_ZUG - k.seite.length_squared())
	s.tempo = (r * zug + k.seite) * minf(1.0, 0.45 + k.alter * 3.0)
	return true


## Wohin der Spieler am Seil will: quer zur Richtung r, Länge 0 bis 1
func _lenkung(s: Spieler, r: Vector3) -> Vector3:
	var rechts := Vector3(cos(s.yaw), 0, -sin(s.yaw))
	var taste := (rechts * clampf(s.lauf.x, -1.0, 1.0)).slide(r)
	var blick := Vector3(-sin(s.yaw) * cos(s.pitch), sin(s.pitch), -cos(s.yaw) * cos(s.pitch)).slide(r)
	var b := blick.length()  # knapp neben das Ziel schauen lenkt noch nicht
	blick = blick / b * maxf(0.0, b - 0.15) * Werte.HAKEN_BLICK if b > 0.15 else Vector3.ZERO
	return (taste + blick).limit_length(1.0)


# Waffen

func streuung(s: Spieler) -> float:
	var w := s.waffe
	var am_haken := s.haken_zieht()
	var m := 0.25 if am_haken else clampf(s.flach() / Werte.GEHEN, 0.0, 1.4)
	var luft := 0.0 if s.boden else (0.3 if am_haken or s.schwung > 0.0 else 1.0)
	var frei := float(w["huefte"]) * ((1.0 + 0.55 * m) * (1.0 + 0.5 * luft) + 0.5 * s.streu)
	var ziel_ := float(w["visier"]) + float(w["laufen"]) * m + float(w["sprung"]) * luft + float(w["feuer"]) * s.streu
	return lerpf(frei, ziel_, 1.0 if w["genau"] and s.anlegen > 0.9 else s.anlegen) * (1.0 - 0.22 * s.duck)


## Die Waffe schlägt hoch und zieht nach festem Muster zur Seite. Nach einer Pause beginnt es von vorn.
func _stosse(s: Spieler) -> void:
	var w := s.waffe
	var seite_: float = Werte.MUSTER[s.folge % Werte.MUSTER.size()]
	s.folge += 1
	s.rueck.x += float(w["stoss"]) * zufall.randf_range(0.92, 1.08) * lerpf(1.0, 0.82, s.anlegen)
	s.rueck.y += float(w["seite"]) * (seite_ + zufall.randf_range(-0.25, 0.25))
	s.streu = minf(s.streu + float(w["hitze"]), 1.0)


func _waffe(s: Spieler, h: float) -> void:
	var w := s.waffe
	var nahkampf: bool = w["nahkampf"]
	var gross := s.hat_schild()
	var messerwurf := nahkampf and not gross  # hinter dem Gladiatorenschild wirft man Granaten
	s.pause -= h
	s.schuss_t += h
	s.schlag_t += h
	if s.schuss_t > Werte.HITZE_HAELT:
		s.streu *= exp(-5.0 * h)
	s.rueck *= exp(-(8.0 if s.schuss_t > 0.11 else 1.6) * h)
	s.hoch = move_toward(s.hoch, 1.0 if s.taktisch else 0.0, h / (0.2 if s.taktisch else Werte.TAKTIK_HEBEN))
	if s.sprintet or s.klettert:
		s.hebt = minf(1.0, s.hebt + h / 0.2)
	elif s.hoch <= 0.0:
		s.hebt = maxf(0.0, s.hebt - h / float(w["heben"]))
	var bereit := (nahkampf or s.hebt < 0.3) and s.hoch <= 0.0 and not s.klettert  # beide Hände sind an der Kante
	var schild := s.hat_pfanne() and not s.will_werfen and s.schuss_t > 0.35 and phase == KAMPF
	var zielt := s.will_zielen and not s.sprintet and s.hoch <= 0.0 and not s.klettert and s.laden <= 0.0 and (schild or not nahkampf) and s.schlag_t > Werte.SCHLAG_SPERRE
	if gross:
		zielt = s.schild_vor()
	s.anlegen = clampf(s.anlegen + (h if zielt else -h * 1.25) / float(w["anlegen"]) * s.tempo_wert(), 0.0, 1.0)
	if s.laden > 0.0:
		s.laden -= h
		if s.laden <= 0.0:
			s.munition = w["magazin"]
			if int(w["vorrat"]) > 0:
				s.vorrat -= 1
	if s.nur_faeuste():
		_hole_pfanne(s, h)
	var gedeckt := messerwurf and (zielt or s.anlegen > 0.3)  # hinter der Pfanne schlägt man nicht
	if gedeckt:
		s.gemerkt = false
	var druck := s.will_feuern and not s._feuer_alt
	var wirft := s._wurf_alt and not s.will_werfen
	var raucht := s._rauch_alt and not s.will_rauch
	var schlaegt := s.will_schlagen and not s._schlag_alt
	s._schlag_alt = s.will_schlagen
	s._feuer_alt = s.will_feuern
	s._wurf_alt = s.will_werfen
	s._rauch_alt = s.will_rauch
	s.holt_aus = 0
	if phase != KAMPF:
		s.salve = 0
		s.gemerkt = false
		return
	if s.klettert:  # auch nichts werfen, schlagen oder aus einer Salve weiterschießen
		s.salve = 0
		s.gemerkt = false
		return
	if s.will_werfen:
		s.holt_aus = ((Werte.PFANNE if s.hat_pfanne() else Werte.MESSER) if s.messer > 0 else 0) if messerwurf else (Werte.GRANATE if s.granaten > 0 else 0)
	elif s.will_rauch and s.rauch > 0:
		s.holt_aus = Werte.RAUCH
	if wirft and messerwurf and s.messer > 0:
		s.messer -= 1
		s.pause = maxf(s.pause, 0.35)
		s.schuesse += 1
		_schiesse_ab(s, Werte.PFANNE if w["id"] == "karpfen" else Werte.MESSER, 0.3)
	elif wirft and not messerwurf and s.granaten > 0:
		s.granaten -= 1
		_schiesse_ab(s, Werte.GRANATE, 0.5)
	if raucht and s.rauch > 0:
		s.rauch -= 1
		_schiesse_ab(s, Werte.RAUCH, 0.5)
	if schlaegt and not gross and s.schlag_t >= Werte.SCHLAG_PAUSE and s.holt_aus == 0 and not gedeckt:
		_schlage(s)
	if s.will_laden and s.laden <= 0.0 and s.munition < int(w["magazin"]):
		_lade(s)
	if s.salve > 0:
		if s.pause <= 0.0:
			if s.munition > 0 and s.laden <= 0.0:
				_feuere(s)
				s.salve -= 1
				if s.salve == 0:
					s.pause = w["salven_pause"]
			else:
				s.salve = 0
	elif s.laden <= 0.0:
		var ruft: bool = not gedeckt and (s.will_feuern and (w["auto"] or druck) or gross and schlaegt) and not (gross and s.holt_aus > 0)
		if ruft and (not bereit or (s.pause > 0.0 and s.pause < 0.16 and druck)):
			s.gemerkt = true  # Druck merken, bis die Waffe oben oder wieder schussbereit ist
		elif (ruft or s.gemerkt) and bereit and s.pause <= 0.0:
			s.gemerkt = false
			if s.nur_faeuste():
				if s.schlag_t >= Werte.SCHLAG_PAUSE:
					_schlage(s)
				s.pause = Werte.SCHLAG_PAUSE - s.schlag_t
			elif nahkampf:
				_stich(s)
			elif s.munition > 0:
				_feuere(s)
				s.salve = int(w["salve"]) - 1
			elif druck:
				leer.emit(s.nr)
				_lade(s)
	if not nahkampf and s.munition <= 0 and s.laden <= 0.0 and s.pause < -0.12:
		_lade(s)


## Landet die Pfanne, wo man nicht hinkommt, oder fällt sie von der Karte, ist sie nach kurzer Zeit wieder da.
func _hole_pfanne(s: Spieler, h: float) -> void:
	for g in geschosse:
		if g.nr == s.nr and g.art == Werte.PFANNE:
			s.pfanne_t = 0.0
			return
	s.pfanne_t += h
	if s.pfanne_t > Werte.PFANNE_ZURUECK:
		s.pfanne_t = 0.0
		s.messer = 1
		pfanne_da.emit(s.nr)


## Kommt ein Spieler nah genug heran, um dort etwas aufzuheben? Auf Flößen fährt alles mit, dort gilt es immer.
func _erreichbar(p: Vector3) -> bool:
	return not karte.einheiten.is_empty() or Wegenetz.von(karte).greifbar(p)


func _lade(s: Spieler) -> void:
	var w := s.waffe
	if w["nahkampf"]:
		return
	if int(w["vorrat"]) > 0 and s.vorrat <= 0:
		# Erst die eigenen Bolzen einsammeln. Ist keiner mehr da, gibt es einen neuen.
		for g in geschosse:
			if g.nr == s.nr and g.art == Werte.BOLZEN:
				return
		s.vorrat = 1
	s.laden = float(w["nachladen"]) / s.tempo_wert()
	s.laden_dauer = s.laden
	s.gemerkt = false
	laedt.emit(s.nr)


func _abfall(w: Dictionary, weit: float) -> float:
	return lerpf(1.0, w["rest"], clampf((weit - float(w["nah"])) / (float(w["fern"]) - float(w["nah"])), 0.0, 1.0))


func _feuere(s: Spieler) -> void:
	var w := s.waffe
	# Restzeit mitnehmen, damit die Feuerrate nicht von der Bildrate abhängt
	s.pause = 60.0 / float(w["rpm"]) + (s.pause if s.pause > -SCHRITT * 1.5 else 0.0)
	s.munition -= 1
	s.schutz = 0.0
	s.schuesse += 1
	if s.schuss_t > 60.0 / float(w["rpm"]) + 0.25:
		s.folge = 0
	s.schuss_t = 0.0
	if int(w["flug"]) != Werte.KUGEL:
		_schiesse_ab(s, w["flug"], 0.35)
		_stosse(s)
		return
	var breit := streuung(s)
	var o := s.auge() - Vector3(0, s.hub, 0)  # von dort, wo die Kamera ist, sonst geht der Schuss auf Treppen am Fadenkreuz vorbei
	var enden := []
	var getroffene := []
	var summen := {}  # Gegner: Schaden aller Kugeln
	var kopf := false
	for i in int(w["kugeln"]):
		var r := breit * sqrt(zufall.randf())
		var t := zufall.randf() * TAU
		var d := s.blick(r * sin(t), r * cos(t))
		var wand := karte.strahl(o, d, 90.0)
		var mensch := _trifft_wen(s, o, d, wand["t"])
		var weit: float = mensch["t"] if mensch else wand["t"]
		if mensch and mensch["wen"].schild_haelt(o + d * weit, d, mensch["kopf"]):
			enden.append([o + d * weit, -d, 3])
			continue
		enden.append([o + d * weit, Vector3.ZERO if mensch else wand["n"], 1 if mensch else (2 if wand["i"] == -2 else 0)])
		if mensch:
			kopf = kopf or mensch["kopf"]
			summen[mensch["wen"]] = summen.get(mensch["wen"], 0.0) + float(w["schaden"]) * (Werte.KOPF if mensch["kopf"] else 1.0) * _abfall(w, weit)
		elif karte.attrappen and karte.attrappe(wand["i"]) >= 0:
			enden[-1][2] = 2  # kein Loch in der Luft, das Standbild zerspringt
			getroffene.append(karte.attrappe(wand["i"]))
	schuss.emit(s.nr, enden)
	for nr in getroffene:
		brich(nr, s.nr)
	_stosse(s)
	for f: Spieler in summen:
		_triff(s, f, summen[f], kopf and int(w["kugeln"]) == 1)


func _stich(s: Spieler) -> void:
	var w := s.waffe
	s.pause = 60.0 / float(w["rpm"])
	s.schutz = 0.0
	s.schuesse += 1
	s.schuss_t = 0.0
	var wen := _in_reichweite(s, w["nah"])
	stich.emit(s.nr, wen != null)
	s.rueck.x += 0.01
	_hiebfolge(s, wen, w["schaden"], w["nah"])


## Schwacher Faustschlag, mit jeder Waffe
func _schlage(s: Spieler) -> void:
	s.schlag_t = 0.0
	s.schutz = 0.0
	s.salve = 0
	s.gemerkt = false
	s.pause = maxf(s.pause, Werte.SCHLAG_SPERRE)
	s.schuesse += 1
	var wen := _in_reichweite(s, Werte.SCHLAG_WEIT)
	schlag.emit(s.nr, wen != null)
	_hiebfolge(s, wen, Werte.SCHLAG, Werte.SCHLAG_WEIT, true)


## Der nächste Gegner vor s, den ein Hieb erreicht, oder null
func _in_reichweite(s: Spieler, weit: float) -> Spieler:
	var best: Spieler = null
	var vor := Vector2(-sin(s.yaw), -cos(s.yaw))
	for f in feinde(s.nr):
		var weg := f.ort - s.ort
		var flach := Vector2(weg.x, weg.z)
		if f.greifbar() and flach.length() < weit and absf(weg.y) < 1.5 \
				and (flach.length() < 0.9 or flach.normalized().dot(vor) > 0.72) and karte.frei(s.auge(), f.brust()):
			best = f
			weit = flach.length()
	return best


func _hiebfolge(s: Spieler, wen: Spieler, sch: float, weit: float, faust := false) -> void:
	if wen:
		_triff(s, wen, sch, false, faust)
	elif karte.attrappen:
		var v := s.blick()
		var wand := karte.strahl(s.auge() - Vector3(0, 0.3, 0), Vector3(v.x, minf(0.0, v.y), v.z).normalized(), weit)
		brich(karte.attrappe(wand["i"]), s.nr)


## Ein Standbild zerspringt. Auch die Nachricht des anderen Rechners landet hier.
func brich(nr: int, von_nr: int) -> void:
	if karte.zerbrich(nr):
		bricht.emit(nr, von_nr)


func _brich_um(p: Vector3, weit: float, von_nr: int) -> void:
	for nr in karte.attrappen.size():
		var i := karte.attrappen[nr]
		if not karte.ist_kaputt(nr) and ((karte.von[i] + karte.bis[i]) * 0.5).distance_to(p) < weit:
			brich(nr, von_nr)


## Treffer am Gegner: zählt für die Statistik und zieht Leben ab, wenn er auf diesem Rechner lebt
func _triff(s: Spieler, feind: Spieler, sch: float, kopf: bool, faust := false) -> void:
	if phase != KAMPF or not feind.greifbar() or feind.schutz > 0.0:
		return
	feind.faust = faust
	feind.getroffen_von = s.nr
	s.treffer += 1
	s.schaden += minf(sch, 100.0)
	if kopf:
		s.koepfe += 1
	treffer.emit(s.nr, feind.nr, sch, kopf)
	if not feind.fern:
		verletze(feind, sch)


# Fliegende Geschosse

func _schiesse_ab(s: Spieler, art: int, vor: float) -> void:
	s.schutz = 0.0
	var f: Dictionary = Werte.FLUG[art]
	var geworfen := art == Werte.GRANATE or art == Werte.RAUCH
	var r := 0.0 if art in [Werte.MESSER, Werte.PFANNE] or geworfen else streuung(s) * sqrt(zufall.randf())
	var t := zufall.randf() * TAU
	var d := s.blick(float(f["hoch"]) + r * sin(t), r * cos(t))
	_geschoss_nr += 1
	var g := Geschoss.new()
	g.kennung = _geschoss_nr
	g.nr = s.nr
	g.art = art
	g.ort = s.auge() + d * vor - Vector3(0, 0.045, 0)
	g.tempo = d * Werte.WURF + Vector3(s.tempo.x * 0.5, 1.4, s.tempo.z * 0.5) if geworfen else d * float(f["tempo"])
	geschosse.append(g)
	wurf.emit(g)


## Geschoss des anderen Rechners. Hier fliegt es nur zum Ansehen, sein Ende meldet der Schütze.
func fremdes_geschoss(kennung: int, art: int, ort: Vector3, tempo: Vector3, nr := -1) -> void:
	if geschosse.size() > 12 * spieler.size():
		return
	var g := Geschoss.new()
	g.fern = true
	g.kennung = kennung
	g.nr = nr if nr >= 0 else 1 if spieler[1].fern else 0
	g.art = art
	g.ort = ort
	g.tempo = tempo.limit_length(Werte.FLUG[art]["tempo"])
	spieler[g.nr].schutz = 0.0
	geschosse.append(g)
	wurf.emit(g)


func fremdes_ende(kennung: int, was: int, ort: Vector3, n: Vector3, nr := -1) -> void:
	for g in geschosse:
		if g.fern and g.kennung == kennung and (nr < 0 or g.nr == nr):
			g.ort = ort
			_beende(g, was, n)
			return


func _beende(g: Geschoss, was: int, n: Vector3) -> void:
	if was == Geschoss.NEBEL:
		wolken.append([g.ort, 0.0, karte.rauch_weit, Werte.RAUCH_DAUER])
	if was == Geschoss.STECKT:
		g.steckt = true
		g.mit = karte.tempo_bei(g.ort, 0.1)
		g.t = 0.0
	else:
		geschosse.erase(g)
	geschoss_ende.emit(g, was, n)


func _fliege(h: float) -> void:
	for i in range(geschosse.size() - 1, -1, -1):
		var g := geschosse[i]
		g.t += h
		var s := spieler[g.nr]
		if g.steckt:
			g.ort.x += g.mit * h if phase == KAMPF else 0.0
			if absf(g.ort.x) > karte.halb_x:  # mit dem Floß davongefahren
				g.steckt = false
				_beende(g, Geschoss.WEG, Vector3.UP)
				continue
			if not g.fern and s.lebt and g.t > 0.5:
				_hebe_auf(s, g)
			continue
		if g.art == Werte.GRANATE or g.art == Werte.RAUCH:
			_rolle(g, s, h)
			continue
		var f: Dictionary = Werte.FLUG[g.art]
		g.tempo.y -= float(f["fall"]) * h
		var l := g.tempo.length()
		var d := g.tempo / maxf(l, 0.001)
		var weit := l * h
		var wand := karte.strahl(g.ort, d, weit + 0.05, g.art != Werte.RAKETE)
		var nah: bool = wand["t"] < weit + 0.05
		var mensch := {} if g.matt else _trifft_wen(s, g.ort, d, wand["t"], f["dick"])
		var feind: Spieler = mensch.get("wen")
		var trifft: bool = mensch and float(mensch["t"]) < weit + 0.05
		# Abprallen rechnen beide Rechner gleich, das Ende meldet der Schütze
		if trifft and g.art != Werte.RAKETE and feind.schild_haelt(g.ort + d * float(mensch["t"]), d, mensch["kopf"]):
			g.ort += d * maxf(0.0, float(mensch["t"]) - 0.05)
			g.tempo = Vector3(-d.x * 2.5, 2.0, -d.z * 2.5)
			g.matt = true
			geblockt.emit(feind.nr, g.ort, -d)
			continue
		if g.art == Werte.PFANNE and nah and not trifft and absf((wand["n"] as Vector3).y) < 0.6 and karte.attrappe(wand["i"]) < 0:
			var n: Vector3 = wand["n"]  # bleibt nicht in der Wand stecken, sondern fällt davor zu Boden
			g.ort += d * maxf(0.0, float(wand["t"]) - 0.06)
			g.tempo = g.tempo.bounce(n) * Vector3(0.2, 0.5, 0.2)
			g.matt = true
			abprall.emit(g)
			continue
		if g.fern:  # an der Wand warten, bis der Schütze das Ende meldet
			if not nah:
				g.ort += d * weit
			if g.t > 6.0:
				_beende(g, Geschoss.WEG, Vector3.UP)
			continue
		if trifft:
			g.ort += d * float(mensch["t"])
			var kopf: bool = mensch["kopf"] and g.art == Werte.BOLZEN
			_beende(g, Geschoss.KNALL if g.art == Werte.RAKETE else Geschoss.FLEISCH, -d)
			_triff(s, feind, float(f["schaden"]) * (Werte.KOPF if kopf else 1.0), kopf)
			if g.art == Werte.RAKETE:
				_knall(g, s, feind)
		elif nah and karte.ist_luft(wand["i"]):  # unsichtbare Grenze: fällt davor zu Boden
			g.tempo.x *= -0.05
			g.tempo.z *= -0.05
			g.ort.y = maxf(0.02, g.ort.y + g.tempo.y * h)
		elif nah:
			var n: Vector3 = wand["n"]
			g.ort += d * maxf(0.0, float(wand["t"]) - (0.1 if g.art == Werte.RAKETE else 0.0))
			if g.art == Werte.RAKETE:
				_beende(g, Geschoss.KNALL, n)
				_brich_um(g.ort, 3.2, g.nr)
				_knall(g, s)
			elif karte.attrappe(wand["i"]) >= 0:  # durchschlägt das Standbild und fällt dahinter
				brich(karte.attrappe(wand["i"]), g.nr)
				g.tempo.x *= 0.35
				g.tempo.z *= 0.35
			elif karte.abgrund(g.ort.x, 0.0, g.ort.z, 0.05):
				_beende(g, Geschoss.WEG, n)
			elif g.art == Werte.PFANNE and n.y < 0.6:  # unter einer Decke oder an einem Standbild
				g.tempo = Vector3(0, minf(0.0, g.tempo.y), 0)
				g.matt = true
			else:
				_beende(g, Geschoss.WEG if g.art == Werte.PFANNE and not _erreichbar(g.ort) else Geschoss.STECKT, n)
		else:
			g.ort += d * weit
			if g.t > 5.0:
				_beende(g, Geschoss.WEG, Vector3.UP)


## Granate und Rauch: prallen ab und rollen aus. Beide Rechner rechnen gleich, das Ende meldet der Werfer.
func _rolle(g: Geschoss, s: Spieler, h: float) -> void:
	g.tempo.y -= 13.0 * h
	if karte.einheiten and phase == KAMPF:
		var mit := karte.tempo_bei(g.ort - Vector3(0, 0.06, 0), 0.08)
		if mit != 0.0 or g.ort.y < 0.2:
			g.mit = mit
		if not karte.stoesst(g.ort + Vector3(g.mit * h, 0.0, 0.0), 0.07):
			g.ort.x += g.mit * h
	for ax in 3:
		var q := g.ort
		q[ax] += g.tempo[ax] * h
		if (ax == 1 and q.y < 0.07) or karte.stoesst(q, 0.07):
			if absf(g.tempo[ax]) > 1.5:
				abprall.emit(g)
			g.tempo[ax] *= -0.42
			g.tempo.x *= 0.82
			g.tempo.z *= 0.82
		else:
			g.ort = q
	if g.fern:
		if g.t > 6.0:
			_beende(g, Geschoss.WEG, Vector3.UP)
	elif g.art == Werte.GRANATE and g.t > Werte.GRANATE_ZEIT:
		_beende(g, Geschoss.KNALL, Vector3.UP)
		_brich_um(g.ort, 5.0, s.nr)
		var o := g.ort + Vector3(0, 0.25, 0)
		var toetet := false
		var selbst := granatenschaden(s.brust().distance_to(g.ort)) if s.lebt and karte.frei(o, s.brust()) else 0.0
		for f in feinde(s.nr):
			var sch := granatenschaden(f.brust().distance_to(g.ort)) if f.lebt and karte.frei(o, f.brust()) else 0.0
			if sch > 0.0:
				_triff(s, f, sch, false)
			toetet = toetet or sch >= Werte.LEBEN
		if toetet:  # erwischt es beide, zählt der Kill des Werfers
			return
		if selbst >= Werte.LEBEN:
			verletze(s, selbst)
		elif selbst > 0.0 and phase == KAMPF:  # am Rand nur 40 % und nie tödlich
			s.leben = maxf(minf(s.leben, 1.0), s.leben - selbst * 0.4)
			s.treffer_t = 0.0
	elif g.art == Werte.RAUCH and g.t > Werte.RAUCH_ZEIT and (g.tempo.length() < 2.5 or g.t > Werte.RAUCH_ZEIT + 1.4):
		_beende(g, Geschoss.NEBEL, Vector3.UP)


## Scharfe Granaten, die s gerade verletzen würden: nah genug und keine Wand dazwischen.
## Die eigene zählt erst, wenn sie die Hand verlassen hat und noch in der Nähe ist.
func nahe_granaten(s: Spieler) -> Array[Geschoss]:
	var aus: Array[Geschoss] = []
	if not s.lebt or phase != KAMPF:
		return aus
	for g in geschosse:
		if g.art == Werte.GRANATE and (g.nr % 2 != s.nr % 2 or g.nr == s.nr and g.t > 0.6) and granatenschaden(s.brust().distance_to(g.ort)) > 0.0 and karte.frei(g.ort + Vector3(0, 0.25, 0), s.brust()):
			aus.append(g)
	return aus


static func granatenschaden(weit: float) -> float:
	if weit <= Werte.GRANATE_TOD:
		return Werte.FLUG[Werte.GRANATE]["schaden"]
	if weit >= Werte.GRANATE_WEIT:
		return 0.0
	return lerpf(Werte.GRANATE_RAND[0], Werte.GRANATE_RAND[1], inverse_lerp(Werte.GRANATE_TOD, Werte.GRANATE_WEIT, weit))


static func wolken_radius(w: Array) -> float:
	var auf := 1.0 - pow(1.0 - minf(1.0, w[1] / 1.1), 3.0)
	return float(w[2]) * auf * sqrt(clampf((float(w[3]) - float(w[1])) / 1.6, 0.0, 1.0))


## Geht der Blick von a nach b durch genug Rauch? Kugeln hält Rauch nie auf.
func dicht(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	var l := maxf(d.length(), 1e-5)
	d /= l
	for w in wolken:
		var r := wolken_radius(w)
		var c: Vector3 = w[0] + Vector3(0, 1, 0) - a
		var m := c.dot(d)
		var q := r * r - (c.length_squared() - m * m)
		if q > 0.0 and minf(l, m + sqrt(q)) - maxf(0.0, m - sqrt(q)) > 1.3:
			return true
	return false


func _hebe_auf(s: Spieler, g: Geschoss) -> void:
	var weg := g.ort - s.ort
	if Vector2(weg.x, weg.z).length() > 1.25 or weg.y < -0.6 or weg.y > 3.0:
		return
	if g.art == Werte.MESSER and s.waffe["nahkampf"] or g.art == Werte.PFANNE and s.waffe["id"] == "karpfen":
		s.messer = 1
	elif g.art == Werte.BOLZEN and int(s.waffe["vorrat"]) > 0:
		s.vorrat += 1
	else:
		return
	_beende(g, Geschoss.WEG, Vector3.UP)


## Explosion: trifft Gegner bei freier Sicht und schleudert den Schützen (Raketensprung). ohne: schon direkt getroffen
func _knall(g: Geschoss, s: Spieler, ohne: Spieler = null) -> void:
	var nah := func(a: Spieler) -> float:
		var weit := maxf(0.0, a.brust().distance_to(g.ort) - 0.5)
		var o := g.ort + Vector3(0, 0.1, 0)
		if weit >= Werte.KNALL_WEIT or not (karte.frei(o, a.brust()) or karte.frei(o, a.auge())):
			return 0.0
		return 1.0 - weit / Werte.KNALL_WEIT * 0.7
	for f in feinde(s.nr):
		var wucht: float = nah.call(f) if f.lebt and f != ohne else 0.0
		if wucht > 0.0:
			_triff(s, f, Werte.KNALL_SCHADEN * wucht, false)
	var k: float = nah.call(s) if s.lebt else 0.0
	if k > 0.0:
		if phase == KAMPF:  # nie tödlich
			s.leben = maxf(minf(s.leben, 1.0), s.leben - Werte.KNALL_SELBST * k)
			s.treffer_t = 0.0
		var r := (s.brust() - g.ort).normalized()
		s.tempo.x += r.x * 6.0 * k
		s.tempo.z += r.z * 6.0 * k
		s.tempo.y = maxf(s.tempo.y, 7.5 * k)
		s.boden = false
		s.schwung = 0.4


## Schaden am eigenen Spieler (oder an der Übungsfigur).
func verletze(s: Spieler, sch: float) -> void:
	if phase != KAMPF or not s.lebt:
		return
	s.leben -= sch
	s.treffer_t = 0.0
	if s.leben <= 0.01:
		s.leben = 0.0
		s.lebt = false
		s.tod_t = 0.0
		tod.emit(s.nr)
		zaehle_tod(s.nr, s.getroffen_von)
