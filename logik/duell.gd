class_name Duell
extends RefCounted
## Regeln, Bewegung und Waffen. Kennt weder Grafik noch Netz und läuft auch ohne Bild.
## Der Gastgeber führt die Partie (fuehrt = true): Phasen, Punkte, Runden.
## Jeder Rechner bewegt seinen eigenen Spieler und rechnet seine eigenen Treffer aus.

signal phase_neu(phase: int)
signal schuss(nr: int, enden: Array)
signal treffer(von_nr: int, an_nr: int, schaden: float, kopf: bool)
signal tod(nr: int)
signal laedt(nr: int)
signal leer(nr: int)
signal sprung(nr: int)
signal landung(nr: int, wucht: float)
signal schritt(nr: int)
signal rutscht(nr: int)
signal stich(nr: int, trifft: bool)
signal wurf(g: Geschoss)
## art siehe Geschoss: STECKT, FLEISCH, KNALL oder WEG (aufgehoben)
signal geschoss_ende(g: Geschoss, art: int, normale: Vector3)
signal abprall(g: Geschoss)
signal platsch(nr: int, stark: bool)
## nr = Nummer in Karte.attrappen, von_nr = wer sie zerschossen hat
signal bricht(nr: int, von_nr: int)
signal haken_los(nr: int)
signal haken_fest(nr: int)

enum { WARTEN, COUNTDOWN, KAMPF, PAUSE, ENDE, WAHL, ENTHUELLT }

const SCHRITT := 1.0 / 120.0

var karte: Karte
var spieler: Array[Spieler] = [Spieler.new(0), Spieler.new(1)]
var fuehrt := true
var phase := WARTEN
var uhr := 0.0
var runde := 0
var punkte := [0, 0]
var seite := 0
var plaetze := [0, 0]
var sieger := -1
var ziel := Werte.SIEGKILLS
var gemischt := true
## Je Waffen-Stufe, welche der möglichen Waffen in diesem Duell gilt
var auswahl: Array[int] = [0, 0, 0, 0, 0, 0]
## tribut-Wahl: wer wählt, wen es trifft und welche Reihe es wurde
var waehler := -1
var opfer := -1
var reihe := -1
var geschosse: Array[Geschoss] = []
var _geschoss_nr := 0
## Rauch- und Dampfwolken: [Ort, Alter, Radius, Dauer]
var wolken: Array[Array] = []
var _dampf_nr := -1
var zufall := RandomNumberGenerator.new()


func _init(k: Karte) -> void:
	karte = k
	zufall.randomize()


func beginne() -> void:
	punkte = [0, 0]
	runde = 0
	sieger = -1
	seite = zufall.randi() % 2
	for i in 6:
		auswahl[i] = zufall.randi() % (Werte.WAFFEN_STUFEN[i] as Array).size() if gemischt else 0
	for s in spieler:
		s.stufen = [0, 0, 0]
		s.schuesse = 0
		s.treffer = 0
		s.koepfe = 0
		s.schaden = 0.0
	naechste_runde()


func waffe_der_stufe(stufe: int) -> String:
	var l: Array = Werte.WAFFEN_STUFEN[stufe]
	return l[clampi(auswahl[stufe], 0, l.size() - 1)]


func naechste_runde() -> void:
	runde += 1
	waehler = -1
	opfer = -1
	reihe = -1
	seite = 1 - seite
	plaetze = [zufall.randi() % 3, zufall.randi() % 3]
	aufstellen()
	_setze(COUNTDOWN, Werte.COUNTDOWN)


## Der ganze Stand der Partie als Nachricht. Der Gast übernimmt ihn mit uebernimm().
func als_nachricht() -> Dictionary:
	var st := [0, 0]
	for i in 2:
		for r in 3:
			st[i] = st[i] * 6 + spieler[i].stufen[r]
	var w := 0
	for v in auswahl:
		w = w * 3 + v
	return {"phase": phase, "uhr": uhr, "runde": runde, "seite": seite, "p0": plaetze[0], "p1": plaetze[1], "k0": punkte[0], "k1": punkte[1],
		"sieger": sieger, "ziel": ziel, "s0": st[0], "s1": st[1], "auswahl": w, "waehler": waehler, "opfer": opfer, "reihe": reihe}


