class_name Bot
extends RefCounted
## Ein Gegner, der wirklich kämpft. Er benutzt dieselben Tasten wie ein Mensch und weiß nur, was er sieht und hört.

const STAERKEN := {
	"leicht": {"reagiert": 0.85, "dreht": 3.0, "fehler": 0.1, "ruhig": 1.1, "kopf": 0.0, "salve": [0.2, 0.4], "pause": [0.6, 1.1], "seite": 0.3, "granate": 0.05, "klug": 0.1},
	"mittel": {"reagiert": 0.58, "dreht": 4.6, "fehler": 0.062, "ruhig": 0.75, "kopf": 0.06, "salve": [0.25, 0.55], "pause": [0.38, 0.72], "seite": 0.6, "granate": 0.2, "klug": 0.45},
	"schwer": {"reagiert": 0.36, "dreht": 7.5, "fehler": 0.038, "ruhig": 0.5, "kopf": 0.17, "salve": [0.35, 0.8], "pause": [0.2, 0.42], "seite": 0.85, "granate": 0.45, "klug": 0.8},
}
## Waffen, die mit einem Treffer töten können, bremsen den Bot, sonst wäre er unfair
const BREMSE := {"gams": 1.0, "hirsch": 1.0, "keiler": 0.9, "uhu": 0.75, "baer": 0.55, "dachs": 0.25}
const ABSTAND := {"dachs": 7.0, "baer": 3.5, "wiesel": 7.0, "gams": 15.0, "hirsch": 13.0, "falke": 14.0, "adler": 8.0}
enum { JAGEN, KAEMPFEN, VERSTECKEN }

var d: Duell
var ich: Spieler
var feind: Spieler  # auf wen er es gerade abgesehen hat, zu viert wechselt das
var staerke: Dictionary
var netz: Wegenetz
var _z := RandomNumberGenerator.new()
var _runde := -1
var _karte: Karte

var _gesehen := 0.0  # so lange ist der Gegner schon im Blick
var _verloren := 9.0
var _sieht := false
var _schau := 0.0
var _weiss := Vector3.INF  # wo der Gegner zuletzt war
var _weg: PackedVector3Array = []
var _wi := 0
var _drueben := false  # das Ziel liegt auf der anderen Floßkette
var _plan := 0.0
var _ziel := Vector3.INF
var _variante := 0
var _fehler := Vector2.ZERO
var _fehler_ziel := Vector2.ZERO
var _fehler_t := 0.0
var _seite := 1.0
var _seite_t := 0.0
var _salve := 0.3
var _pause := 0.0
var _was := JAGEN
var _kopf := false
var _fest_t := 0.0
var _fest_ort := Vector3.ZERO
var _alter := 0.0
var _duck := 0.0
var _granate_t := 4.0
var _rauch_t := 1.0
var _wirft := 0.0  # Taste noch so lange halten
var _wurf_art := 0
var _wurf_ziel := Vector2.ZERO
var _haken_t := 1.0
var _rutsch_t := 2.0
var _rutscht := 0.0
var _vorhalt := 0.0
var _attrappe_t := 2.0
var _attrappe := -1
var _attrappe_rest := 0.0
var _denkt := 2.5
var _stand := Vector3.INF  # hier erobert er die Flagge
var _an_flagge := false
var _platz := -1
var _auftritt := 0
var _spuer_t := 0.0


func _init(duell: Duell, nr: int, wie := "mittel") -> void:
	d = duell
	ich = d.spieler[nr]
	feind = d.feinde(nr)[nr / 2 % d.feinde(nr).size()]
	staerke = STAERKEN.get(wie, STAERKEN["mittel"])
	netz = Wegenetz.von(d.karte)
	_z.randomize()
	d.schuss.connect(func(wer: int, _e: Array) -> void: _hoert_schuss(wer))
	d.wurf.connect(func(g: Geschoss) -> void:
		if g.art == Werte.RAKETE:
			_hoert_schuss(g.nr))
	d.platsch.connect(func(wer: int, _s: bool) -> void:
		if wer % 2 != ich.nr % 2 and ich.ort.distance_to(d.spieler[wer].ort) < 13.0:
			_hoert(d.spieler[wer].ort))


func saat(s: int) -> void:
	_z.seed = s


