class_name Figur
extends Node3D
## Marmorstatue in fünf Gestalten. Körper immer weiß, nur der Akzent trägt die Spielerfarbe.
## Alle Gestalten sind gleich groß und gleich gut zu treffen.

const A := Color("f4f1ea")
const B := Color("dcd7cd")
const M := Color("d2cab8")
const D := Color("2b2a28")
const GESTALTEN := {"hoplit": "Hoplit", "athene": "Athene", "caesar": "Cäsar", "medusa": "Medusa", "minotaur": "Minotaurus"}
const FARBEN := {"orange": Color("e07a2c"), "blau": Color("3f7fd0"), "rot": Color("cf3f34"), "gelb": Color("e0b02c"),
	"gruen": Color("4f9e4a"), "hellblau": Color("5cc0d8"), "flieder": Color("b98fd8"), "lila": Color("7a48b0")}

var akzent: Color
var gestalt: String
var _glanz: StandardMaterial3D
var _stein: StandardMaterial3D
var _lorbeer := Node3D.new()
var _huefte := Node3D.new()
var _brust := Node3D.new()
var _kopf := Node3D.new()
var _halt := Node3D.new()
var _bein: Array[Node3D] = []
var _knie: Array[Node3D] = []
var waffe: WaffeModell
var _waffen := {}
var _links := []  # linker Arm: an der Waffe, frei
var _hieb := 9.0
var _phase := 0.0
var _dreh := 0.0
var _neige := 0.0
var _rutsch := 0.0
var _stoss := 0.0