func uebernimm(p: Dictionary) -> void:
	runde = p["runde"]
	seite = p["seite"]
	plaetze = [p["p0"], p["p1"]]
	punkte = [p["k0"], p["k1"]]
	ziel = clampi(p["ziel"], 1, 25)
	sieger = p["sieger"]
	waehler = p["waehler"]
	opfer = p["opfer"]
	reihe = p["reihe"]
	for i in 2:
		var v: int = p["s%d" % i]
		spieler[i].stufen = [v / 36, v / 6 % 6, v % 6]
	var w: int = p["auswahl"]
	for i in range(5, -1, -1):
		auswahl[i] = w % 3
		w /= 3
	if p["phase"] == COUNTDOWN:
		if punkte[0] + punkte[1] == 0:
			for s in spieler:
				s.schuesse = 0
				s.treffer = 0
				s.koepfe = 0
				s.schaden = 0.0
		aufstellen()
	_setze(p["phase"], p["uhr"])


func aufstellen() -> void:
	geschosse.clear()
	wolken.clear()
	karte.heil()
	_dampf_nr = -1
	for s in spieler:
		s.waffe = Werte.waffe(waffe_der_stufe(s.stufen[Werte.WAFFE]))
		var hier := seite if s.nr == 0 else 1 - seite
		var p: Array = karte.starts[hier][plaetze[s.nr]]
		s.neu(Vector3(p[0], p[2] if p.size() > 2 else 0.0, p[1]), PI / 2 if hier else -PI / 2)


func _setze(p: int, t: float) -> void:
	phase = p
	uhr = t
	phase_neu.emit(p)


## Nur der Gastgeber zählt Kills.
func zaehle_tod(nr: int) -> void:
	if not fuehrt or phase != KAMPF:
		return
	var k := 1 - nr
	punkte[k] += 1
	spieler[nr].lebt = false
	if punkte[k] >= ziel:
		sieger = k
		_setze(ENDE, 0.0)
		return
	# Klassisch: Der Killer wird schwächer, der Getötete wählt die Reihe
	waehler = nr
	opfer = k
	reihe = -1
	if spieler[k].stufen.min() < Werte.TIEFSTE:
		_setze(WAHL, Werte.WAHL)
	else:
		waehler = -1
		opfer = -1
		_setze(PAUSE, Werte.PAUSE)


func waehlbar(r: int) -> bool:
	return opfer >= 0 and r >= 0 and r < 3 and spieler[opfer].stufen[r] < Werte.TIEFSTE


## Nur der Gastgeber entscheidet. wer: wessen Wunsch das ist
func waehle(wer: int, r: int) -> bool:
	if not fuehrt or phase != WAHL or wer != waehler or not waehlbar(r):
		return false
	spieler[opfer].stufen[r] += 1
	reihe = r
	_setze(ENTHUELLT, Werte.ENTHUELLUNG)
	return true


func _waehle_zufall() -> void:
	var l := range(3).filter(waehlbar)
	waehle(waehler, l[zufall.randi() % l.size()])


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
	elif phase != KAMPF:
		uhr = maxf(0.0, uhr - dt)
	if phase == KAMPF:
		uhr += dt
		if karte.dampf and int(uhr / Werte.DAMPF_ALLE) != _dampf_nr:  # Badehaus: abwechselnd aus den Quellen
			_dampf_nr = int(uhr / Werte.DAMPF_ALLE)
			wolken.append([karte.dampf[_dampf_nr % karte.dampf.size()], 0.0, Werte.RAUCH_WEIT, Werte.RAUCH_DAUER])
	var n := maxi(1, ceili(dt / SCHRITT - 0.01))
	var h := dt / n
	for i in n:
		for s in spieler:
			if s.fern:
				continue
			if s.lebt:
				_bewege(s, h)
				_waffe(s, h)
		_fliege(h)
	for i in range(wolken.size() - 1, -1, -1):
		wolken[i][1] += dt
		if wolken[i][1] > wolken[i][3]:
			wolken.remove_at(i)
	for s in spieler:
		if not s.lebt:
			s.tod_t += dt
			s.haken = null
		s.dach_t = s.dach_t + dt if s.lebt and s.boden and s.ort.y > karte.dach_ab else 0.0