func _neu() -> void:
	_runde = d.runde
	_auftritt = ich.auftritt
	_spuer_t = _z.randf()
	if _horde():
		staerke = STAERKEN[Belagerung.boss_staerke(d.runde) if ich.boss else Belagerung.STAERKE]
	_karte = d.karte  # nach der Kartenwahl kommt eine neue, ohne dass die Runde weiterzählt
	netz = Wegenetz.von(d.karte)
	netz.sperre(d.flagge)
	_waehle_stand()
	_gesehen = 0.0
	_verloren = 9.0
	_sieht = false
	_weiss = Vector3.INF
	_weg = []
	_plan = 0.0
	_ziel = Vector3.INF
	_variante = _z.randi() % 3
	_was = JAGEN
	_pause = 0.0
	_alter = 0.0
	_fest_t = 0.0
	_granate_t = _z.randf_range(3, 8)
	_rauch_t = _z.randf_range(0.2, 2.5)
	_haken_t = _z.randf_range(0.4, 2.5)
	_rutsch_t = _z.randf_range(1, 4)
	_rutscht = 0.0
	_wirft = 0.0
	_attrappe_rest = 0.0


func _horde() -> bool:
	return d.belagerung() and ich.nr % 2 == 1


func _hoert_schuss(wer: int) -> void:
	if wer % 2 != ich.nr % 2 and not d.spieler[wer].waffe["leise"]:
		_hoert(d.spieler[wer].ort)


func _hoert(p: Vector3) -> void:
	if _gesehen <= 0.0:
		_weiss = p + Vector3(_z.randf_range(-1.5, 1.5), 0, _z.randf_range(-1.5, 1.5))
	_plan = minf(_plan, 0.15)


## Zu viert: Er nimmt den nächsten Gegner, den er sieht. Wen er gerade bekämpft, lässt er nicht ohne Grund los.
func _waehle_feind() -> void:
	var best := feind
	var weit := INF
	for f in d.feinde(ich.nr):
		if not f.lebt:
			continue
		var w := f.ort.distance_to(ich.ort) - (4.0 if f == feind else 0.0) + (0.0 if _sieht_ihn(f) else 1000.0)
		if w < weit:
			weit = w
			best = f
	if best != feind:
		feind = best
		_gesehen = 0.0


func _sieht_ihn(f: Spieler) -> bool:
	if not f.lebt:
		return false
	var w := f.ort - ich.ort
	var weit := Vector2(w.x, w.z).length()
	if weit > 2.5 and absf(wrapf(atan2(-w.x, -w.z) - ich.yaw, -PI, PI)) > (1.7 if _gesehen > 0.0 else 1.05):
		return false
	var a := ich.auge()
	if d.dicht(a, f.brust()):
		return false
	return d.karte.frei(a, f.ort + Vector3(0, f.hoehe() - 0.17, 0)) or d.karte.frei(a, f.brust())


func _geh(p: Vector3) -> void:
	_weg = netz.weg(ich.ort, p, _variante, d.karte.zeit)
	_drueben = d.karte.einheiten and (p.z < 0.0) != (ich.ort.z < 0.0)
	_wi = 1


## Der i-te Wegpunkt in der Welt
func _punkt(i: int) -> Vector3:
	return netz.wo(_weg[i], d.karte.zeit)


func _folge() -> Vector2:
	while _wi < _weg.size():
		var w := _punkt(_wi) - ich.ort
		if Vector2(w.x, w.z).length() >= 0.38:
			return Vector2(w.x, w.z).normalized()
		_wi += 1
	if _drueben and absf(ich.ort.z) < 1.4:  # auf die andere Floßkette, sobald dort etwas schwimmt
		var s := -1.0 if ich.ort.z > 0.0 else 1.0
		if d.karte.hoechste(ich.ort.x, 1.02, s * 0.75, Werte.HOEHE) < 0.0 and not d.karte.abgrund(ich.ort.x, 1.0, s * 0.75):
			return Vector2(0, s)
	return Vector2.ZERO


## tribut-Karte oder Arena-Waffe, nach etwas Bedenkzeit
func entscheide(h: float) -> void:
	var wahl := d.waehlt(ich.nr)
	if not wahl and not d.waehlt_waffe(ich.nr):
		_denkt = _z.randf_range(2.1, 3.2)
		return
	_denkt -= h
	if _denkt > 0.0:
		return
	if wahl:
		d.waehle(ich.nr, waehle_reihe(ich if d.belagerung() else d.spieler[d.opfer], d.besser(), 2 if d.belagerung() else 3))
	else:
		d.waehle_waffe(ich.nr, Werte.WAFFEN.keys().find(waehle_waffe(d.freie_waffen(ich.nr))))


