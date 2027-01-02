class_name Figur
extends Node3D
## Marmorstatue in fünf Gestalten. Körper immer weiß, nur der Akzent trägt die Spielerfarbe.
## Alle Gestalten sind gleich groß und gleich gut zu treffen.

## Die Netze dazu baut statue.gd.

const GESTALTEN := {"hoplit": "Hoplit", "athene": "Athene", "caesar": "Cäsar", "medusa": "Medusa", "minotaur": "Minotaurus"}
const FARBEN := {"orange": Color("e07a2c"), "blau": Color("3f7fd0"), "rot": Color("cf3f34"), "gelb": Color("e0b02c"),
	"gruen": Color("4f9e4a"), "hellblau": Color("5cc0d8"), "flieder": Color("b98fd8"), "lila": Color("7a48b0")}

const PFANNE_GROSS := 1.35  # von außen etwas größer, damit man den Schild gut erkennt
const IGEL_GRIFF := Vector3(-0.06, 0.1, -0.36)  # Griff des Gladiatorenschilds vor dem Körper
const IGEL_SEITE := Vector3(-0.36, 0.02, -0.02)  # und links daneben
const GRIFF := Vector3(0.1, 0.3, -0.3)  # hier liegt jede Waffe vor der Brust
const HOCH := Vector3(0.14, 0.2, -0.27)  # und hier im taktischen Sprint, mit dem Lauf nach oben
const HOCH_DREH := Vector3(1.25, 0, -0.12)
const LINKS_FREI := Vector3(-0.23, 0.13, -0.19)  # linkes Handgelenk, wenn die Waffe nur eine Hand braucht
const RECHTS_FREI := Vector3(0.27, 0.07, -0.13)
const SCHILD_GRIFF := Vector3(0.03, -0.1, -0.4)
const PFANNE_GRIFF := Vector3(0.1, 0.255, -0.28)
const AXT_GRIFF := Vector3(0.12, 0.2, -0.28)
static var AXT_RUHE := Basis(Vector3.BACK, -0.45) * Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.BACK, 1.2)  # schräg über der Schulter, die Klingen von vorn zu sehen
const PFANNE_WEG: Array[Vector3] = [Vector3(0.37, 0.66, 0.02), Vector3(0.17, 0.46, -0.43), Vector3(-0.07, 0.16, -0.38)]  # ausgeholt, Treffer, durchgezogen

var akzent: Color
var gestalt: String
var _stoff: ShaderMaterial
var _netze: Dictionary
var _lorbeer: MeshInstance3D
var _huefte := Node3D.new()
var _brust := Node3D.new()
var _kopf := Node3D.new()
var _halt := Node3D.new()
var _bein: Array[Node3D] = []
var _knie: Array[Node3D] = []
var waffe: WaffeModell
var _waffen := {}
var _arme := {}  # true = rechts: [Oberarm, Unterarm, Hand]
var _hieb := 9.0
var _schlag := 9.0
var _schlug := false
var _phase := 0.0
var _dreh := 0.0
var _neige := 0.0
var _hoch := 0.0
var _rutsch := 0.0
var _stoss := 0.0
var _axt := false  # er schwingt sie wie die Pfanne


