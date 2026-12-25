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
const SCHILD_GRIFF := Vector3(0.03, -0.1, -0.4)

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
var _rechts := {}  # rechter Arm je Handform: offen am Schaft oder als Faust am Griff
var _links := []  # linker Arm: an der Waffe, frei
var _hieb := 9.0
var _schlag := 9.0
var _schildarm: Node3D  # hält die Pfanne vor die Brust
var _igelarme: Array[Node3D] = []  # linker Arm am Gladiatorenschild: davor, daneben. Dazu der freie rechte
var _schlagarm: Node3D  # linker Arm gestreckt, nur beim Schlag zu sehen
var _schulter_l := Vector3.ZERO
var _phase := 0.0
var _dreh := 0.0
var _neige := 0.0
var _rutsch := 0.0
var _stoss := 0.0


## nur_waffe: Attrappe oder Standbild mit genau dieser einen Waffe
func _init(farbe: Color, mit_waffe := true, wer := "hoplit", nur_waffe := "") -> void:
	gestalt = wer if GESTALTEN.has(wer) else "hoplit"
	var breit := Statue.breite(gestalt)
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

	# Arme
	var griff := Vector3(0.1, 0.3, -0.3)
	var hand_r := griff + Vector3(0, -0.05, 0.03)
	var hand_l := griff + Vector3(-0.005, -0.022, -0.23)
	if not mit_waffe:
		hand_r = Vector3(0.27, -0.02, -0.08)
		hand_l = Vector3(-0.27, -0.02, -0.08)
	var schulter_r := Vector3(0.21 * breit, 0.45, 0)
	var ellbogen_r := Vector3(0.27, 0.2, -0.06)
	_rechts[""] = _arm(schulter_r, ellbogen_r, hand_r)
	if mit_waffe:
		for f: String in ["rund", "flach"]:
			_rechts[f] = _arm(schulter_r, ellbogen_r, griff + Statue.handgelenk(f), "armstumpf")
			_teil("faust_" + f, _rechts[f], Transform3D(Basis.IDENTITY, griff))
	_links.append(_arm(Vector3(-0.21 * breit, 0.45, 0), Vector3(-0.2 if mit_waffe else -0.27, 0.2, -0.2 if mit_waffe else -0.06), hand_l))
	if mit_waffe:
		_links.append(_arm(Vector3(-0.21 * breit, 0.45, 0), Vector3(-0.29, 0.2, -0.05), Vector3(-0.2, 0.1, -0.26)))
		_schulter_l = Vector3(-0.21 * breit, 0.45, 0)
		_schlagarm = _arm(_schulter_l, _schulter_l + Vector3(0.01, -0.03, -0.26), _schulter_l + Vector3(0.1, 0.0, -0.52))
		_schlagarm.visible = false
		_schildarm = _arm(schulter_r, Vector3(0.25, 0.1, -0.16), SCHILD_GRIFF)
		_schildarm.visible = false
		_igelarme = [_arm(_schulter_l, Vector3(-0.27, 0.17, -0.17), IGEL_GRIFF), _arm(_schulter_l, Vector3(-0.27, 0.22, 0.02), IGEL_SEITE),
			_arm(schulter_r, Vector3(0.29, 0.19, 0.05), Vector3(0.25, 0.03, -0.17))]
		for a in _igelarme:
			a.visible = false
		for id: String in ([nur_waffe] if nur_waffe else Werte.WAFFEN.keys()):
			var w := WaffeModell.new(id, false)
			w.faerbe(_stoff)
			w.position = griff
			if w.daten.has("nahkampf"):  # aufrecht in der Faust
				w.position += Vector3(0, -0.045, 0.02)
				w.rotation = Vector3(0.75, 0, 0)
				if id == "karpfen":
					w.scale = Vector3.ONE * PFANNE_GROSS
			w.visible = false
			_halt.add_child(w)
			_waffen[id] = w
		nimm(nur_waffe if nur_waffe else "wolf")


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