## Setzt die Tasten für dieses Bild. Danach rechnet Duell.tick.
func denke(h: float) -> void:
	if _runde != d.runde or _auftritt != ich.auftritt or _karte != d.karte or (d.phase == Duell.COUNTDOWN and _alter > 0.0):
		_neu()
	var s := ich
	var k := staerke
	var klug: float = k["klug"]
	s.lauf = Vector2.ZERO
	s.will_springen = false
	s.will_laden = false
	s.will_feuern = false
	s.will_zielen = false
	s.will_sprint = false
	s.will_taktik = false
	s.will_ducken = false
	s.will_haken = false
	s.will_schlagen = false
	if d.phase != Duell.KAMPF or not s.lebt:
		s.will_werfen = false
		s.will_rauch = false
		return
	_alter += h
	if d.flaggen_platz != _platz:  # Gungame: Sie steht jetzt woanders
		netz.sperre(d.flagge)
		_waehle_stand()
	var w := s.waffe
	var id: String = w["id"]
	var nahkampf: bool = w["nahkampf"]
	_schau -= h
	if _schau <= 0.0:
		_schau = 0.06
		if d.zu_viert():
			_waehle_feind()
		_sieht = _sieht_ihn(feind)
	if _sieht:
		_gesehen += h
		_verloren = 0.0
		_weiss = feind.ort
	else:
		_verloren += h
		if _verloren > 0.5:
			_gesehen = 0.0
	for f in d.feinde(ich.nr):
		if not _sieht and d.geortet(f.nr):
			_weiss = f.ort
	if _horde():  # sie ahnen ungefähr, wo jemand steckt
		_spuer_t -= h
		if _spuer_t <= 0.0:
			_spuer_t = Belagerung.SPUER
			if not _sieht and feind.lebt:
				_hoert(feind.ort)
	var weg3 := feind.ort - s.ort
	var weit := Vector2(weg3.x, weg3.z).length()
	var bremse: float = BREMSE.get(id, 0.0)
	var heiss := _sieht and _gesehen > float(k["reagiert"]) * (1.0 + 1.1 * bremse) + 0.3 * bremse

	# Zielen: ruhiger, je länger der Gegner im Blick ist
	_fehler_t -= h
	if _fehler_t <= 0.0:
		_fehler_t = _z.randf_range(0.12, 0.3)
		_fehler_ziel = Vector2(_z.randf_range(-1, 1), _z.randf_range(-1, 1))
	_fehler += (_fehler_ziel - _fehler) * minf(1.0, h * 6.0)
	var soll := Vector2(s.yaw, 0.0)
	var dreht: float = k["dreht"]
	var kennt := _weiss.is_finite()
	if _sieht or (_verloren < 0.45 and kennt and _gesehen > 0.0):
		if _gesehen < 0.05:
			_kopf = _z.randf() < float(k["kopf"])
		var f: float = float(k["fehler"]) * (1.0 + 1.5 * bremse) * (1.0 + 2.2 * exp(-_gesehen / float(k["ruhig"]))) \
				* (0.62 + 0.9 * clampf((feind.flach() - 1.2) / 4.5, 0.0, 2.2) + (0.0 if feind.boden else 0.5)) * (0.75 if s.anlegen > 0.5 else 1.15)
		var a := s.auge()
		var hoch := feind.ort.y + (feind.hoehe() - 0.18 if _kopf else feind.hoehe() * 0.66)
		if not nahkampf and _gesehen > (0.9 if klug > 0.4 else 2.0) and _prallt_ab():  # am Schild vorbei: Kopf oder Füße
			hoch = feind.ort.y + feind.hoehe() * (float(feind.deckung()["unten"]) * 0.5 if feind.deckung()["kopf"] else 0.9)
			f *= 1.8  # die Lücke ist klein
		var flug: Dictionary = {}
		if int(w["flug"]) != Werte.KUGEL:
			flug = Werte.FLUG[w["flug"]]
		elif nahkampf and s.messer > 0 and not s.hat_schild():
			flug = Werte.FLUG[Werte.PFANNE if s.hat_pfanne() else Werte.MESSER]
		_vorhalt = 0.0
		var genau := atan2(-(feind.ort.x - a.x), -(feind.ort.z - a.z))
		var senk := atan2(hoch - a.y, weit)
		if flug:
			var t := weit / float(flug["tempo"]) * (0.35 + 0.65 * klug)
			_vorhalt = wrapf(atan2(-(feind.ort.x + feind.tempo.x * t - a.x), -(feind.ort.z + feind.tempo.z * t - a.z)) - genau, -PI, PI)
			senk += 0.5 * float(flug["fall"]) * weit / pow(float(flug["tempo"]), 2.0) - float(flug["hoch"])
		soll = Vector2(genau + _vorhalt + _fehler.x * f * 1.3 - s.rueck.y * klug, senk + _fehler.y * f * 0.8 - s.rueck.x * (0.35 + 0.55 * klug))
		dreht *= 1.6
	elif _weg.size() > _wi:
		var p := _punkt(mini(_wi + 5, _weg.size() - 1))
		if kennt and _verloren < 4.0 and Vector2(_weiss.x - s.ort.x, _weiss.z - s.ort.z).length() < 9.0:
			p = _weiss
		soll.x = atan2(-(p.x - s.ort.x), -(p.z - s.ort.z))
	elif _an_flagge:  # Wache halten: dorthin, wo er ihn vermutet, und sich dabei umsehen
		var p := _weiss if kennt else d.flagge
		soll.x = atan2(-(p.x - s.ort.x), -(p.z - s.ort.z)) + sin(_alter * 0.9) * (0.7 if kennt else 2.6)
	var dy := wrapf(soll.x - s.yaw, -PI, PI)
	s.yaw = wrapf(s.yaw + clampf(dy, -dreht * h, dreht * h) * (0.55 if absf(dy) < 0.25 else 1.0), -PI, PI)
	s.pitch = clampf(s.pitch + clampf(soll.y - s.pitch, -dreht * h * 0.7, dreht * h * 0.7) * 0.6, -1.5, 1.5)

	# Absicht
	var leer := not nahkampf and (s.laden > 0.0 or s.munition <= 0)
	var verletzt := s.leben < s.max_leben * 0.42
	var schrot := int(w["kugeln"]) > 1
	var genau_w: bool = w["genau"]
	var pref: float = 0.0 if nahkampf else float(ABSTAND.get(id, 11.0))
	if feind.hat_schild():  # das Schild ist langsam: auf Abstand bleiben
		pref = maxf(pref, 9.0)
	var was := JAGEN
	if _sieht and not nahkampf and not (leer and klug > 0.4):
		was = KAEMPFEN
	elif (verletzt or leer) and klug > 0.4 and _verloren < 5.0 and not nahkampf:
		was = VERSTECKEN
	if was != _was:
		_was = was
		_plan = 0.0
	_plan -= h
	var lauf := Vector2.ZERO  # Richtung in der Welt
	var zu := Vector2(weg3.x, weg3.z) / maxf(weit, 0.01)
	match was:
		KAEMPFEN:
			lauf = _weiche_aus(h, zu, weit, pref, genau_w, klug)
		VERSTECKEN:
			if _plan <= 0.0:
				_plan = 1.6
				_suche_deckung()
			lauf = _folge()
			if not leer and s.munition < int(w["magazin"]) * 0.6:
				s.will_laden = true
		JAGEN:
			if _plan <= 0.0:
				_plan = 0.25 if nahkampf and _sieht else 0.9
				_suche_ziel()
			lauf = _folge()
			if _verloren > 1.2 and s.munition < int(w["magazin"]) * 0.5:
				s.will_laden = true
	if _sieht and nahkampf and weit < pref + 5.0 and _gesehen < 9.0:
		lauf += Vector2(-zu.y, zu.x) * sin(_alter * 5.5) * 0.55
	if lauf.length() > 0.3:  # festgefahren?
		_fest_t += h
		if _fest_t > 0.7:
			if s.ort.distance_to(_fest_ort) < 0.35:
				s.will_springen = true
				_plan = 0.0
				_seite = -_seite
			_fest_t = 0.0
			_fest_ort = s.ort
	var kante := false
	if d.karte.toedlich:
		var r := _meide_abgrund(lauf, was)
		kante = r[0]
		lauf = r[1]
	var si := sin(s.yaw)
	var co := cos(s.yaw)
	s.lauf = Vector2(lauf.x * co - lauf.y * si, -lauf.x * si - lauf.y * co)
	s.will_sprint = not kante and was != KAEMPFEN and s.lauf.y > 0.5 and (not _sieht or nahkampf) and not (s.hat_schild() and _sieht and not feind.waffe["nahkampf"]) and not (kennt and _verloren < 3.0 and weit < 7.0 and not nahkampf)
	s.will_taktik = s.will_sprint and klug > 0.3 and not _sieht and not d.karte.toedlich and s.taktik >= Werte.TAKTIK_DAUER and (not kennt or weit > 12.0) and not s._taktik_alt
	if s.boss == "minotaurus" and _sieht and weit > 5.0 and s.will_sprint:  # er stürmt an
		s.will_taktik = s.taktik >= Werte.TAKTIK_DAUER and not s._taktik_alt
	_duck -= h
	s.will_ducken = was == KAEMPFEN and _duck > 0.0
	_rutsch_t -= h
	_rutscht -= h
	if s.sprintet and not d.karte.toedlich and s.kann_rutschen() and _rutsch_t <= 0.0 and s.rutsch_pause <= 0.0:
		_rutsch_t = _z.randf_range(2.5, 6.0) / (0.4 + klug)
		_rutscht = _z.randf_range(0.3, 0.6)
	if _rutscht > 0.0:
		s.will_ducken = true
	_benutze_haken(h, weit, was, klug)
	s.will_zielen = was == KAEMPFEN and weit > (2.5 if genau_w else 5.5) and id != "baer"
	if s.hat_pfanne():  # hinter der Pfanne heran, im Wechsel mit schnellem Laufen
		s.will_zielen = _sieht and not feind.waffe["nahkampf"] and weit > 3.2 and weit < 16.0 and _wirft <= 0.0 and klug > 0.4 and sin(_alter * 1.9) > 0.1
	_schiesse(h, heiss, leer, weit, bremse, klug, genau_w, schrot, nahkampf)
	_wirf(h, weit, leer, verletzt, klug, nahkampf)
	if not nahkampf and _sieht and weit < Werte.SCHLAG_WEIT - 0.2 and _gesehen > float(staerke["reagiert"]) and (leer or s.pause > 0.25):
		s.will_schlagen = not s._schlag_alt  # leer oder zwischen zwei Schüssen: Faust
	if d.karte.attrappen and not nahkampf and not leer:
		_teste_attrappe(h, dreht)


