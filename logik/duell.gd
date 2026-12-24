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

enum { WARTEN, COUNTDOWN, KAMPF, PAUSE, ENDE }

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
var zufall := RandomNumberGenerator.new()


func _init(k: Karte) -> void:
	karte = k
	zufall.randomize()


func beginne() -> void:
	punkte = [0, 0]
	runde = 0
	sieger = -1
	seite = zufall.randi() % 2
	for s in spieler:
		s.schuesse = 0
		s.treffer = 0
		s.koepfe = 0
		s.schaden = 0.0
	naechste_runde()


func naechste_runde() -> void:
	runde += 1
	seite = 1 - seite
	plaetze = [zufall.randi() % 3, zufall.randi() % 3]
	aufstellen()
	_setze(COUNTDOWN, Werte.COUNTDOWN)


func aufstellen() -> void:
	for s in spieler:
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
	else:
		_setze(PAUSE, Werte.PAUSE)


func tick(dt: float) -> void:
	dt = minf(dt, 0.1)
	if fuehrt:
		if phase == COUNTDOWN:
			uhr -= dt
			if uhr <= 0.0:
				_setze(KAMPF, 0.0)
		elif phase == PAUSE:
			uhr -= dt
			if uhr <= 0.0:
				naechste_runde()
	elif phase == COUNTDOWN or phase == PAUSE:
		uhr = maxf(0.0, uhr - dt)
	if phase == KAMPF:
		uhr += dt
	var n := maxi(1, ceili(dt / SCHRITT - 0.01))
	var h := dt / n
	for i in n:
		for s in spieler:
			if s.fern:
				continue
			if s.lebt:
				_bewege(s, h)
				_waffe(s, h)
	for s in spieler:
		if not s.lebt:
			s.tod_t += dt


static func _wickel(a: float) -> float:
	return wrapf(a, -PI, PI)


func _bewege(s: Spieler, h: float) -> void:
	var starr := phase == COUNTDOWN or phase == WARTEN or phase == ENDE
	var lauf := Vector2.ZERO if starr else s.lauf.limit_length(1.0)
	var basis := Werte.GEHEN
	s.rutsch_pause -= h
	var druck := s.will_ducken and not s._duck_alt
	s._duck_alt = s.will_ducken
	s.sprintet = s.will_sprint and lauf.y > 0.35 and not s.will_zielen and not s.will_feuern \
			and s.schuss_t > 0.24 and not s.gemerkt and s.laden <= 0.0 and s.rutscht <= 0.0 \
			and (s.boden or s.sprintet) and (not s.will_ducken or druck)
	var v := Vector2(s.tempo.x, s.tempo.z)
	if druck and s.boden and v.length() > basis * 1.15 and s.rutsch_pause <= 0.0:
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
	if s.rutscht > 0.0:
		v *= exp(-1.5 * h)
	elif not s.boden or (s.will_springen and not starr):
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
	if s.will_springen and s.boden and not starr:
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
		elif top - p.y <= steig and (war or s.tempo.y < 2.5) and karte.hoechste(p.x, top + 0.002, p.z, hoch) < 0.0:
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
		elif war and s.rutscht <= 0.0:  # Stufe hinunter: am Boden bleiben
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
	s.hub *= exp(-14.0 * h)
	s.ort.x = clampf(s.ort.x, -karte.halb_x + 0.35, karte.halb_x - 0.35)
	s.ort.z = clampf(s.ort.z, -karte.halb_z + 0.35, karte.halb_z - 0.35)
	s.tempo.x = v.x
	s.tempo.z = v.y
	if s.boden and s.rutscht <= 0.0:
		s.schritt += v.length() * h
		if s.schritt > (2.5 if s.sprintet else 1.9):
			s.schritt = 0.0
			if s.duck < 0.5:
				schritt.emit(s.nr)
	s.treffer_t += h
	if phase == KAMPF and s.treffer_t > Werte.REGEN_WARTEN:
		s.leben = minf(Werte.LEBEN, s.leben + Werte.REGEN * Werte.LEBEN * h)