## nur_waffe: Attrappe oder Standbild mit genau dieser einen Waffe
func _init(farbe: Color, mit_waffe := true, umriss := true, wer := "hoplit", nur_waffe := "") -> void:
	akzent = farbe
	gestalt = wer if GESTALTEN.has(wer) else "hoplit"
	var frau := gestalt == "athene" or gestalt == "medusa"
	var breit := 0.88 if frau else (1.1 if gestalt == "minotaur" else 1.0)
	var kleid := 2 if frau else (1 if gestalt == "caesar" else 0)
	var stein := Bau.matt(Color.WHITE, 0.62)
	var glanz := Bau.matt(farbe, 0.55)
	glanz.emission_enabled = true
	glanz.emission = farbe
	glanz.emission_energy_multiplier = 0.22
	_glanz = glanz
	_stein = stein
	if umriss:
		for m: StandardMaterial3D in [stein, glanz]:
			m.stencil_mode = BaseMaterial3D.STENCIL_MODE_OUTLINE
			m.stencil_reference = 3
			m.stencil_color = Color("241d18")
			m.stencil_outline_thickness = 0.009
	add_child(_huefte)
	_huefte.add_child(_brust)
	_brust.add_child(_kopf)
	_brust.add_child(_halt)
	_huefte.position.y = 0.94
	_brust.position.y = 0.08
	_kopf.position.y = 0.7
	var neu := func() -> Bau:
		var b := Bau.new()
		b.stoff("s", stein)
		b.stoff("x", glanz)
		return b

	var b: Bau = neu.call()
	_rumpf(b, breit, frau)
	b.fertig(_brust)
	b = neu.call()
	_haupt(b)
	b.fertig(_kopf)
	b = neu.call()
	_hueftteil(b, breit, kleid)
	b.fertig(_huefte)
	_kranz_bauen()

	for s: float in [-1.0, 1.0]:
		var u := Node3D.new()
		var l := Node3D.new()
		u.position = Vector3(s * 0.095, -0.02, 0)
		l.position.y = -0.44
		_huefte.add_child(u)
		u.add_child(l)
		_bein.append(u)
		_knie.append(l)
		b = neu.call()
		b.stab("s", Vector3(0, 0.02, 0), Vector3(0, -0.42, 0), 0.092 * (0.9 if frau else (1.2 if gestalt == "minotaur" else 1.0)), 0.062, 7, Transform3D.IDENTITY, false, A)
		if kleid:
			_saeule(b, "s", A, 0.115, 0.15, 0.46 if kleid > 1 else 0.36, 8, Vector3(0, -0.22 if kleid > 1 else -0.17, 0), 0.95, 1.05)
			if kleid == 1:
				_saeule(b, "x", Color.WHITE, 0.152, 0.155, 0.035, 8, Vector3(0, -0.345, 0), 0.95, 1.05)
		b.fertig(u)
		b = neu.call()
		b.brocken("s", Vector3(0, 0, -0.008), Vector3.ONE * 0.062, Transform3D.IDENTITY, 0, A)
		b.stab("s", Vector3.ZERO, Vector3(0, -0.38, 0), 0.06, 0.04, 7, Transform3D.IDENTITY, false, A)
		if kleid > 1:  # langes Gewand bis über die Wade
			_saeule(b, "s", A, 0.135, 0.15, 0.3, 8, Vector3(0, -0.15, 0), 0.95, 1.05)
			_saeule(b, "x", Color.WHITE, 0.153, 0.156, 0.035, 8, Vector3(0, -0.29, 0), 0.95, 1.05)
		elif gestalt == "minotaur":
			_saeule(b, "s", B, 0.055, 0.075, 0.16, 7, Vector3(0, -0.3, 0), 1, 1)
		else:
			b.stab("s", Vector3(0, -0.06, -0.008), Vector3(0, -0.33, -0.008), 0.066, 0.05, 7, Transform3D.IDENTITY, false, B)
			_klotz(b, "s", B, Vector3(0.06, 0.07, 0.03), Vector3(0, 0, -0.058))
		if gestalt == "minotaur":  # Hufe
			_saeule(b, "s", D, 0.062, 0.085, 0.09, 7, Vector3(0, -0.425, -0.02), 1, 1.25)
		else:
			_klotz(b, "s", A, Vector3(0.09, 0.05, 0.22), Vector3(0, -0.43, -0.045))
			_klotz(b, "s", B, Vector3(0.1, 0.022, 0.25), Vector3(0, -0.463, -0.045))
			_klotz(b, "x", Color.WHITE, Vector3(0.098, 0.03, 0.05), Vector3(0, -0.415, -0.04))
		b.fertig(l)

	# Arme
	var griff := Vector3(0.1, 0.3, -0.3)
	var hand_r := griff + Vector3(0, -0.05, 0.03)
	var hand_l := griff + Vector3(-0.005, -0.022, -0.23)
	if not mit_waffe:
		hand_r = Vector3(0.27, -0.02, -0.08)
		hand_l = Vector3(-0.27, -0.02, -0.08)
	_dick = 0.86 if frau else (1.15 if gestalt == "minotaur" else 1.0)
	_arm(neu, Vector3(0.21 * breit, 0.45, 0), Vector3(0.27, 0.2, -0.06), hand_r)
	_links.append(_arm(neu, Vector3(-0.21 * breit, 0.45, 0), Vector3(-0.2 if mit_waffe else -0.27, 0.2, -0.2 if mit_waffe else -0.06), hand_l))
	if mit_waffe:
		_links.append(_arm(neu, Vector3(-0.21 * breit, 0.45, 0), Vector3(-0.29, 0.2, -0.05), Vector3(-0.2, 0.1, -0.26)))
		for id: String in ([nur_waffe] if nur_waffe else Werte.WAFFEN.keys()):
			var w := WaffeModell.new(id, false)
			w.position = griff
			if w.daten.has("nahkampf"):  # aufrecht in der Faust
				w.position += Vector3(0, -0.045, 0.02)
				w.rotation = Vector3(0.75, 0, 0)
			w.visible = false
			_halt.add_child(w)
			_waffen[id] = w
		nimm(nur_waffe if nur_waffe else "wolf")


var _dick := 1.0


func faerbe(farbe: Color) -> void:
	akzent = farbe
	_glanz.albedo_color = farbe
	_glanz.emission = farbe


func kraenze(an: bool) -> void:
	_lorbeer.visible = an