## Weiß der Gegner, wo dieser Spieler steckt? Nach langer Runde oder wenn er zu lange auf dem Dach steht.
func geortet(nr: int) -> bool:
	return phase == KAMPF and spieler[nr].lebt and (uhr > karte.ortung or spieler[nr].dach_t > Werte.DACH_ZEIT)


static func _wickel(a: float) -> float:
	return wrapf(a, -PI, PI)


func _bewege(s: Spieler, h: float) -> void:
	var starr := phase == COUNTDOWN or phase == WARTEN or phase == ENDE
	var lauf := Vector2.ZERO if starr else s.lauf.limit_length(1.0)
	var nass := karte.nass(s.ort.x, s.ort.y, s.ort.z)
	var basis := s.grundtempo() * nass
	if (nass < 1.0) != s.im_wasser:
		s.im_wasser = nass < 1.0
		if s.im_wasser:
			platsch.emit(s.nr, s.tempo.y < -3.0)
	s.schwung -= h
	s.haken_t -= h
	if s.will_haken and not s._haken_alt and phase == KAMPF:
		if s.haken:
			_loese(s, 0.8)
		else:
			_wirf_haken(s)
	s._haken_alt = s.will_haken
	var zieht := _ziehe(s, h)
	var vorher := s.ort
	s.rutsch_pause -= h
	var druck := s.will_ducken and not s._duck_alt
	s._duck_alt = s.will_ducken
	s.sprintet = s.will_sprint and s.kann_sprinten() and not zieht and lauf.y > 0.35 and not s.will_zielen and not s.will_feuern \
			and s.schuss_t > 0.24 and not s.gemerkt and s.laden <= 0.0 and s.rutscht <= 0.0 \
			and (s.boden or s.sprintet) and (not s.will_ducken or druck)
	var v := Vector2(s.tempo.x, s.tempo.z)
	if druck and s.boden and s.kann_rutschen() and v.length() > basis * 1.15 and s.rutsch_pause <= 0.0:
		s.rutscht = Werte.RUTSCH_DAUER
		s.rutsch_pause = Werte.RUTSCH_PAUSE
		v = v.normalized() * basis * Werte.SPRINT * Werte.RUTSCH_SCHUB
		rutscht.emit(s.nr)
	if s.rutscht > 0.0:
		s.rutscht -= h
		if not s.will_ducken:
			s.rutscht = minf(s.rutscht, 0.05)
	var tief := s.will_ducken or s.rutscht > 0.0
	if not tief and s.duck > 0.02 and karte.hoechste(s.ort.x, s.ort.y + 0.02, s.ort.z, Werte.HOEHE) >= 0.0:
		tief = true
	s.duck = move_toward(s.duck, 1.0 if tief else 0.0, h * 9.0)

	var schnell := basis * (Werte.SPRINT if s.sprintet else 1.0)
	schnell *= lerpf(1.0, Werte.DUCKEN, 0.0 if s.rutscht > 0.0 else s.duck)
	schnell *= lerpf(1.0, Werte.ZIELEN, s.anlegen) * (Werte.RUECKWAERTS if lauf.y < 0.0 else 1.0)
	var si := sin(s.yaw)
	var co := cos(s.yaw)
	var wunsch := Vector2(lauf.x * co - lauf.y * si, -lauf.x * si - lauf.y * co) * schnell
	var spitze := basis * Werte.SPRINT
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
			var neu := maxf(0.0, tv - 16.0 * h) if kehrt else minf(maxf(tv, spitze), tv + 6.0 * h)
			if neu < 0.4:
				v = wunsch.normalized() * 0.5
			else:
				v = Vector2.from_angle(v.angle() + (0.0 if kehrt else clampf(dreh, -5.2 * h, 5.2 * h))) * neu
	else:
		v += (wunsch - v) * (1.0 - exp(-17.0 * h))
	if s.will_springen and not s._sprung_alt and zieht:
		_loese(s, 0.95)
		zieht = false
		v = Vector2(s.tempo.x, s.tempo.z)
		s.tempo.y = maxf(s.tempo.y, 0.0) * 0.5 + 5.0
		sprung.emit(s.nr)
	elif springt and s.boden:
		var tv := v.length()
		if wunsch.length() > 0.01:
			var neu := tv * 0.95 if tv > spitze else minf(spitze, maxf(tv, basis) * 1.1)
			var alt := v / tv if tv > 0.1 else Vector2.ZERO
			v = alt.lerp(wunsch.normalized(), 0.7).normalized() * neu
		s.tempo.y = Werte.SPRUNG
		s.boden = false
		s.rutscht = 0.0
		sprung.emit(s.nr)
	s._sprung_alt = s.will_springen
	if not zieht:
		s.tempo.y -= Werte.SCHWERKRAFT * h

	var hoch := s.hoehe()
	var war := s.boden
	var steig := Werte.STUFE if war else 0.56
	for achse in 2:
		if v[achse] == 0.0:
			continue
		var p := s.ort
		if achse == 0:
			p.x += v.x * h
		else:
			p.z += v.y * h
		var top := karte.hoechste(p.x, p.y + 0.002, p.z, hoch)
		if top < 0.0:
			s.ort = p
		elif top - p.y <= steig and (war or s.tempo.y < 2.5 or zieht) and karte.hoechste(p.x, top + 0.002, p.z, hoch) < 0.0:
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
	if karte.laufband and s.boden and s.ort.y < 0.05 and not starr:
		var nx := s.ort.x - karte.laufband * h
		if karte.hoechste(nx, 0.002, s.ort.z, hoch) < 0.0:
			s.ort.x = nx
	if karte.toedlich and phase == KAMPF and s.ort.y < 0.85 and karte.nass(s.ort.x, 0.0, s.ort.z) < 1.0:
		s.ertrunken = true
		platsch.emit(s.nr, true)
		verletze(s, 9999.0)
		return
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
	s.treffer_t += h
	if phase == KAMPF and s.treffer_t > Werte.REGEN_WARTEN:
		s.leben = minf(s.max_leben, s.leben + Werte.REGEN * s.max_leben * h)