## nur_waffe: Attrappe oder Standbild mit genau dieser einen Waffe
func _init(farbe: Color, mit_waffe := true, wer := "hoplit", nur_waffe := "") -> void:
	gestalt = wer if GESTALTEN.has(wer) else "hoplit"
	_netze = Statue.netze(gestalt)
	_stoff = stoff(farbe)
	faerbe(farbe)
	add_child(_huefte)
	_huefte.add_child(_brust)
	_brust.add_child(_kopf)
	_brust.add_child(_halt)
	_huefte.position.y = 0.94
	_brust.position.y = 0.08
	_kopf.position.y = 0.7
	_teil("rumpf", _brust)
	_teil("kopf", _kopf)
	_teil("huefte", _huefte)
	_lorbeer = _teil("lorbeer", _kopf)
	_lorbeer.visible = false
	for s: float in [-1.0, 1.0]:
		var u := Node3D.new()
		var l := Node3D.new()
		u.position = Vector3(s * 0.095, -0.02, 0)
		l.position.y = -0.44
		_huefte.add_child(u)
		u.add_child(l)
		_bein.append(u)
		_knie.append(l)
		var spiegel := Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
		_teil("schenkel", u, spiegel)
		_teil("wade", l, spiegel)

	for rechts: bool in [true, false]:
		_arme[rechts] = [_teil("oberarm", _halt), _teil("unterarm", _halt), _teil("unterarm", _halt)]
	for n in Haende.alle():  # im Kampf wird nichts mehr gebaut
		Haende.haltung(n)
	if not mit_waffe:
		_frei(true, "locker", Vector3(0.285, -0.03, -0.05), Vector3(0, 0, -1))
		_frei(false, "locker", Vector3(-0.285, -0.03, -0.05), Vector3(0, 0, -1))
		return
	for id: String in ([nur_waffe] if nur_waffe else Werte.WAFFEN.keys()):
		var w := WaffeModell.new(id, false)
		w.faerbe(_stoff)
		w.position = GRIFF
		if w.daten.has("nahkampf"):  # aufrecht in der Faust
			w.position += Vector3(0, -0.045, 0.02)
			w.rotation = Vector3(0.75, 0, 0)
			if id == "karpfen":
				w.scale = Vector3.ONE * PFANNE_GROSS
		w.visible = false
		_halt.add_child(w)
		_waffen[id] = w
	nimm(nur_waffe if nur_waffe else "wolf")


## Ein Boss der Belagerung. Die Größe kommt erst mit zeige(), sie steht beim Spieler.
static func als_boss(b: Dictionary, farbe: Color) -> Figur:
	var f := Figur.new(farbe, true, b["gestalt"], b["form"])
	f._stoff.set_shader_parameter("stein", b["stein"])
	f._axt = b["form"] == "axt"
	f.waffe.id = b["waffe"]  # die Axt zählt und liegt in der Hand wie der Dolch
	f._waffen = {b["waffe"]: f.waffe}
	return f