func _rumpf(b: Bau, breit: float, frau: bool) -> void:
	_saeule(b, "s", A, 0.2, 0.135, 0.4, 9, Vector3(0, 0.31, 0), breit, 0.68)
	_saeule(b, "s", A, 0.135, 0.16, 0.16, 9, Vector3(0, 0.05, 0), breit, 0.72)
	for s: float in [-1.0, 1.0]:
		b.brocken("s", Vector3(s * 0.085 * breit, 0.37 if frau else 0.4, -0.1), Vector3(0.105, 0.072, 0.05) * (0.76 if frau else 1.0), Transform3D.IDENTITY, 1 if frau else 0, A)
		b.brocken("s", Vector3(s * 0.22 * breit, 0.455, 0), Vector3(0.088, 0.084, 0.088) * (0.86 if frau else 1.0), Transform3D.IDENTITY, 0, B if gestalt in ["hoplit", "caesar"] else A)
		if not frau:
			for i in 3:
				_klotz(b, "s", A, Vector3(0.05, 0.05, 0.02), Vector3(s * 0.031, 0.27 - i * 0.06, -0.104 + i * 0.004))
	b.stab("s", Vector3(0, 0.48, 0), Vector3(0, 0.62, 0), 0.066, 0.055, 7, Transform3D.IDENTITY, false, A)
	match gestalt:
		"hoplit":  # Muskelpanzer, Rundschild auf dem Rücken
			_saeule(b, "s", B, 0.206, 0.19, 0.1, 9, Vector3(0, 0.45, 0), 1, 0.72)
			_klotz(b, "x", Color.WHITE, Vector3(0.1, 0.1, 0.02), Vector3(0, 0.455, -0.148))
			for q: Array in [[0.235, 0.035, 0.165, "s", B], [0.15, 0.02, 0.19, "x", Color.WHITE], [0.06, 0.03, 0.205, "s", M]]:
				b.stab(q[3], Vector3(0, 0.3, q[2] - q[1] * 0.5), Vector3(0, 0.3, q[2] + q[1] * 0.5), q[0], q[0] * 0.92, 14, Transform3D.IDENTITY, false, q[4])
		"athene":  # Ägis mit Schuppenrand und Gorgonenkopf
			_saeule(b, "x", Color.WHITE, 0.11, 0.232, 0.1, 10, Vector3(0, 0.47, 0), breit, 0.8)
			for i in 14:
				var w := TAU * i / 14.0
				b.brocken("s", Vector3(sin(w) * 0.232 * breit, 0.418, cos(w) * 0.232 * 0.8), Vector3(0.026, 0.02, 0.026), Transform3D.IDENTITY, 0, M)
			b.stab("s", Vector3(0, 0.42, -0.14), Vector3(0, 0.42, -0.175), 0.05, 0.044, 9, Transform3D.IDENTITY, false, M)
			_saeule(b, "s", B, 0.15, 0.2, 0.15, 10, Vector3.ZERO, breit, 0.82)
			_klotz(b, "x", Color.WHITE, Vector3(0.055, 0.34, 0.02), Vector3(0, 0.2, 0.125))
		"caesar":  # Schärpe über der Schulter
			var ring := Basis(Vector3.BACK, -0.78)
			for i in 12:
				var w0 := TAU * i / 12.0
				var w1 := TAU * (i + 1) / 12.0
				var p0 := Vector3(0, 0.29, 0) + ring * Vector3(cos(w0) * 0.225, 0, sin(w0) * 0.155)
				var p1 := Vector3(0, 0.29, 0) + ring * Vector3(cos(w1) * 0.225, 0, sin(w1) * 0.155)
				b.stab("x", p0, p1, 0.044, 0.044, 6)
			b.kasten("x", Vector3(0.05, 0.05, 0.12), Vector3(0.21, 0.35, 0.16), Transform3D.IDENTITY, 0.012)
		"medusa":  # gekreuzte Bänder
			_saeule(b, "s", B, 0.15, 0.19, 0.14, 10, Vector3.ZERO, breit, 0.82)
			_saeule(b, "s", B, 0.13, 0.2, 0.06, 9, Vector3(0, 0.485, 0), breit, 0.7)
			for q: Array in [[-0.015, -0.136, 0.62], [0.015, 0.138, 0.62]]:
				b.kasten("x", Vector3(-0.035, -0.235, -0.01), Vector3(0.035, 0.235, 0.01), Transform3D(Basis(Vector3.BACK, q[2]), Vector3(q[0], 0.26, q[1])), 0.004)
		"minotaur":  # Nackenwulst und Gurt
			b.brocken("s", Vector3(0, 0.5, 0.07), Vector3(0.175, 0.126, 0.112), Transform3D.IDENTITY, 1, B, 0.05)
			for q: Array in [[-0.155, -0.72], [0.155, -0.72]]:
				b.kasten("x", Vector3(-0.037, -0.26, -0.01), Vector3(0.037, 0.26, 0.01), Transform3D(Basis(Vector3.BACK, q[1]), Vector3(0, 0.3, q[0])), 0.004)