# Enterhaken

## Sucht um das Fadenkreuz nach Halt, fliegt hin und zieht dann
func _wirf_haken(s: Spieler) -> void:
	var kann := s.kann_haken()
	if kann == 0 or s.haken_t > 0.0 or (kann == 1 and s.haken_weg):
		return
	var o := s.auge()
	var feind := spieler[1 - s.nr]
	var k := Spieler.Haken.new()
	for w: float in [0.0, 0.05, -0.05, 0.11, -0.11, 0.18, -0.18]:
		var d := s.blick(w)
		var wand := karte.strahl(o, d, Werte.HAKEN_WEIT, true)
		var weit: float = wand["t"]
		var mensch := feind.getroffen(o, d, weit, 0.12) if feind.lebt else {}
		if mensch:
			k.gegner = true
			k.ort = o + d * float(mensch["t"])
			k.t = float(mensch["t"]) / Werte.HAKEN_FLUG
			break
		if weit < Werte.HAKEN_WEIT and weit > 1.8 and not karte.ist_luft(wand["i"]):
			var n: Vector3 = wand["n"]
			k.ort = o + d * weit
			k.normale = n
			k.t = weit / Werte.HAKEN_FLUG
			var y := k.ort.y + 0.02 if n.y > 0.3 else (k.ort.y - 1.9 if n.y < -0.3 else maxf(0.0, k.ort.y - 0.9))
			var i: int = wand["i"]
			if absf(n.y) < 0.3 and i >= 0 and i < karte.fest and karte.bis[i].y - k.ort.y < 1.25 and karte.bis[i].y < 6.2:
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
		var f := spieler[1 - s.nr]
		if not f.lebt:
			_loese(s, 0.6)
			return false
		k.ort = f.ort + Vector3(0, 1.15, 0)
		k.ziel = f.ort
	var weg := k.ziel - s.ort
	var l := weg.length()
	k.alter += h
	if l < (1.5 if k.gegner else 0.55) or k.alter > 2.0:
		if k.kante:  # oben angekommen: über die Kante heben
			var n := k.normale
			_loese(s, 0.1)
			s.tempo = Vector3(-n.x * 4.6, 3.4, -n.z * 4.6)
			s.schwung = 0.3
		else:
			_loese(s, 0.25 if k.gegner else 0.6)
		return false
	s.tempo = weg / l * Werte.HAKEN_ZUG * minf(1.0, 0.45 + k.alter * 3.0)
	return true


# Waffen