static func stoff(farbe: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://grafik/statue.gdshader")
	m.set_shader_parameter("farbe", farbe)
	return m


func _teil(id: String, an: Node3D, lage := Transform3D.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _netze[id]
	m.material_override = _stoff
	m.transform = lage
	an.add_child(m)
	return m


func faerbe(farbe: Color) -> void:
	akzent = farbe
	_stoff.set_shader_parameter("farbe", farbe)


func kraenze(an: bool) -> void:
	_lorbeer.visible = an


## Schlaffe Haltung für Gefallene
func gliedere(u: float, v: float) -> void:
	_bein[0].rotation = Vector3(0.25 + u * 0.4, 0, -0.2)
	_bein[1].rotation = Vector3(-0.1 - v * 0.2, 0, 0.25)
	_knie[0].rotation.x = -0.5 - absf(v)
	_knie[1].rotation.x = -0.15
	_kopf.rotation = Vector3(-0.2, u, 0)
	_halt.rotation.z = u * 0.25


func _schulter(rechts: bool) -> Vector3:
	return Vector3((0.21 if rechts else -0.21) * Statue.breite(gestalt), 0.45, 0)


## Beugt den Arm so, dass Ober- und Unterarm ihre Länge behalten. aus: dorthin zeigt der Ellbogen, oben: dorthin der Daumen
func _lege(rechts: bool, gelenk: Vector3, oben: Vector3, aus := Vector3.ZERO) -> Transform3D:
	var schulter := _schulter(rechts)
	var weg := gelenk - schulter
	var d := weg.length()
	var t := weg / d
	if aus == Vector3.ZERO:
		aus = Vector3(0.5 if rechts else -0.5, -1.0, 0.2)
	aus = (aus - t * aus.dot(t)).normalized()
	var l := maxf(0.267, d * 0.502)  # reicht der Arm nicht ganz, wird er kaum merklich länger
	var ellbogen := schulter + weg * 0.5 + aus * sqrt(maxf(0.0, l * l - d * d * 0.25))
	var y := (ellbogen - schulter).normalized()
	var z := aus.cross(y).cross(y).normalized()
	(_arme[rechts][0] as Node3D).transform = Transform3D(Basis(y.cross(z), y * (schulter.distance_to(ellbogen) / 0.265), z), schulter)
	var lage := Arme.lage(gelenk, ellbogen, oben, rechts)
	var stueck := ellbogen.distance_to(gelenk)
	(_arme[rechts][1] as Node3D).transform = Transform3D(lage.basis * Basis.from_scale(Vector3(1, stueck / 0.27, 1)), ellbogen)
	return Transform3D(lage.basis, gelenk)


func _greife(rechts: bool, haltung: String, t: Transform3D, aus := Vector3.ZERO) -> void:
	var h := Haende.haltung(haltung)
	t.basis = t.basis.orthonormalized()
	_lege(rechts, t * (h["gelenk"] as Vector3), t.basis * (h["achse"] as Vector3), aus)
	var m: MeshInstance3D = _arme[rechts][2]
	m.mesh = h["netz"]
	m.transform = t


func _frei(rechts: bool, haltung: String, gelenk: Vector3, oben := Vector3(0, 1, 0)) -> void:
	var m: MeshInstance3D = _arme[rechts][2]
	m.transform = _lege(rechts, gelenk, oben)
	m.mesh = Haende.haltung(haltung)["netz"]


func nimm(id: String) -> void:
	if waffe and waffe.id == id:
		return
	if waffe:
		waffe.visible = false
	waffe = _waffen[id]
	waffe.visible = true
	_fasse_an()


## Beide Hände an die Waffe, dorthin, wo sie gerade ist
func _fasse_an(schlag := 0.0) -> void:
	var g: Array = Haende.GRIFF[waffe.id]
	if g[0] and waffe.visible:
		var k := hiebkurve(_hieb)
		var aus := Vector3(0.5, -1.0, 0.2).lerp(Vector3(0.9, -0.7, 0.1), k.y * (1.0 - k.x)) if waffe.id == "karpfen" or _axt else Vector3.ZERO  # ausgeholt geht der Ellbogen zur Seite
		_greife(true, "stiel" if waffe.id == "karpfen" else g[0], waffe.transform, aus)
	else:
		_frei(true, "faust" if waffe.id == "karpfen" else "locker", RECHTS_FREI)
	if schlag > 0.0:
		var her: Vector3 = waffe.transform * (Haende.haltung(g[1])["gelenk"] as Vector3) if g[1] else LINKS_FREI
		_frei(false, "faust", her.lerp(_schulter(false) + Vector3(0.1, 0.0, -0.45), schlag))
	elif g[1]:
		_greife(false, g[1], waffe.transform)
	else:
		_frei(false, "locker", LINKS_FREI)


## In der Faust, als Schild vor der Brust oder gerade geworfen
func _zeige_pfanne(s: Spieler) -> void:
	if _axt:
		waffe.transform = pfannenhieb(_hieb, Transform3D(AXT_RUHE, AXT_GRIFF), PFANNE_WEG)
	if waffe.id != "karpfen":
		return
	var e := smoothstep(0.0, 1.0, s.anlegen) if s.hat_pfanne() else 0.0
	waffe.visible = s.hat_pfanne()
	var lage := pfannenhieb(_hieb, Transform3D(Basis(Vector3.RIGHT, 0.75), PFANNE_GRIFF), PFANNE_WEG)
	waffe.position = lage.origin.lerp(SCHILD_GRIFF, e)
	waffe.basis = Basis(lage.basis.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT, PI / 2.0), e)).scaled_local(Vector3.ONE * PFANNE_GROSS)


## Vor dem Körper, im Sprint links daneben, beim Stoß nach vorn. Kommt zuletzt, weil es die Haltung der Arme überschreibt.
func _zeige_schild(s: Spieler) -> void:
	if not s.hat_schild():
		return
	var stoss := stosskurve(_hieb)
	var e := maxf(smoothstep(0.0, 1.0, s.anlegen), 1.0 - smoothstep(0.35, 0.6, _hieb))
	_halt.position = Vector3(0, 0, -0.2 * stoss)
	_halt.rotation = -_brust.rotation  # das Schild bleibt aufrecht
	# Unten schauen genau die Füße heraus, die es nicht deckt
	var mitte := s.koerper() * Werte.SCHILD_FUESSE + 0.72 - _huefte.position.y - _brust.position.y
	waffe.position = IGEL_SEITE.lerp(Vector3(IGEL_GRIFF.x, mitte, IGEL_GRIFF.z), e)
	waffe.rotation = Vector3(-0.2 * stoss, PI / 2.0 * (1.0 - e), 0)