## Wie ein Denkmal: Gewehr senkrecht in die Höhe, Schild in der anderen Hand, ein Fuß auf dem Helm, Lorbeer im Haar.
## Nur für Figuren ohne Waffe.
func siegerpose() -> void:
	for n in _halt.get_children():
		n.queue_free()
	var neu := func() -> Bau:
		var b := Bau.new()
		b.stoff("s", _stein)
		b.stoff("x", _glanz)
		return b
	var hand_r := Vector3(0.31, 1.0, -0.1)
	_arm(neu, Vector3(0.21, 0.47, 0), Vector3(0.37, 0.72, -0.05), hand_r)
	var hand_l := Vector3(-0.42, 0.18, -0.16)
	_arm(neu, Vector3(-0.21, 0.45, 0), Vector3(-0.34, 0.24, 0.05), hand_l)
	var w := WaffeModell.new("hirsch", false)  # Griff vom Körper weg, sodass man das Gewehr von der Seite sieht
	w.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), hand_r + Vector3(-0.05, 0.03, 0))
	_halt.add_child(w)
	var b: Bau = neu.call()
	var t := Transform3D(Basis(Vector3.RIGHT, -PI / 2), hand_l + Vector3(-0.03, 0.02, -0.05))
	b.dreh("x", [Vector2(0.3, 0), Vector2(0.28, 0.04), Vector2(0.12, 0.1), Vector2(0, 0.11)], 18, t)
	b.dreh("s", [Vector2(0.33, -0.01), Vector2(0.33, 0.03), Vector2(0.28, 0.05), Vector2(0.28, -0.01)], 18, t, false, 0.0, B)
	b.brocken("s", t * Vector3(0, 0.1, 0), Vector3(0.07, 0.07, 0.04), Transform3D.IDENTITY, 1, M)
	b.fertig(_halt)
	_bein[0].rotation.x = 0.82
	_knie[0].rotation.x = -0.95
	_bein[0].rotation.z = -0.12
	_kopf.rotation.y = 0.18
	kraenze(true)


## Schlaffe Haltung für Gefallene
func gliedere(u: float, v: float) -> void:
	_bein[0].rotation = Vector3(0.25 + u * 0.4, 0, -0.2)
	_bein[1].rotation = Vector3(-0.1 - v * 0.2, 0, 0.25)
	_knie[0].rotation.x = -0.5 - absf(v)
	_knie[1].rotation.x = -0.15
	_kopf.rotation = Vector3(-0.2, u, 0)
	_halt.rotation.z = u * 0.25


func _busch(b: Bau, r0: float, r1: float, a0: float, a1: float, w: float, y: float) -> void:
	for i in 9:
		var w0 := lerpf(a0, a1, i / 9.0)
		var w1 := lerpf(a0, a1, (i + 1) / 9.0)
		var p := []
		for q: Array in [[w0, r0], [w0, r1 * (0.95 if i % 2 else 1.0)], [w1, r1 * (1.0 if i % 2 else 0.95)], [w1, r0]]:
			p.append([cos(q[0]) * q[1], sin(q[0]) * q[1] + y])
		b.profil("x", p, w, Transform3D.IDENTITY, 0.0)