## Prallt ein Schuss auf den Rumpf des Gegners gerade ab?
func _prallt_ab() -> bool:
	return feind.schild_haelt(feind.brust(), (feind.brust() - ich.auge()).normalized(), false)


func _weiche_aus(h: float, zu: Vector2, weit: float, pref: float, genau_w: bool, klug: float) -> Vector2:
	_seite_t -= h
	if _seite_t <= 0.0:
		_seite_t = _z.randf_range(0.3, 0.9)
		_seite = -1.0 if _z.randf() < 0.5 else 1.0
		if _z.randf() > float(staerke["seite"]):
			_seite = 0.0
		_duck = _z.randf_range(0.4, 0.9) if _z.randf() < 0.16 * klug else 0.0
		if _z.randf() < 0.3 * klug and weit < 14.0 and not genau_w:
			ich.will_springen = true
	var vor := 0.75 if weit > pref + 3.0 else (-0.6 if weit < pref - 4.0 else 0.0)
	var l := zu * vor + Vector2(-zu.y, zu.x) * _seite
	if d.karte.hoechste(ich.ort.x + l.x * 0.7, ich.ort.y + 0.5, ich.ort.z + l.y * 0.7, 1.2) >= 0.0:
		_seite = -_seite
		_seite_t = 0.4
	return l