## Taktischer Sprint: Die Waffe zeigt nach oben, daran erkennt man ihn von weitem
func _zeige_hoch(s: Spieler, dt: float) -> void:
	var ziel := 1.0 if s.taktisch and s.lebt else 0.0
	if waffe.daten.has("nahkampf") or _hoch == ziel and ziel == 0.0:
		return
	_hoch = move_toward(_hoch, ziel, dt / 0.15)
	var e := smoothstep(0.0, 1.0, _hoch)
	waffe.position = GRIFF.lerp(HOCH, e)
	waffe.rotation = HOCH_DREH * e
	_fasse_an()


func stoss() -> void:
	_stoss = 1.0


func hieb() -> void:
	_hieb = 0.0


func schlag() -> void:
	_schlag = 0.0


## Wie weit die Faust vorn ist, t Sekunden nach dem Schlag: schnell hin, langsamer zurück
static func schlagkurve(t: float) -> float:
	return smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(0.15, 0.4, t))


## Dasselbe für den Stoß mit dem Gladiatorenschild, etwas schwerer
static func stosskurve(t: float) -> float:
	return smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.18, 0.5, t))


## Pfannenhieb, t Sekunden nach dem Schlag: x = wie weit sie durchgeschwungen ist, y = wie weit sie die Ruhelage verlassen hat
static func hiebkurve(t: float) -> Vector2:
	return Vector2(smoothstep(0.1, 0.26, t), smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.34, 0.7, t)))


## Richtung im Hieb, beides in Grad: w = 0 zeigt nach oben, 90 nach vorn, schraeg kippt den Bogen von senkrecht zur Seite
static func _bogen(w: float, schraeg: float) -> Vector3:
	return Vector3(sin(deg_to_rad(schraeg)), cos(deg_to_rad(schraeg)), 0) * cos(deg_to_rad(w)) + Vector3.FORWARD * sin(deg_to_rad(w))


## Wo die Pfanne dabei ist: holt über der rechten Schulter aus und zieht schräg nach links unten durch.
## weg: Griff ausgeholt, beim Treffer und durchgezogen. bis: Winkel am Ende, siehe _bogen
static func pfannenhieb(t: float, ruhe: Transform3D, weg: Array[Vector3], bis := Vector2(138, 55)) -> Transform3D:
	var k := hiebkurve(t)
	if k.y <= 0.0:
		return ruhe
	var w := Vector2(-38, 8).lerp(bis, k.x)
	w.y = lerpf(8.0, bis.y, k.x * k.x)  # kippt erst spät zur Seite, sonst knickt das Handgelenk nach außen
	var stiel := _bogen(w.x, w.y)
	var boden := _bogen(w.x + 90.0, w.y)
	var lage := Basis(boden.cross(stiel), -boden, -stiel)
	var knick := weg[1] * 2.0 - (weg[0] + weg[2]) * 0.5
	var ort := weg[0].lerp(knick, k.x).lerp(knick.lerp(weg[2], k.x), k.x)
	return Transform3D(Basis(ruhe.basis.get_rotation_quaternion().slerp(lage.get_rotation_quaternion(), k.y)), ruhe.origin.lerp(ort, k.y))


func _zeige_schlag(dt: float, klettert: bool) -> void:
	_schlag += dt
	if waffe == null:
		return
	var f := schlagkurve(_schlag)
	if f > 0.0 or _schlug or waffe.daten.has("nahkampf"):  # sonst liegen die Hände schon richtig
		_fasse_an(f)
	_schlug = f > 0.0 or klettert
	if klettert:
		_frei(false, "locker", _schulter(false) + Vector3(0.08, 0.12, -0.42))
	_brust.rotation.y -= 0.45 * f


## Wo die rechte Hand ist, für das Seil des Hakens
func hand() -> Vector3:
	return _halt.to_global(Vector3(-0.1, 0.25, -0.35))


func muendung() -> Vector3:
	return waffe.to_global(waffe.muendung)