## Wie ein Denkmal: Hirschgewehr senkrecht hoch, die andere Hand auf dem Schild, ein Fuß auf einem Helm, Lorbeer im Haar.
## Nur für Figuren ohne Waffe.
func siegerpose() -> void:
	for n in _halt.get_children():
		n.queue_free()
	var breit := Statue.breite(gestalt)
	var schulter := Vector3(0.21 * breit, 0.45, 0)
	var hand_r := schulter + Vector3(0.115, 0.53, 0.035)
	_arm(schulter, schulter + Vector3(0.145, 0.25, -0.035), hand_r)
	_arm(Vector3(-0.21 * breit, 0.45, 0), Vector3(-0.3 * breit - 0.02, 0.2, -0.06), Vector3(-0.43, -0.02, -0.17))
	var w := WaffeModell.new("hirsch", false)  # Griff vom Körper weg, sodass man das Gewehr von der Seite sieht
	w.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), hand_r + Vector3(-0.05, 0.03, 0))
	_halt.add_child(w)
	_teil("schild", self, Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.47, 0, -0.21)))
	_teil("helm", self, Transform3D(Basis.from_euler(Vector3(0.3, 0.6, 0.2), EULER_ORDER_XYZ), Vector3(-0.1, 0, -0.36)))
	_huefte.position.x = 0.025
	_huefte.rotation = Vector3(0, 0.1, -0.035)
	_brust.rotation = Vector3(-0.05, -0.12, 0.06)
	_kopf.rotation = Vector3(-0.06, -0.06, 0)
	_bein[0].rotation = Vector3(0.6, 0, -0.05)
	_knie[0].rotation.x = -0.42
	_bein[1].rotation = Vector3(-0.05, 0, 0.06)
	kraenze(true)


## Schlaffe Haltung für Gefallene
func gliedere(u: float, v: float) -> void:
	_bein[0].rotation = Vector3(0.25 + u * 0.4, 0, -0.2)
	_bein[1].rotation = Vector3(-0.1 - v * 0.2, 0, 0.25)
	_knie[0].rotation.x = -0.5 - absf(v)
	_knie[1].rotation.x = -0.15
	_kopf.rotation = Vector3(-0.2, u, 0)
	_halt.rotation.z = u * 0.25


## Die Netze laufen entlang +y, Oberarm 0,265 und Unterarm bis zur Faust 0,27 lang. rechts: gespiegelt, der Daumen liegt immer oben.
func _arm(schulter: Vector3, e: Vector3, h: Vector3, unterarm := "unterarm") -> Node3D:
	var n := Node3D.new()
	_halt.add_child(n)
	var rechts := schulter.x > 0.0
	for q: Array in [["oberarm", schulter, e, 0.265], [unterarm, e, h, 0.27]]:
		var y: Vector3 = (q[2] - q[1]).normalized()
		var oben := Vector3.UP if absf(y.y) < 0.8 else Vector3.FORWARD
		var z := (oben.cross(y).cross(y)).normalized()  # vom Daumen weg
		var x := y.cross(z) * (-1.0 if rechts else 1.0)
		_teil(q[0], n, Transform3D(Basis(x, y * ((q[2] as Vector3).distance_to(q[1]) / q[3]), z), q[1]))
	return n


func nimm(id: String) -> void:
	if waffe and waffe.id == id:
		return
	if waffe:
		waffe.visible = false
	waffe = _waffen[id]
	waffe.visible = true
	for f: String in _rechts:
		_rechts[f].visible = f == waffe.daten.get("faust", "")
	var kurz: bool = waffe.daten.has("kurz")
	_links[0].visible = not kurz
	_links[1].visible = kurz


## In der Faust, als Schild vor der Brust oder gerade geworfen
func _zeige_pfanne(s: Spieler) -> void:
	if waffe.id != "karpfen":
		if _schildarm:
			_schildarm.visible = false
		return
	var e := smoothstep(0.0, 1.0, s.anlegen) if s.hat_pfanne() else 0.0
	waffe.visible = s.hat_pfanne()
	waffe.position = Vector3(0.1, 0.255, -0.28).lerp(SCHILD_GRIFF, e)
	waffe.rotation = Vector3(lerpf(0.75, PI / 2.0, e), 0, 0)
	_schildarm.visible = e > 0.35
	_rechts[""].visible = e <= 0.35