func streuung(s: Spieler) -> float:
	var w := s.waffe
	if w["genau"] and s.anlegen > 0.9:
		return w["visier"]
	var am_haken := s.haken_zieht()
	var m := 0.25 if am_haken else clampf(s.flach() / Werte.GEHEN, 0.0, 1.4)
	var luft := 1.0 if s.boden else (1.15 if am_haken or s.schwung > 0.0 else 1.5)
	var frei: float = float(w["huefte"]) * (1.0 + 0.55 * m) + s.streu
	var ziel_: float = float(w["visier"]) * (1.0 + 0.8 * m) + s.streu * 0.25
	return lerpf(frei, ziel_, s.anlegen) * luft * (1.0 - 0.22 * s.duck)


func _waffe(s: Spieler, h: float) -> void:
	var w := s.waffe
	var nahkampf: bool = w["nahkampf"]
	s.pause -= h
	s.schuss_t += h
	s.streu *= exp(-7.0 * h)
	s.rueck *= exp(-(8.0 if s.schuss_t > 0.11 else 1.6) * h)
	s.hebt = clampf(s.hebt + (h / 0.2 if s.sprintet else -h / float(w["heben"])), 0.0, 1.0)
	var bereit := nahkampf or s.hebt < 0.3
	var zielt := s.will_zielen and not s.sprintet and s.laden <= 0.0 and not nahkampf
	s.anlegen = clampf(s.anlegen + (h if zielt else -h * 1.25) / float(w["anlegen"]) * s.tempo_wert(), 0.0, 1.0)
	if s.laden > 0.0:
		s.laden -= h
		if s.laden <= 0.0:
			s.munition = w["magazin"]
			if int(w["vorrat"]) > 0:
				s.vorrat -= 1
	var druck := s.will_feuern and not s._feuer_alt
	var wirft := s._wurf_alt and not s.will_werfen
	var raucht := s._rauch_alt and not s.will_rauch
	s._feuer_alt = s.will_feuern
	s._wurf_alt = s.will_werfen
	s._rauch_alt = s.will_rauch
	s.holt_aus = 0
	if phase != KAMPF:
		s.salve = 0
		s.gemerkt = false
		return
	if s.will_werfen:
		s.holt_aus = (Werte.MESSER if s.messer > 0 else 0) if nahkampf else (Werte.GRANATE if s.granaten > 0 else 0)
	elif s.will_rauch and s.rauch > 0:
		s.holt_aus = Werte.RAUCH
	if wirft and nahkampf and s.messer > 0:
		s.messer -= 1
		s.pause = maxf(s.pause, 0.35)
		s.schuesse += 1
		_schiesse_ab(s, Werte.MESSER, 0.3)
	elif wirft and not nahkampf and s.granaten > 0:
		s.granaten -= 1
		_schiesse_ab(s, Werte.GRANATE, 0.5)
	if raucht and s.rauch > 0:
		s.rauch -= 1
		_schiesse_ab(s, Werte.RAUCH, 0.5)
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
		var ruft: bool = s.will_feuern and (w["auto"] or druck)
		if ruft and (not bereit or (s.pause > 0.0 and s.pause < 0.16 and druck)):
			s.gemerkt = true  # Druck merken, bis die Waffe oben oder wieder schussbereit ist
		elif (ruft or s.gemerkt) and bereit and s.pause <= 0.0:
			s.gemerkt = false
			if nahkampf:
				_stich(s)
			elif s.munition > 0:
				_feuere(s)
				s.salve = int(w["salve"]) - 1
			elif druck:
				leer.emit(s.nr)
				_lade(s)
	if not nahkampf and s.munition <= 0 and s.laden <= 0.0 and s.pause < -0.12:
		_lade(s)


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
	s.schuesse += 1
	s.schuss_t = 0.0
	if int(w["flug"]) != Werte.KUGEL:
		_schiesse_ab(s, w["flug"], 0.35)
		s.rueck.x += float(w["stoss"])
		s.rueck.y += float(w["seite"]) * zufall.randf_range(-1.0, 1.0)
		return
	var feind := spieler[1 - s.nr]
	var breit := streuung(s)
	var o := s.auge()
	var enden := []
	var getroffene := []
	var summe := 0.0
	var kopf := false
	for i in int(w["kugeln"]):
		var r := breit * sqrt(zufall.randf())
		var t := zufall.randf() * TAU
		var d := s.blick(r * sin(t), r * cos(t))
		var wand := karte.strahl(o, d, 90.0)
		var mensch := feind.getroffen(o, d, wand["t"]) if feind.lebt else {}
		var weit: float = mensch["t"] if mensch else wand["t"]
		enden.append([o + d * weit, Vector3.ZERO if mensch else wand["n"], 1 if mensch else (2 if wand["i"] == -2 else 0)])
		if mensch:
			kopf = kopf or mensch["kopf"]
			summe += float(w["schaden"]) * (Werte.KOPF if mensch["kopf"] else 1.0) * _abfall(w, weit)
		elif karte.attrappen and karte.attrappe(wand["i"]) >= 0:
			enden[-1][2] = 2  # kein Loch in der Luft, das Standbild zerspringt
			getroffene.append(karte.attrappe(wand["i"]))
	schuss.emit(s.nr, enden)
	for nr in getroffene:
		brich(nr, s.nr)
	s.rueck.x += float(w["stoss"]) * zufall.randf_range(0.8, 1.15) * lerpf(1.0, 0.82, s.anlegen)
	s.rueck.y += float(w["seite"]) * zufall.randf_range(-1.0, 1.0)
	s.streu = minf(s.streu + float(w["huefte"]) * 0.16, float(w["huefte"]) * 0.8)
	if summe > 0.0:
		_triff(s, feind, summe, kopf and int(w["kugeln"]) == 1)