func _suche_deckung() -> void:
	var auge := feind.auge()
	var best := INF
	var ort := Vector3.INF
	for i in 26:
		var p := netz.wo(netz.punkte[_z.randi() % netz.punkte.size()], d.karte.zeit)
		var w := p.distance_to(ich.ort)
		if w > 13.0 or d.karte.frei(auge, p + Vector3(0, 1.4, 0)):
			continue
		var g := w - 0.25 * p.distance_to(feind.ort)
		if g < best:
			best = g
			ort = p
	if ort.is_finite():
		_geh(ort)


## Eine Stelle im Kreis der Flagge, am liebsten eine, an der der Mast zwischen ihm und dem Gegner steht
func _waehle_stand() -> void:
	_platz = d.flaggen_platz
	_stand = Vector3.INF
	_an_flagge = false
	var f := d.flagge
	if not f.is_finite():
		return
	var gut := []
	for p in netz.punkte:
		var weg_ := Vector2(p.x - f.x, p.z - f.z).length()
		if weg_ > 1.0 and weg_ < Werte.FLAGGE_WEIT - 0.5 and absf(p.y - f.y) < 0.5 and d.karte.frei(f + Vector3(0, 1.9, 0), p + Vector3(0, 1.9, 0)):
			gut.append(p)
	for i in mini(4, gut.size()):  # selten liegt eine Stelle hinter einer Lücke im Netz
		var p: Vector3 = gut[_z.randi() % gut.size()]
		if netz.verbunden(ich.ort, p):
			_stand = p
			return