## Gesicht mit leeren Augen, wie aus dem Block gehauen
func _gesicht(b: Bau) -> void:
	b.brocken("s", Vector3(0, 0.015, 0.01), Vector3(0.1, 0.126, 0.112), Transform3D.IDENTITY, 1, A)
	_saeule(b, "s", A, 0.08, 0.05, 0.1, 7, Vector3(0, -0.075, -0.022), 1, 1.05)
	b.profil("s", [[0.095, 0.045], [0.108, 0.04], [0.134, -0.03], [0.1, -0.038]], 0.026, Transform3D.IDENTITY, 0.006, A)
	_klotz(b, "s", A, Vector3(0.13, 0.022, 0.04), Vector3(0, 0.04, -0.093))
	_klotz(b, "s", M, Vector3(0.044, 0.009, 0.02), Vector3(0, -0.064, -0.096))
	for s: float in [-1.0, 1.0]:
		_klotz(b, "s", M, Vector3(0.032, 0.015, 0.012), Vector3(s * 0.037, 0.014, -0.102))


func _haupt(b: Bau) -> void:
	match gestalt:
		"hoplit":  # korinthischer Helm mit Busch
			_saeule(b, "s", B, 0.122, 0.116, 0.13, 9, Vector3(0, 0.02, 0.005), 0.96, 1.06)
			_saeule(b, "s", B, 0.116, 0.13, 0.07, 9, Vector3(0, -0.075, 0.008), 0.94, 1.06)
			b.brocken("s", Vector3(0, 0.075, 0.005), Vector3(0.12, 0.106, 0.1325), Transform3D.IDENTITY, 1, B)
			_klotz(b, "s", D, Vector3(0.15, 0.026, 0.03), Vector3(0, 0.022, -0.112))
			_klotz(b, "s", D, Vector3(0.026, 0.12, 0.03), Vector3(0, -0.05, -0.116))
			_klotz(b, "s", B, Vector3(0.016, 0.07, 0.03), Vector3(0, 0, -0.13))
			_busch(b, 0.12, 0.215, 0.55, 3.75, 0.034, 0.06)
		"athene":  # Helm in den Nacken geschoben
			_gesicht(b)
			b.brocken("s", Vector3(0, 0.07, 0.022), Vector3(0.1225, 0.108, 0.131), Transform3D.IDENTITY, 1, B)
			b.profil("s", [[0.06, 0.085], [0.15, 0.12], [0.05, 0.145]], 0.15, Transform3D.IDENTITY, 0.006, B)
			_busch(b, 0.115, 0.2, 0.75, 3.5, 0.03, 0.075)
			_saeule(b, "s", B, 0.06, 0.04, 0.2, 7, Vector3(0, -0.1, 0.1), 1.3, 0.7)
		"caesar":  # Lorbeerkranz
			_gesicht(b)
			b.brocken("s", Vector3(0, 0.045, 0.02), Vector3(0.11, 0.117, 0.117), Transform3D.IDENTITY, 1, B)
			for i in 13:
				var w := lerpf(-2.6, 2.6, i / 12.0)
				b.brocken("s", Vector3(sin(w) * 0.118, 0.066 + (i % 2) * 0.008, cos(w) * 0.125), Vector3(0.022, 0.036, 0.012), Transform3D.IDENTITY, 0, M)
			for s: float in [-1.0, 1.0]:
				b.brocken("s", Vector3(s * 0.05, 0.078, -0.112), Vector3(0.022, 0.038, 0.012), Transform3D.IDENTITY, 0, M)
		"medusa":  # Schlangenhaar, die Köpfe in Spielerfarbe
			_gesicht(b)
			b.brocken("s", Vector3(0, 0.04, 0.02), Vector3(0.106, 0.118, 0.114), Transform3D.IDENTITY, 1, B)
			for i in 15:
				var a := (i / 14.0 - 0.5) * 4.5
				var y: float = [0.09, -0.02, -0.12][i % 3]
				var r: float = [0.15, 0.185, 0.165][i % 3]
				var z := 0.3 if i % 2 else -0.3
				var weg := [Vector3(sin(a) * 0.07, 0.09, cos(a) * 0.06 + 0.01), Vector3(sin(a) * 0.135, 0.1 + maxf(0, y) * 0.6, cos(a) * 0.12),
					Vector3(sin(a + z * 0.6) * r, 0.03 + y * 0.7, cos(a + z * 0.6) * r * 0.9), Vector3(sin(a - z * 0.3) * (r + 0.01), y, cos(a - z * 0.3) * r),
					Vector3(sin(a + z * 0.4) * (r + 0.035), y + 0.035, cos(a + z * 0.4) * (r + 0.03))]
				for e in 4:
					b.stab("s", weg[e], weg[e + 1], 0.0175, 0.0165, 5, Transform3D.IDENTITY, false, B)
				b.brocken("x", weg[4], Vector3(0.022, 0.018, 0.03), Transform3D.IDENTITY, 0)
		"minotaur":  # Stierkopf mit Hörnern
			b.brocken("s", Vector3(0, 0.02, 0.01), Vector3(0.113, 0.121, 0.121), Transform3D.IDENTITY, 1, A)
			b.stab("s", Vector3(0, -0.02, -0.06), Vector3(0, -0.062, -0.19), 0.082, 0.054, 7, Transform3D.IDENTITY, false, A)
			_klotz(b, "s", B, Vector3(0.088, 0.05, 0.03), Vector3(0, -0.06, -0.186))
			_klotz(b, "s", A, Vector3(0.16, 0.03, 0.05), Vector3(0, 0.05, -0.088))
			for s: float in [-1.0, 1.0]:
				_klotz(b, "s", D, Vector3(0.03, 0.016, 0.012), Vector3(s * 0.052, 0.024, -0.112))
				_klotz(b, "s", D, Vector3(0.014, 0.012, 0.01), Vector3(s * 0.022, -0.052, -0.2))
				b.stab("s", Vector3(s * 0.07, 0.08, 0), Vector3(s * 0.165, 0.115, -0.01), 0.034, 0.027, 7, Transform3D.IDENTITY, false, B)
				b.stab("s", Vector3(s * 0.16, 0.112, -0.01), Vector3(s * 0.215, 0.19, -0.03), 0.027, 0.018, 7, Transform3D.IDENTITY, false, B)
				b.stab("x", Vector3(s * 0.214, 0.188, -0.03), Vector3(s * 0.212, 0.27, -0.06), 0.018, 0.002, 7)
				b.stab("s", Vector3(s * 0.09, 0.04, 0.02), Vector3(s * 0.175, 0.015, 0.03), 0.026, 0.006, 5, Transform3D.IDENTITY, false, A)