func _stich(s: Spieler) -> void:
	var w := s.waffe
	var feind := spieler[1 - s.nr]
	s.pause = 60.0 / float(w["rpm"])
	s.schuesse += 1
	s.schuss_t = 0.0
	var weg := feind.ort - s.ort
	var flach := Vector2(weg.x, weg.z)
	var vor := Vector2(-sin(s.yaw), -cos(s.yaw))
	var trifft := feind.lebt and flach.length() < float(w["nah"]) and absf(weg.y) < 1.5 \
			and (flach.length() < 0.9 or flach.normalized().dot(vor) > 0.72) and karte.frei(s.auge(), feind.brust())
	stich.emit(s.nr, trifft)
	s.rueck.x += 0.01
	if trifft:
		_triff(s, feind, w["schaden"], false)
	elif karte.attrappen:
		var v := s.blick()
		var wand := karte.strahl(s.auge() - Vector3(0, 0.3, 0), Vector3(v.x, minf(0.0, v.y), v.z).normalized(), float(w["nah"]))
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
func _triff(s: Spieler, feind: Spieler, sch: float, kopf: bool) -> void:
	if phase != KAMPF or not feind.lebt:
		return
	s.treffer += 1
	s.schaden += minf(sch, 100.0)
	if kopf:
		s.koepfe += 1
	treffer.emit(s.nr, feind.nr, sch, kopf)
	if not feind.fern:
		verletze(feind, sch)


# Fliegende Geschosse

func _schiesse_ab(s: Spieler, art: int, vor: float) -> void:
	var f: Dictionary = Werte.FLUG[art]
	var geworfen := art == Werte.GRANATE or art == Werte.RAUCH
	var r := 0.0 if art == Werte.MESSER or geworfen else streuung(s) * sqrt(zufall.randf())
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
func fremdes_geschoss(kennung: int, art: int, ort: Vector3, tempo: Vector3) -> void:
	if geschosse.size() > 24:
		return
	var g := Geschoss.new()
	g.fern = true
	g.kennung = kennung
	g.nr = 1 if spieler[1].fern else 0
	g.art = art
	g.ort = ort
	g.tempo = tempo.limit_length(Werte.FLUG[art]["tempo"])
	geschosse.append(g)
	wurf.emit(g)


func fremdes_ende(kennung: int, was: int, ort: Vector3, n: Vector3) -> void:
	for g in geschosse:
		if g.fern and g.kennung == kennung:
			g.ort = ort
			_beende(g, was, n)
			return