## Zieht es ihn zur Flagge? Kurz bevor sie frei wird. Schwache Bots brauchen länger, bis sie daran denken.
func _will_flagge() -> bool:
	return _stand.is_finite() and d.uhr > d.flagge_ab - 2.0 + 6.0 * (1.0 - float(staerke["klug"]))


func _suche_ziel() -> void:
	_an_flagge = false
	if ich.nur_faeuste() and (not _sieht or ich.ort.distance_to(feind.ort) > 3.0):  # erst die Pfanne holen
		for g in d.geschosse:
			if g.nr == ich.nr and g.art == Werte.PFANNE and g.steckt:
				_geh(g.ort)
				return
	if d.flaggen_wer == Duell.BEIDE:  # umkämpft: Der andere muss ganz nah sein
		_geh(feind.ort)
		return
	if _will_flagge() and not (_weiss.is_finite() and _verloren < 2.0 and d.flaggen_wer != feind.nr % 2):
		_an_flagge = ich.ort.distance_to(_stand) < 0.6
		if _an_flagge:
			_weg = []
		else:
			_geh(_stand)
		return
	if _weiss.is_finite() and _verloren > 0.5 and Vector2(_weiss.x - ich.ort.x, _weiss.z - ich.ort.z).length() < 1.6:
		_weiss = Vector3.INF
	if _weiss.is_finite():
		_geh(_weiss)
		return
	if not _ziel.is_finite() or _ziel.distance_to(ich.ort) < 1.5 or _weg.is_empty():
		_ziel = netz.wo(netz.punkte[_z.randi() % netz.punkte.size()], d.karte.zeit)
		if _alter < 3.0:  # zuerst grob dorthin, wo der andere startet
			_ziel = Vector3(-signf(ich.ort.x) * d.karte.halb_x * 0.45, 0, _z.randf_range(-0.7, 0.7) * d.karte.halb_z)
	_ziel = netz.wo(netz.punkte[netz.nah(_ziel, d.karte.zeit)], d.karte.zeit)  # nie mitten in einem Kasten
	_geh(_ziel)


## Auf dem Schiff: nie ins Wasser laufen
func _meide_abgrund(lauf: Vector2, was: int) -> Array:
	var o := ich.ort
	var kante := false
	for q: Vector2 in [Vector2(1.4, 0), Vector2(-1.4, 0), Vector2(0, 1.4), Vector2(0, -1.4), Vector2(2.6, 0), Vector2(-2.6, 0), Vector2(0, 2.6), Vector2(0, -2.6)]:
		kante = kante or d.karte.abgrund(o.x + q.x, o.y, o.z + q.y)
	if not kante:
		return [false, lauf]
	ich.will_springen = false
	if lauf.length() > 0.05:
		var v := o + Vector3(lauf.x, 0, lauf.y).normalized() * (0.5 + ich.flach() * 0.11)
		if d.karte.abgrund(v.x, o.y, v.z):
			_seite = -_seite
			_seite_t = 0.35
			var n := netz.wo(netz.punkte[netz.nah(o, d.karte.zeit)], d.karte.zeit)
			var e := Vector2(n.x - o.x, n.z - o.z)
			if was == KAEMPFEN or e.length() > 0.2:
				lauf = e.normalized() * 0.7 if e.length() > 0.08 else Vector2.ZERO
	return [true, lauf]


func _schiesse(h: float, heiss: bool, leer: bool, weit: float, bremse: float, klug: float, genau_w: bool, schrot: bool, nahkampf: bool) -> void:
	var s := ich
	if nahkampf:
		s.will_feuern = _sieht and weit < (Werte.SCHLAG_WEIT - 0.1 if s.nur_faeuste() else 2.4)
		return
	if not heiss or leer:
		return
	var a := s.auge()
	var b := s.blick()
	var ab := absf(wrapf(atan2(-b.x, -b.z) - atan2(-(feind.ort.x - a.x), -(feind.ort.z - a.z)) - _vorhalt, -PI, PI))
	var darf := ((0.008 + 0.26 / (weit + 0.5)) if genau_w else (0.02 + 0.42 / (weit + 0.5))) * (1.0 + bremse * 0.5) + (1.0 - klug) * (0.015 if genau_w else 0.05)
	if _pause > 0.0:
		_pause -= h
		return
	if ab > darf or (schrot and weit > (11.0 if s.waffe["id"] == "baer" else 18.0)) or (genau_w and s.anlegen < 0.9 and weit > 2.5):
		return
	if s.waffe["auto"]:
		s.will_feuern = true
		_salve -= h
		if _salve <= 0.0 and weit > 5.0:
			_salve = _z.randf_range(staerke["salve"][0], staerke["salve"][1])
			_pause = _z.randf_range(staerke["pause"][0], staerke["pause"][1])
	elif not s._feuer_alt:
		s.will_feuern = true
		_pause = _z.randf_range(staerke["pause"][0], staerke["pause"][1]) * (0.4 if schrot else 0.55) + bremse * _z.randf_range(0.35, 0.8)