func _hueftteil(b: Bau, breit: float, kleid: int) -> void:
	_saeule(b, "s", A, 0.155, 0.15, 0.16, 9, Vector3.ZERO, breit, 0.74)
	_saeule(b, "x", Color.WHITE, 0.165, 0.168, 0.045, 9, Vector3(0, 0.085, 0), breit, 0.77)
	if kleid:
		_klotz(b, "s", A, Vector3(0.13, 0.5 if kleid > 1 else 0.32, 0.17), Vector3(0, -0.3 if kleid > 1 else -0.2, 0))
	if gestalt == "minotaur":  # Schurz
		for z: float in [-1.0, 1.0]:
			_klotz(b, "x", Color.WHITE, Vector3(0.19, 0.3, 0.022), Vector3(0, -0.08, z * 0.128))
	if kleid < 2 and gestalt != "minotaur":  # Lederstreifen
		var lang := 0.1 if gestalt == "hoplit" else 0.055
		for i in 12:
			var w := TAU * i / 12.0
			var t := Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.RIGHT, -0.14), Vector3(sin(w) * 0.168, 0.07 - lang, cos(w) * 0.13))
			b.kasten("s" if i % 2 else "x", Vector3(-0.039, -lang, -0.009), Vector3(0.039, lang, 0.009), t, 0.0, B if i % 2 else Color.WHITE)