## Vor dem Körper, im Sprint links daneben, beim Stoß nach vorn. Kommt zuletzt, weil es die Haltung der Arme überschreibt.
func _zeige_schild(s: Spieler) -> void:
	if not s.hat_schild():
		for a in _igelarme:
			a.visible = false
		return
	var stoss := stosskurve(_hieb)
	var e := maxf(smoothstep(0.0, 1.0, s.anlegen), 1.0 - smoothstep(0.35, 0.6, _hieb))
	_halt.position = Vector3(0, 0, -0.2 * stoss)
	_halt.rotation = -_brust.rotation  # das Schild bleibt aufrecht
	# Unten schauen genau die Füße heraus, die es nicht deckt
	var mitte := s.hoehe() * Werte.SCHILD_FUESSE + 0.72 - _huefte.position.y - _brust.position.y
	waffe.position = IGEL_SEITE.lerp(Vector3(IGEL_GRIFF.x, mitte, IGEL_GRIFF.z), e)
	waffe.rotation = Vector3(-0.2 * stoss, PI / 2.0 * (1.0 - e), 0)
	for f: String in _rechts:
		_rechts[f].visible = false
	for l: Node3D in _links:
		l.visible = false
	_schlagarm.visible = false
	_igelarme[0].visible = e > 0.5
	_igelarme[1].visible = e <= 0.5
	_igelarme[2].visible = true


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


func _zeige_schlag(dt: float) -> void:
	_schlag += dt
	if _schlagarm == null:
		return
	var f := schlagkurve(_schlag)
	_schlagarm.visible = f > 0.0
	var kurz: bool = waffe.daten.has("kurz")
	_links[0].visible = not kurz and f <= 0.0
	_links[1].visible = kurz and f <= 0.0
	var b := Basis(Vector3.RIGHT, -1.1 * (1.0 - f))  # schwingt aus der Schulter hoch
	_schlagarm.transform = Transform3D(b, _schulter_l - b * _schulter_l)
	_brust.rotation.y -= 0.45 * f


## Wo die rechte Hand ist, für das Seil des Hakens
func hand() -> Vector3:
	return _halt.to_global(Vector3(-0.1, 0.25, -0.35))


func muendung() -> Vector3:
	return waffe.to_global(waffe.muendung)


func zeige(s: Spieler, dt: float) -> void:
	if waffe:
		nimm(s.waffe["id"])
		waffe.bewege(s, -1.0)
		_zeige_pfanne(s)
	position = s.ort - Vector3(0, s.hub * 0.7, 0)
	rotation.y = s.yaw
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
	_huefte.position.y = 0.94 - cr * 0.4 - _rutsch * 0.56 + absf(sin(_phase)) * 0.035 * lauf
	_huefte.rotation = Vector3(_rutsch * 0.5, _dreh * 0.75, 0)
	for i in 2:
		var p := _phase + i * PI
		var w := sin(p) * am * 0.85 * ri
		_bein[i].rotation.x = lerpf(w + cr * (1.45 if i else 0.5) + (0.0 if s.boden else (0.7 if i else 0.1)), 1.35 if i else 1.0, _rutsch)
		_knie[i].rotation.x = lerpf(-(maxf(0.0, cos(p) * ri) * am * 1.15 + 0.08) - cr * (1.6 if i else 1.5) - (0.0 if s.boden else 0.8), -0.25 if i else -0.1, _rutsch)
	_neige += ((0.3 if s.sprintet else 0.06) - _neige) * minf(1.0, dt * 9.0)
	_brust.rotation = Vector3(-_neige - _rutsch * 0.25 - cr * 0.12 + s.pitch * 0.35, -_dreh * 0.75, 0)
	_kopf.rotation.x = _neige * 0.8 + s.pitch * 0.4
	_stoss *= exp(-16.0 * dt)
	_hieb += dt
	_zeige_schlag(dt)
	var schlag := sin(PI * clampf(_hieb / 0.32, 0.0, 1.0))
	_halt.position = Vector3(0, lerpf(0.0, 0.06, s.anlegen) - (0.08 if s.sprintet else 0.0), _stoss * 0.06 - schlag * 0.16)
	_halt.rotation = Vector3(s.pitch * 0.5 - (0.35 if s.laden > 0.0 else 0.0) - schlag * 0.7, (0.5 if s.sprintet else 0.0) + schlag * 0.5, 0)
	if waffe:
		_zeige_schild(s)