func zeige(s: Spieler, dt: float) -> void:
	_hieb += dt
	if waffe:
		nimm(s.waffe["id"])
		waffe.bewege(s, -1.0)
		_zeige_pfanne(s)
	position = s.ort - Vector3(0, s.hub * 0.7, 0)
	rotation.y = s.yaw
	scale = Vector3.ONE * s.groesse
	var si := sin(s.yaw)
	var co := cos(s.yaw)
	var vor := -s.tempo.x * si - s.tempo.z * co
	var quer := s.tempo.x * co - s.tempo.z * si
	var sp := Vector2(vor, quer).length()
	var lauf := clampf(sp / 6.0, 0.0, 1.25)
	if sp > 0.2:
		_phase += dt * (4.2 + sp * 1.55)
	var ziel := clampf(atan2(-quer, absf(vor) + 0.001) * (-1.0 if vor < -0.1 else 1.0), -1.0, 1.0) if sp > 0.4 else 0.0
	_dreh += (ziel - _dreh) * minf(1.0, dt * 10.0)
	var ri := -1.0 if vor < -0.2 else 1.0
	var am := lauf if s.boden else 0.25
	_rutsch += ((1.0 if s.rutscht > 0.0 else 0.0) - _rutsch) * minf(1.0, dt * 14.0)
	var cr := (maxf(s.duck, 0.2 * s.anlegen) if s.hat_schild() else s.duck) * (1.0 - _rutsch)  # hinter dem Schild leicht geduckt
	# Der Kopf bleibt in jeder Haltung dort, wo die Trefferzone ihn hat: senkrecht über s.ort und beim Ducken so tief wie s.koerper()
	_huefte.position.y = 0.94 - cr * 0.65 - _rutsch * 0.66 + absf(sin(_phase)) * 0.035 * lauf * (1.0 - cr)
	_huefte.position.z = (_neige - 0.06) * 0.72 * (1.0 - _rutsch) + cr * 0.12 - _rutsch * 0.2
	_huefte.rotation = Vector3(_rutsch * 0.5, _dreh * 0.75, 0)
	var knie := pow(cr, 0.65)  # so bleiben die Füße auch halb geduckt am Boden
	for i in 2:
		var p := _phase + i * PI
		var w := sin(p) * am * 0.85 * ri * (1.0 - 0.6 * cr)
		_bein[i].rotation.x = lerpf(w + knie * (2.05 if i else 1.25) + (0.0 if s.boden else (0.7 if i else 0.1)), 1.05 if i else 0.85, _rutsch)
		_knie[i].rotation.x = lerpf(-(maxf(0.0, cos(p) * ri) * am * 1.15 + 0.08) - knie * (1.95 if i else 2.6) - (0.0 if s.boden else 0.8), -0.25 if i else -0.1, _rutsch)
	_neige += ((0.34 if s.taktisch else 0.26 if s.sprintet else 0.06) - _neige) * minf(1.0, dt * 9.0)
	_brust.rotation = Vector3(-_neige - _rutsch * 0.25 - cr * 0.12 + s.pitch * 0.35, -_dreh * 0.75, 0)
	_kopf.rotation.x = _neige * 0.8 + s.pitch * 0.4
	_stoss *= exp(-16.0 * dt)
	var schlag := sin(PI * clampf(_hieb / 0.32, 0.0, 1.0))
	if waffe and (waffe.id == "karpfen" or _axt):  # der Oberkörper dreht sich mit dem Hieb
		schlag = 0.0
		var k := hiebkurve(_hieb)
		_brust.rotation.y += lerpf(-0.5, 0.5, k.x) * k.y
	var seit := 1.0 if s.sprintet and not s.taktisch else 0.0
	_halt.position = Vector3(0, lerpf(0.0, 0.06, s.anlegen) - 0.08 * seit, _stoss * 0.06 - schlag * 0.16)
	_halt.rotation = Vector3(s.pitch * 0.5 - (0.35 if s.laden > 0.0 else 0.0) - schlag * 0.7, 0.5 * seit + schlag * 0.5, 0)
	if waffe:
		_zeige_hoch(s, dt)
		_zeige_schild(s)
	_zeige_schlag(dt, s.klettert and not s.hat_schild())