## Lorbeerkranz für die Siegerehrung
func _kranz_bauen() -> void:
	var b := Bau.new()
	b.stoff("g", Bau.matt(Color("6aa43f"), 0.7))
	var r := 0.142 if gestalt == "hoplit" else 0.13
	for i in 20:
		var a := TAU * i / 20.0
		b.brocken("g", Vector3.ZERO, Vector3(0.02, 0.046, 0.011), Transform3D(Basis(Vector3.UP, a + 0.5) * Basis(Vector3.RIGHT, 0.5), Vector3(sin(a) * r, 0.075 + (i % 2) * 0.012 + (0.03 if gestalt == "hoplit" else 0.0), cos(a) * r * 1.05)))
	b.fertig(_lorbeer)
	_lorbeer.visible = false
	_kopf.add_child(_lorbeer)


func _arm(neu: Callable, schulter: Vector3, e: Vector3, h: Vector3) -> Node3D:
	var b: Bau = neu.call()
	b.stab("s", schulter, e, 0.062 * _dick, 0.05 * _dick, 6, Transform3D.IDENTITY, false, A)
	b.brocken("s", e, Vector3.ONE * 0.054 * _dick, Transform3D.IDENTITY, 0, A)
	b.stab("s", e, h, 0.05 * _dick, 0.036 * _dick, 6, Transform3D.IDENTITY, false, A)
	b.stab("s", e.lerp(h, 0.4), e.lerp(h, 0.86), 0.053 * _dick, 0.046 * _dick, 6, Transform3D.IDENTITY, false, M if gestalt in ["medusa", "caesar"] else B)
	_klotz(b, "s", A, Vector3(0.062, 0.075, 0.085), h)
	var n := Node3D.new()
	b.fertig(n)
	_halt.add_child(n)
	return n


func nimm(id: String) -> void:
	if waffe and waffe.id == id:
		return
	if waffe:
		waffe.visible = false
	waffe = _waffen[id]
	waffe.visible = true
	var kurz: bool = waffe.daten.has("kurz")
	_links[0].visible = not kurz
	_links[1].visible = kurz


static func _saeule(b: Bau, id: String, ton: Color, oben: float, unten: float, h: float, n: int, m: Vector3, sx: float, sz: float) -> void:
	b.dreh(id, [Vector2(0, -h / 2), Vector2(unten, -h / 2), Vector2(oben, h / 2), Vector2(0, h / 2)], n,
		Transform3D(Basis.from_scale(Vector3(sx, 1, sz)), m), false, 0.0, ton)


static func _klotz(b: Bau, id: String, ton: Color, g: Vector3, m: Vector3) -> void:
	b.kasten(id, m - g / 2, m + g / 2, Transform3D.IDENTITY, 0.006, ton)


func stoss() -> void:
	_stoss = 1.0


func hieb() -> void:
	_hieb = 0.0


## Wo die rechte Hand ist, für das Seil des Hakens
func hand() -> Vector3:
	return _halt.to_global(Vector3(-0.1, 0.25, -0.35))


func muendung() -> Vector3:
	return waffe.to_global(waffe.muendung)


func zeige(s: Spieler, dt: float) -> void:
	if waffe:
		nimm(s.waffe["id"])
		waffe.bewege(s, -1.0)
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
	var cr := s.duck * (1.0 - _rutsch)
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
	var schlag := sin(PI * clampf(_hieb / 0.32, 0.0, 1.0))
	_halt.position = Vector3(0, lerpf(0.0, 0.06, s.anlegen) - (0.08 if s.sprintet else 0.0), _stoss * 0.06 - schlag * 0.16)
	_halt.rotation = Vector3(s.pitch * 0.5 - (0.35 if s.laden > 0.0 else 0.0) - schlag * 0.7, (0.5 if s.sprintet else 0.0) + schlag * 0.5, 0)