## Winkel, mit dem ein Wurf etwa in dieser Entfernung aufkommt
static func _wurfwinkel(weit: float) -> float:
	var best := 9.0
	var p := -0.9
	var aus := 0.0
	while p < 0.6:
		var v := Werte.WURF * sin(p + 0.13) + 1.4
		var t := (v + sqrt(v * v + 26.0 * 1.5)) / 13.0
		var ab := absf(Werte.WURF * cos(p + 0.13) * t * 1.15 - weit)
		if ab < best:
			best = ab
			aus = p
		p += 0.05
	return aus


func _hole_aus(art: int, richtung: float, winkel: float) -> void:
	_wurf_art = art
	_wurf_ziel = Vector2(richtung, winkel)
	_wirft = 0.22


func _wirf(h: float, weit: float, leer: bool, verletzt: bool, klug: float, nahkampf: bool) -> void:
	var s := ich
	if _wirft > 0.0:  # ausholen, zielen, loslassen
		_wirft -= h
		if _wurf_art in [Werte.MESSER, Werte.PFANNE]:
			s.will_werfen = _wirft > 0.0
			return
		s.yaw = _wurf_ziel.x
		s.pitch = _wurf_ziel.y
		s.rueck = Vector2.ZERO
		s.will_feuern = false
		s.will_werfen = _wirft > 0.0 and _wurf_art == Werte.GRANATE
		s.will_rauch = _wirft > 0.0 and _wurf_art == Werte.RAUCH
		return
	s.will_werfen = false
	s.will_rauch = false
	var hin := atan2(-(feind.ort.x - s.ort.x), -(feind.ort.z - s.ort.z))
	if nahkampf and not s.hat_schild() and not s.boss and s.messer > 0 and _sieht and _gesehen > float(staerke["reagiert"]) and weit > 3.0 and weit < (8.0 if s.hat_pfanne() else 17.0) \
			and absf(wrapf(hin + _vorhalt - s.yaw, -PI, PI)) < 0.04 + 0.5 / weit:
		_hole_aus(Werte.PFANNE if s.hat_pfanne() else Werte.MESSER, 0.0, 0.0)
		_wirft = 0.12
		return
	_rauch_t -= h
	if _rauch_t <= 0.0:
		_rauch_t = _z.randf_range(0.6, 1.6)
		if s.rauch > 0 and _sieht and weit > (9.0 if nahkampf else 6.0) and s.boden and (nahkampf or verletzt or leer) and _z.randf() < klug * 0.55:
			_hole_aus(Werte.RAUCH, hin, _wurfwinkel(weit * 0.45 if nahkampf else minf(d.karte.rauch_weit + 1.9, weit * 0.5)))
			return
	_granate_t -= h
	if _granate_t <= 0.0 and (not nahkampf or s.hat_schild()):
		_granate_t = _z.randf_range(4.0, 9.0) if not feind.hat_schild() else _z.randf_range(1.5, 3.0)
		var offen := _sieht and (s.hat_schild() or _prallt_ab())  # Explosionen gehen durch jedes Schild
		if s.granaten > 0 and _weiss.is_finite() and (offen or not _sieht and _verloren > 0.8 and _verloren < 6.0) and _z.randf() < float(staerke["granate"]):
			var q := _weiss - s.ort
			var e := Vector2(q.x, q.z).length()
			if e > 7.0 and e < 18.0:
				var yaw := atan2(-q.x, -q.z)
				var p := _wurfwinkel(e * 0.8)
				var r := Vector3(-sin(yaw) * cos(p + 0.13), sin(p + 0.13), -cos(yaw) * cos(p + 0.13))
				if d.karte.strahl(s.auge(), r, 3.0)["t"] >= 3.0:
					_hole_aus(Werte.GRANATE, yaw, p)