func _beende(g: Geschoss, was: int, n: Vector3) -> void:
	if was == Geschoss.NEBEL:
		wolken.append([g.ort, 0.0, Werte.RAUCH_WEIT, Werte.RAUCH_DAUER])
	if was == Geschoss.STECKT:
		g.steckt = true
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
		if g.fern:  # an der Wand warten, bis der Schütze das Ende meldet
			if not nah:
				g.ort += d * weit
			if g.t > 6.0:
				_beende(g, Geschoss.WEG, Vector3.UP)
			continue
		var feind := spieler[1 - g.nr]
		var mensch := feind.getroffen(g.ort, d, wand["t"], f["dick"]) if feind.lebt else {}
		if mensch and float(mensch["t"]) < weit + 0.05:
			g.ort += d * float(mensch["t"])
			var kopf: bool = mensch["kopf"] and g.art == Werte.BOLZEN
			_beende(g, Geschoss.KNALL if g.art == Werte.RAKETE else Geschoss.FLEISCH, -d)
			_triff(s, feind, float(f["schaden"]) * (Werte.KOPF if kopf else 1.0), kopf)
			if g.art == Werte.RAKETE:
				_knall(g, s, null)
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
				_knall(g, s, feind)
			elif karte.attrappe(wand["i"]) >= 0:  # durchschlägt das Standbild und fällt dahinter
				brich(karte.attrappe(wand["i"]), g.nr)
				g.tempo.x *= 0.35
				g.tempo.z *= 0.35
			elif karte.abgrund(g.ort.x, 0.0, g.ort.z, 0.05):
				_beende(g, Geschoss.WEG, n)
			else:
				_beende(g, Geschoss.STECKT, n)
		else:
			g.ort += d * weit
			if g.t > 5.0:
				_beende(g, Geschoss.WEG, Vector3.UP)


## Granate und Rauch: prallen ab und rollen aus. Beide Rechner rechnen gleich, das Ende meldet der Werfer.
func _rolle(g: Geschoss, s: Spieler, h: float) -> void:
	g.tempo.y -= 13.0 * h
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
	if karte.laufband and g.ort.y < 0.16:
		g.ort.x = maxf(-karte.halb_x + 0.2, g.ort.x - karte.laufband * h)
	if g.fern:
		if g.t > 6.0:
			_beende(g, Geschoss.WEG, Vector3.UP)
	elif g.art == Werte.GRANATE and g.t > Werte.GRANATE_ZEIT:
		_beende(g, Geschoss.KNALL, Vector3.UP)
		_brich_um(g.ort, 3.6, s.nr)
		var o := g.ort + Vector3(0, 0.25, 0)
		for a in spieler:
			var weit := a.brust().distance_to(g.ort)
			if not a.lebt or weit >= Werte.GRANATE_WEIT or not karte.frei(o, a.brust()):
				continue
			var sch := float(Werte.FLUG[Werte.GRANATE]["schaden"]) * (1.0 - weit / Werte.GRANATE_WEIT * 0.85)
			if a != s:
				_triff(s, a, sch, false)
			elif phase == KAMPF:  # eigene Granate: 40 % und nie tödlich
				a.leben = maxf(minf(a.leben, 1.0), a.leben - sch * 0.4)
				a.treffer_t = 0.0
	elif g.art == Werte.RAUCH and g.t > Werte.RAUCH_ZEIT and (g.tempo.length() < 2.5 or g.t > Werte.RAUCH_ZEIT + 1.4):
		_beende(g, Geschoss.NEBEL, Vector3.UP)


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
	if g.art == Werte.MESSER and s.waffe["nahkampf"]:
		s.messer = 1
	elif g.art == Werte.BOLZEN and int(s.waffe["vorrat"]) > 0:
		s.vorrat += 1
	else:
		return
	_beende(g, Geschoss.WEG, Vector3.UP)


## Explosion: trifft den Gegner bei freier Sicht und schleudert den Schützen (Raketensprung)
func _knall(g: Geschoss, s: Spieler, feind: Spieler) -> void:
	var nah := func(a: Spieler) -> float:
		var weit := maxf(0.0, a.brust().distance_to(g.ort) - 0.5)
		var o := g.ort + Vector3(0, 0.1, 0)
		if weit >= Werte.KNALL_WEIT or not (karte.frei(o, a.brust()) or karte.frei(o, a.auge())):
			return 0.0
		return 1.0 - weit / Werte.KNALL_WEIT * 0.7
	if feind and feind.lebt:
		var k: float = nah.call(feind)
		if k > 0.0:
			_triff(s, feind, Werte.KNALL_SCHADEN * k, false)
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
		zaehle_tod(s.nr)