func streuung(s: Spieler) -> float:
	var w := Werte.WOLF
	var m := clampf(s.flach() / Werte.GEHEN, 0.0, 1.4)
	var frei: float = w["huefte"] * (1.0 + 0.55 * m) + s.streu
	var ziel_: float = w["visier"] * (1.0 + 0.8 * m) + s.streu * 0.25
	return lerpf(frei, ziel_, s.anlegen) * (1.0 if s.boden else 1.5) * (1.0 - 0.22 * s.duck)


func _waffe(s: Spieler, h: float) -> void:
	var w := Werte.WOLF
	s.pause -= h
	s.schuss_t += h
	s.streu *= exp(-7.0 * h)
	s.rueck *= exp(-(8.0 if s.schuss_t > 0.11 else 1.6) * h)
	s.hebt = clampf(s.hebt + (h / 0.2 if s.sprintet else -h / float(w["heben"])), 0.0, 1.0)
	var bereit := s.hebt < 0.3
	var zielt := s.will_zielen and not s.sprintet and s.laden <= 0.0
	s.anlegen = clampf(s.anlegen + (h if zielt else -h * 1.25) / float(w["anlegen"]), 0.0, 1.0)
	if s.laden > 0.0:
		s.laden -= h
		if s.laden <= 0.0:
			s.munition = w["magazin"]
	if phase != KAMPF:
		s._feuer_alt = s.will_feuern
		return
	if s.will_laden and s.laden <= 0.0 and s.munition < int(w["magazin"]):
		_lade(s)
	if s.will_feuern and not bereit and s.laden <= 0.0:
		s.gemerkt = true  # Druck merken, bis die Waffe oben ist
	elif (s.will_feuern or s.gemerkt) and s.pause <= 0.0 and s.laden <= 0.0:
		if bereit:
			if s.munition > 0:
				_feuere(s)
			elif not s._feuer_alt:
				leer.emit(s.nr)
			s.gemerkt = false
	if s.munition <= 0 and s.laden <= 0.0 and s.pause < -0.12:
		_lade(s)
	s._feuer_alt = s.will_feuern


func _lade(s: Spieler) -> void:
	s.laden = Werte.WOLF["nachladen"]
	laedt.emit(s.nr)


func _feuere(s: Spieler) -> void:
	var w := Werte.WOLF
	var feind := spieler[1 - s.nr]
	# Restzeit mitnehmen, damit die Feuerrate nicht von der Bildrate abhängt
	s.pause = 60.0 / float(w["rpm"]) + (s.pause if s.pause > -SCHRITT * 1.5 else 0.0)
	s.munition -= 1
	s.schuesse += 1
	s.schuss_t = 0.0
	var r := streuung(s) * sqrt(zufall.randf())
	var t := zufall.randf() * TAU
	var o := s.auge()
	var d := s.blick(r * sin(t), r * cos(t))
	var wand := karte.strahl(o, d, 90.0)
	var mensch := feind.getroffen(o, d, wand["t"]) if feind.lebt else {}
	var weit: float = mensch["t"] if mensch else wand["t"]
	schuss.emit(s.nr, [o + d * weit, Vector3.ZERO if mensch else wand["n"], 1 if mensch else (2 if wand["i"] == -2 else 0)])
	s.rueck.x += float(w["stoss"]) * zufall.randf_range(0.8, 1.15) * lerpf(1.0, 0.82, s.anlegen)
	s.rueck.y += float(w["seite"]) * zufall.randf_range(-1.0, 1.0)
	s.streu = minf(s.streu + float(w["huefte"]) * 0.16, float(w["huefte"]) * 0.8)
	if mensch:
		var abfall := lerpf(1.0, w["rest"], clampf((weit - float(w["nah"])) / (float(w["fern"]) - float(w["nah"])), 0.0, 1.0))
		var sch: float = float(w["schaden"]) * (Werte.KOPF if mensch["kopf"] else 1.0) * abfall
		s.treffer += 1
		s.schaden += sch
		if mensch["kopf"]:
			s.koepfe += 1
		treffer.emit(s.nr, feind.nr, sch, mensch["kopf"])
		if not feind.fern:
			verletze(feind, sch)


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