## Mit Nahkampfwaffe zum Gegner, sonst als Abkürzung entlang des Weges
func _benutze_haken(h: float, weit: float, was: int, klug: float) -> void:
	var s := ich
	_haken_t -= h
	if _haken_t > 0.0 or s.haken or d.karte.toedlich or s.kann_haken() == 0 or s.haken_t > 0.0 or (s.kann_haken() == 1 and s.haken_weg) or _wirft > 0.0:
		return
	_haken_t = 0.35
	var zum_gegner := _sieht and _gesehen > float(staerke["reagiert"])
	var ziel := Vector3.INF
	if s.waffe["nahkampf"] and zum_gegner and weit > (9.0 if s.hat_schild() else 5.0) or (int(s.waffe["kugeln"]) > 1 and zum_gegner and weit > 9.0 and _z.randf() < klug * 0.5):
		ziel = feind.ort + Vector3(0, 1.1, 0)
	elif was != KAEMPFEN and _z.randf() < 0.25 + klug * 0.6:
		var i := mini(_weg.size() - 1, _wi + 34)
		while i > _wi + 13:
			if d.karte.frei(s.auge(), _punkt(i) + Vector3(0, 0.25, 0)):
				ziel = _punkt(i) + Vector3(0, 0.02, 0)
				break
			i -= 5
	if not ziel.is_finite():
		return
	var r := ziel - s.auge()
	if r.length() > Werte.HAKEN_WEIT - 1.0 or r.length() < 5.0:
		return
	s.yaw = atan2(-r.x, -r.z)
	s.pitch = atan2(r.y, Vector2(r.x, r.z).length())
	s.rueck = Vector2.ZERO
	s.will_haken = true
	_haken_t = _z.randf_range(1.0, 4.0) / (0.3 + klug)


## Auf manchen Karten stehen Standbilder, die wie Spieler aussehen. Manchmal schießt er auf eins.
func _teste_attrappe(h: float, dreht: float) -> void:
	var s := ich
	if _attrappe_rest > 0.0:
		_attrappe_rest -= h
		if _sieht or d.karte.ist_kaputt(_attrappe):
			_attrappe_rest = 0.0
			return
		var i := d.karte.attrappen[_attrappe]
		var r := (d.karte.von[i] + d.karte.bis[i]) * 0.5 + Vector3(0, 0.35, 0) - s.auge()
		var ab := wrapf(atan2(-r.x, -r.z) - s.yaw, -PI, PI)
		s.yaw += clampf(ab, -dreht * h * 1.6, dreht * h * 1.6)
		s.pitch += (atan2(r.y, Vector2(r.x, r.z).length()) - s.pitch) * minf(1.0, h * 12.0)
		s.lauf = Vector2.ZERO
		s.will_sprint = false
		s.will_taktik = false
		s.will_feuern = absf(ab) < 0.04 and (s.waffe["auto"] or not s._feuer_alt)
		return
	if _sieht or _verloren < 1.0:
		return
	_attrappe_t -= h
	if _attrappe_t > 0.0:
		return
	_attrappe_t = _z.randf_range(2.5, 7.0)
	for nr in d.karte.attrappen.size():
		if d.karte.ist_kaputt(nr):
			continue
		var i := d.karte.attrappen[nr]
		var r := (d.karte.von[i] + d.karte.bis[i]) * 0.5 - s.auge()
		var l := r.length()
		if l < 3.0 or l > 13.0 or absf(wrapf(atan2(-r.x, -r.z) - s.yaw, -PI, PI)) > 0.9:
			continue
		if d.karte.strahl(s.auge(), r / l, l + 1.0)["i"] == i:
			_attrappe = nr
			_attrappe_rest = 0.55
			return


## Welche Reihe soll der Gegner verlieren? Kluge nehmen oft die, die schon am tiefsten ist.
## besser = true: Reihe, in der man selbst aufsteigt (Reverse)
func waehle_reihe(s: Spieler, besser := false, reihen := 3) -> int:
	var l: Array = range(reihen).filter(func(r: int) -> bool: return s.stufen[r] > 0 if besser else s.stufen[r] < Werte.TIEFSTE)
	if l.is_empty():
		return 0
	if _z.randf() < float(staerke["klug"]) * 0.6:
		l.sort_custom(func(a: int, b: int) -> bool: return s.stufen[a] > s.stufen[b])
		return l[0]
	return l[_z.randi() % l.size()]


## Arena: eine der noch freien Waffen
func waehle_waffe(frei: Array) -> String:
	var gut := frei.filter(func(id: String) -> bool: return id in ["wolf", "luchs", "wiesel", "falke", "dachs", "baer"])
	return _zieh(gut if gut and _z.randf() < float(staerke["klug"]) * 0.6 else frei)


func _zieh(l: Array) -> String:
	return l[_z.randi() % l.size()]
